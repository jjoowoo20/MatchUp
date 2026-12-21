// TheSportsDB (https://www.thesportsdb.com) - 선수 사진/키/몸무게/소개 보강용
// 무료 키(123)는 이름 검색 결과를 1명만 주기 때문에 동명이인이 잡힐 수 있음.
// 그래서 생년월일이 일치할 때만 사용한다. 실패해도 에러 대신 null (보강은 "있으면 좋은" 정보).
import { config } from '../config.js';

const BASE_URL = `https://www.thesportsdb.com/api/v1/json/${config.theSportsDbKey}`;

async function request(path) {
  const res = await fetch(`${BASE_URL}${path}`);
  if (!res.ok) throw new Error(`TheSportsDB ${res.status}`);
  return res.json();
}

const orNull = (v) => (v === undefined || v === null || v === '' ? null : v);

export async function findPlayerProfile({ name, dateOfBirth }) {
  try {
    const search = await request(`/searchplayers.php?p=${encodeURIComponent(name.replaceAll(' ', '_'))}`);
    const candidates = (search.player ?? []).filter((p) => p.strSport === 'Soccer');
    const match = dateOfBirth
      ? candidates.find((p) => p.dateBorn === dateOfBirth)
      : candidates.find((p) => p.strPlayer?.toLowerCase() === name.toLowerCase());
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
