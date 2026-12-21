// TheSportsDB (https://www.thesportsdb.com) - 선수 사진/키/몸무게/소개 보강용
// 무료 키(123)는 이름 검색 결과를 1명만 주기 때문에 동명이인이 잡힐 수 있음.
// 그래서 생년월일이 일치할 때만 사용한다. 실패해도 에러 대신 null (보강은 "있으면 좋은" 정보).
import { config } from '../config.js';
import { createRateLimiter } from '../rateLimit.js';

const BASE_URL = `https://www.thesportsdb.com/api/v1/json/${config.theSportsDbKey}`;

// 무료 키는 분당 30회 → 여유 있게 25회로 제한
const schedule = createRateLimiter(25);

async function request(path) {
  const res = await schedule(() => fetch(`${BASE_URL}${path}`));
  if (!res.ok) throw new Error(`TheSportsDB ${res.status}`);
  return res.json();
}

const orNull = (v) => (v === undefined || v === null || v === '' ? null : v);

// 이름으로 검색해서 같은 선수 찾기 (생년월일이 있으면 생년월일 일치, 없으면 이름 완전 일치)
async function searchPlayer({ name, dateOfBirth }) {
  const search = await request(`/searchplayers.php?p=${encodeURIComponent(name.replaceAll(' ', '_'))}`);
  const candidates = (search.player ?? []).filter((p) => p.strSport === 'Soccer');
  return dateOfBirth
    ? candidates.find((p) => p.dateBorn === dateOfBirth) ?? null
    : candidates.find((p) => p.strPlayer?.toLowerCase() === name.toLowerCase()) ?? null;
}

/** 선수 얼굴 사진 URL. 검색 1회만 사용. 없으면 null, 네트워크 오류면 undefined(캐시하지 말 것) */
export async function findPlayerPhoto({ name, dateOfBirth }) {
  try {
    const match = await searchPlayer({ name, dateOfBirth });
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
