// Wikidata / Wikimedia Commons - TheSportsDB 에 없는 선수 사진 보충용 (키 필요 없음, 자유 라이선스 사진)
// 동명이인 방지: 생년월일이 같은 축구선수 중에서 이름이 겹치는 사람만 사용한다.
import { createRateLimiter } from '../rateLimit.js';

const USER_AGENT = 'FootballInfoApp/1.0 (student project)';
const schedule = createRateLimiter(30);

const LETTERS = { ø: 'o', đ: 'd', ð: 'd', ł: 'l', ı: 'i', ß: 'ss', æ: 'ae', œ: 'oe' };
const words = (n) => (n ?? '').toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g, '')
  .replace(/[øđðłıßæœ]/g, (c) => LETTERS[c]).split(/[^a-z]+/).filter((w) => w.length > 1);

/** 사진 URL. 없으면 null, 네트워크 오류면 undefined(캐시하지 말 것) */
export async function findWikimediaPhoto({ name, dateOfBirth }) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(dateOfBirth ?? '')) return null;
  const query = `SELECT ?label ?img WHERE {
    ?p wdt:P569 "${dateOfBirth}T00:00:00Z"^^xsd:dateTime; wdt:P106 wd:Q937857; wdt:P18 ?img; rdfs:label ?label.
    FILTER(LANG(?label) IN ("en", "mul"))
  }`;
  try {
    const res = await schedule(() => fetch(
      `https://query.wikidata.org/sparql?query=${encodeURIComponent(query)}`,
      {
        headers: { Accept: 'application/sparql-results+json', 'User-Agent': USER_AGENT },
        signal: AbortSignal.timeout(20_000),
      },
    ));
    if (!res.ok) throw new Error(`Wikidata ${res.status}`);
    const mine = words(name);
    const wanted = new Set(mine);
    let best = null;
    let bestScore = 0;
    for (const row of (await res.json()).results.bindings) {
      const theirs = words(row.label.value);
      // 이름만 같은 다른 사람을 막기 위해 성이 같거나, 등록된 이름이 통째로 들어 있을 때만
      if (!theirs.includes(mine.at(-1)) && !theirs.every((w) => wanted.has(w))) continue;
      const score = theirs.filter((w) => wanted.has(w)).length;
      if (score > bestScore) {
        bestScore = score;
        best = row.img.value;
      }
    }
    // 원본은 수 MB 라서 줄인 크기로
    return best && `${best.replace(/^http:/, 'https:')}?width=500`;
  } catch (e) {
    console.warn('[Wikimedia]', e.message);
    return undefined;
  }
}
