// TheSportsDB (https://www.thesportsdb.com) - 선수 사진/키/몸무게/소개 보강용
// 무료 키(123)는 이름 검색 결과를 1명만 주기 때문에 동명이인이 잡힐 수 있음.
// 그래서 생년월일이 일치할 때만 사용한다. 실패해도 에러 대신 null (보강은 "있으면 좋은" 정보).
import { config } from '../config.js';
import { createRateLimiter } from '../rateLimit.js';

const BASE_URL = `https://www.thesportsdb.com/api/v1/json/${config.theSportsDbKey}`;

// 무료 키는 문서상 분당 30회지만 실제로는 더 빨리 429 가 와서 분당 15회로 제한
const schedule = createRateLimiter(15);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

/** TheSportsDB 호출 (분당 제한 큐 공유). provider/보강 모두 이 함수를 쓴다. */
export async function request(path) {
  // 429(너무 많은 요청)면 큐를 멈춘 채로 1분 쉬고 다시 시도 (최대 2번)
  const res = await schedule(async () => {
    let r;
    for (let attempt = 0; attempt < 3; attempt++) {
      r = await fetch(`${BASE_URL}${path}`);
      if (r.status !== 429) return r;
      console.warn('[TheSportsDB] 429 - 60초 후 다시 시도');
      await sleep(60_000);
    }
    return r;
  });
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

async function searchCandidates(name) {
  const query = SEARCH_ALIASES[normalize(name)] ?? name;
  const search = await request(`/searchplayers.php?p=${encodeURIComponent(query.replaceAll(' ', '_'))}`);
  return (search.player ?? []).filter((p) => p.strSport === 'Soccer');
}

// 이름으로 검색해서 같은 선수 찾기 (생년월일이 있으면 생년월일 일치, 없으면 이름 완전 일치)
async function searchPlayer({ name, dateOfBirth }) {
  const candidates = await searchCandidates(name);
  return dateOfBirth
    ? candidates.find((p) => p.dateBorn === dateOfBirth) ?? null
    : candidates.find((p) => normalize(p.strPlayer) === normalize(name)) ?? null;
}

/** 선수 얼굴 사진 URL. 검색 1회만 사용. 없으면 null, 네트워크 오류면 undefined(캐시하지 말 것) */
export async function findPlayerPhoto({ name, dateOfBirth }) {
  try {
    // 사진은 소개글보다 덜 민감하니까 생년월일이 안 맞으면 이름 완전 일치로도 허용
    const candidates = await searchCandidates(name);
    const match = (dateOfBirth && candidates.find((p) => p.dateBorn === dateOfBirth))
      ?? candidates.find((p) => normalize(p.strPlayer) === normalize(name));
    // (별칭 검색은 생년월일 일치로 확인)
    if (!match) return null;
    return orNull(match.strCutout) ?? orNull(match.strThumb) ?? orNull(match.strRender);
  } catch (e) {
    console.warn('[TheSportsDB photo]', e.message);
    return undefined;
  }
}

export async function findPlayerProfile({ name, dateOfBirth }) {
  try {
    const match = await searchPlayer({ name, dateOfBirth });
    if (!match) return null;

    const detail = (await request(`/lookupplayer.php?id=${match.idPlayer}`)).players?.[0] ?? match;
    return {
      photo: orNull(detail.strCutout) ?? orNull(detail.strThumb),
      height: orNull(detail.strHeight),
      weight: orNull(detail.strWeight),
      birthPlace: orNull(detail.strBirthLocation),
      description: orNull(detail.strDescriptionEN),
      source: 'TheSportsDB',
    };
  } catch (e) {
    console.warn('[TheSportsDB]', e.message);
    return null;
  }
}
