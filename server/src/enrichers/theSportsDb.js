// TheSportsDB (https://www.thesportsdb.com) - 선수 사진/키/몸무게/소개 보강용
// 무료 키(123)는 이름 검색 결과를 1명만 주기 때문에 동명이인이 잡힐 수 있음.
// 그래서 생년월일이 일치할 때만 사용한다. 실패해도 에러 대신 null (보강은 "있으면 좋은" 정보).
import { config } from '../config.js';
import { createRateLimiter } from '../rateLimit.js';

const BASE_URL = `https://www.thesportsdb.com/api/v1/json/${config.theSportsDbKey}`;

// 무료 키는 문서상 분당 30회지만 실제로는 더 빨리 429 가 와서 분당 12회로 제한
const schedule = createRateLimiter(12);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// 429 를 받으면 이 시각까지는 부르지 않는다
let blockedUntil = 0;

/**
 * TheSportsDB 호출 (분당 제한 큐 공유). provider/보강 모두 이 함수를 쓴다.
 * - urgent: 쌓여 있는 사진 찾기보다 먼저 실행
 * - optional: 없어도 되는 정보. 한도 초과(429)면 기다리지 않고 바로 에러
 */
export async function request(path, { urgent = true, optional = false } = {}) {
  const assertNotBlocked = () => {
    if (optional && Date.now() < blockedUntil) throw new Error('TheSportsDB 429 (잠시 쉬는 중)');
  };
  assertNotBlocked(); // 큐에서 기다릴 필요도 없음
  const res = await schedule(async () => {
    let r;
    for (let attempt = 0; attempt < 3; attempt++) {
      assertNotBlocked();
      const wait = blockedUntil - Date.now();
      if (wait > 0) await sleep(wait);
      r = await fetch(`${BASE_URL}${path}`);
      if (r.status !== 429) return r;
      console.warn('[TheSportsDB] 429 - 60초 동안 쉼');
      blockedUntil = Date.now() + 60_000;
    }
    return r;
  }, { urgent });
  if (!res.ok) throw new Error(`TheSportsDB ${res.status}`);
  return res.json();
}

const orNull = (v) => (v === undefined || v === null || v === '' ? null : v);

// 악센트/대소문자 무시하고 이름 비교 (Ødegaard ↔ Odegaard)
const normalize = (n) => (n ?? '').normalize('NFD').replace(/[\u0300-\u036f]/g, '')
  .replace(/ø/gi, 'o').toLowerCase().trim();

// 무료 키는 검색 결과를 1명만 줘서, 짧은 이름은 엉뚱한 선수가 잡힌다. 이런 선수는 전체 이름으로 검색.
const SEARCH_ALIASES = {
  'mohamed salah': 'Mohamed Salah Ghaly',
  rodri: 'Rodrigo Hernandez Cascante',
};

async function searchCandidates(name, options) {
  const query = SEARCH_ALIASES[normalize(name)] ?? name;
  const search = await request(`/searchplayers.php?p=${encodeURIComponent(query.replaceAll(' ', '_'))}`, options);
  return (search.player ?? []).filter((p) => p.strSport === 'Soccer');
}

// 이름으로 검색해서 같은 선수 찾기 (생년월일이 있으면 생년월일 일치, 없으면 이름 완전 일치)
async function searchPlayer({ name, dateOfBirth }) {
  const candidates = await searchCandidates(name, { optional: true });
  return dateOfBirth
    ? candidates.find((p) => p.dateBorn === dateOfBirth) ?? null
    : candidates.find((p) => normalize(p.strPlayer) === normalize(name)) ?? null;
}

const photoOf = (p) => orNull(p.strCutout) ?? orNull(p.strThumb) ?? orNull(p.strRender);

/** 선수 얼굴 사진 URL. 없으면 null, 네트워크 오류면 undefined(캐시하지 말 것) */
export async function findPlayerPhoto({ name, dateOfBirth }) {
  try {
    const candidates = await searchCandidates(name, { urgent: false, optional: true });
    const match = dateOfBirth
      ? candidates.find((p) => p.dateBorn === dateOfBirth)
        // 생년월일이 며칠 다르게 등록된 경우: 이름이 완전히 같고 태어난 해도 같을 때만
        ?? candidates.find((p) => normalize(p.strPlayer) === normalize(name)
          && (!p.dateBorn || p.dateBorn.slice(0, 4) === dateOfBirth.slice(0, 4)))
      : candidates.find((p) => normalize(p.strPlayer) === normalize(name));
    if (match && photoOf(match)) return photoOf(match);

    // 이름이 다르게 등록된 선수 (Oliver McBurnie → Oli McBurnie): 성으로 다시 검색, 생년월일로 확인
    const lastName = name.trim().split(/\s+/).at(-1);
    if (!dateOfBirth || lastName === name.trim()) return null;
    const other = (await searchCandidates(lastName, { urgent: false, optional: true }))
      .find((p) => p.dateBorn === dateOfBirth && photoOf(p));
    return other ? photoOf(other) : null;
  } catch (e) {
    console.warn('[TheSportsDB photo]', e.message);
    return undefined;
  }
}

/** 선수 프로필. 없으면 null, 네트워크 오류/한도 초과면 에러 (호출한 쪽에서 무시할 것) */
export async function findPlayerProfile({ name, dateOfBirth }) {
  const match = await searchPlayer({ name, dateOfBirth });
  if (!match) return null;

  const detail = (await request(`/lookupplayer.php?id=${match.idPlayer}`, { optional: true })).players?.[0] ?? match;
  return {
    photo: orNull(detail.strCutout) ?? orNull(detail.strThumb),
    height: orNull(detail.strHeight),
    weight: orNull(detail.strWeight),
    birthPlace: orNull(detail.strBirthLocation),
    description: orNull(detail.strDescriptionEN),
    foot: orNull(detail.strSide), // Left | Right | Both
    signing: orNull(detail.strSigning), // 이적료 (예: €180m)
    source: 'TheSportsDB',
  };
}
