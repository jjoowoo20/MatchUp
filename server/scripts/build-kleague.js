// K리그1 선수 명단을 공식 사이트(kleague.com)에서 모아 server/data/kleague.json 에 저장한다.
//   이름, 포지션, 등번호, 국적, 생년월일, 키, 연도별 기록, 공식 사진 주소
// 위키데이터 번호와 사진 주소는 다른 리그와 똑같이 players.json 에 적는다 (사진 자체는 저장하지 않는다).
// 실행: npm run kleague:build → 이어서 npm run players:build -- --resume (해외 경력까지 채우기)
import fs from 'node:fs';
import { photoKey, players, savePlayers } from '../src/playerIndex.js';
import { sameName } from '../src/enrichers/names.js';
import { CLUBS, teamIdOf } from '../src/kleagueClubs.js';
import { englishName, foreign } from './kleague-names.js';

const YEAR = Number(process.argv[2]) || 2026;
const SITE = 'https://www.kleague.com';
const PHOTOS = 'https://d2tfp74nsbbrkr.cloudfront.net/v1/player';
const UA = { 'User-Agent': 'FootballInfoApp/1.0 (student project)', 'Accept-Language': 'ko-KR,ko' };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function page(path) {
  for (let i = 0; ; i++) {
    const res = await fetch(SITE + path, { headers: UA, signal: AbortSignal.timeout(25_000) }).catch(() => null);
    if (res?.ok) return res.text();
    if (i === 3) throw new Error(`HTTP ${res?.status} ${path}`);
    await sleep(2000);
  }
}
async function each(items, n, fn) {
  const queue = [...items];
  await Promise.all(Array.from({ length: n }, async () => { while (queue.length) { await fn(queue.shift()); await sleep(100); } }));
}
const textOf = (html) => html.replace(/<(script|style)[\s\S]*?<\/\1>/g, ' ').replace(/<[^>]+>/g, '|').replace(/&nbsp;/g, ' ').replace(/&amp;/g, '&')
  .replace(/\s+/g, ' ').replace(/\s*\|[\s|]*/g, '|');

// 1. 구단별 선수 목록
const codes = JSON.parse(await (await fetch(`${SITE}/record/teamRank.do`, {
  method: 'POST', headers: { ...UA, 'Content-Type': 'application/json' }, body: JSON.stringify({ leagueId: '1', year: String(YEAR), stadium: 'all', recordType: 'rank' }),
})).text()).data.teamRank.map((t) => t.teamId);
const list = new Map();
await each(codes, 4, async (code) => {
  for (let no = 1; no < 10; no++) {
    const html = await page(`/player.do?type=active&leagueId=1&teamId=${code}&pos=all&page=${no}`);
    const found = [...html.matchAll(/onPlayerClicked\((\d+)\)[\s\S]*?<img src="([^"]*)"[\s\S]*?class="name">([^<]*)</g)].filter((m) => !list.has(m[1]));
    if (!found.length) break;
    for (const [, id, img, ko] of found) list.set(id, { id: Number(id), code, img, ko: ko.trim() });
  }
});
console.log('목록', list.size, '구단', codes.length);

// 2. 선수마다 상세 기록
const NATIONS = {
  한국: 'South Korea', 북한: 'North Korea', 브라질: 'Brazil', 포르투갈: 'Portugal', 일본: 'Japan', 스페인: 'Spain', 스웨덴: 'Sweden', 네덜란드: 'Netherlands',
  폴란드: 'Poland', 영국: 'England', 루마니아: 'Romania', 호주: 'Australia', 이탈리아: 'Italy', 코트디부아르: 'Ivory Coast', 크로아티아: 'Croatia',
  몬테네그로: 'Montenegro', 미국: 'United States', 독일: 'Germany', 프랑스: 'France', 알바니아: 'Albania', 리투아니아: 'Lithuania', 가나: 'Ghana', 그리스: 'Greece',
  요르단: 'Jordan', 콜롬비아: 'Colombia', 우크라이나: 'Ukraine', 마케도니아: 'North Macedonia', 이스라엘: 'Israel', 나이지리아: 'Nigeria', 슬로베니아: 'Slovenia',
  아이슬란드: 'Iceland', 카메룬: 'Cameroon', 세르비아: 'Serbia',
};
const POSITIONS = { GK: 'Goalkeeper', DF: 'Defence', MF: 'Midfield', FW: 'Offence' };
const num = (v) => (/^\d+$/.test(v ?? '') ? Number(v) : null);

function read(p, html) {
  const text = textOf(html).split('선수 정보|').at(-1).split('|돌아가기')[0];
  const field = (name) => text.match(new RegExp(`\\|${name}\\|([^|]*)\\|`))?.[1].trim() ?? '';
  p.position = POSITIONS[field('포지션')];
  p.number = num(field('배번'));
  p.dateOfBirth = field('생년월일').replaceAll('/', '-');
  p.nationality = NATIONS[field('국적')] ?? field('국적');
  p.height = num(field('키'));
  p.weight = num(field('몸무게'));
  p.official = field('영문명');
  // 연도|팀 다음에 [출장, 득점, 도움] 이 K리그1, K리그2, … 합계 순서로 나온다
  const cells = (text.split('|시즌별|')[1] ?? '').split('|팀별|')[0].split('|');
  p.seasons = [];
  for (let i = 0; i < cells.length; i++) {
    if (!/^(19|20)\d\d$/.test(cells[i]) || num(cells[i + 1]) !== null) continue;
    const row = [];
    for (let j = i + 2; j < cells.length && /^(-|\d+)$/.test(cells[j]) && !(/^20\d\d$/.test(cells[j])); j++) row.push(num(cells[j]) ?? 0);
    const [first, second] = [row.slice(0, 3), row.slice(3, 6)];
    const league = first[0] || !second[0] ? 1 : 2;
    p.seasons.push([Number(cells[i]), cells[i + 1], league, ...(league === 1 ? first : second)]);
  }
}
await each(list.values(), 4, async (p) => read(p, await page(`/record/playerDetail.do?playerId=${p.id}`)));

// 등번호가 없으면 은퇴 선수나 유소년이다. 같은 선수가 두 번 등록된 경우는 한글 이름이 있는 쪽만
let all = [...list.values()].filter((p) => p.number !== null && p.position && /[가-힣]/.test(p.ko));

// 3. 사진: 이번 시즌 현 소속팀 → 목록에 있는 사진
const opens = async (url) => (await fetch(url, { method: 'HEAD', headers: UA }).catch(() => null))?.ok;
await each(all, 6, async (p) => {
  const now = `${PHOTOS}/${YEAR}/${p.code}/player_${p.id}.png`;
  for (const url of new Set([now, p.img])) if (!p.photo && url.includes('/player_') && await opens(url)) p.photo = url;
});
// 사진도 없고 이번 시즌 뛴 적도 없는 선수(주로 B팀)는 뺀다
all = all.filter((p) => p.photo || p.seasons.some((s) => s[0] === YEAR && s[3] > 0));

// 4. 위키데이터: 생년월일이 같은 축구선수 중 한글 이름이 같은 사람 (외국인은 영문 이름)
const dobs = [...new Set(all.map((p) => p.dateOfBirth))];
const people = [];
for (let i = 0; i < dobs.length; i += 150) {
  const query = `SELECT ?p ?d ?en ?ko ?l WHERE { VALUES ?d { ${dobs.slice(i, i + 150).map((d) => `"${d}T00:00:00Z"^^xsd:dateTime`).join(' ')} }
    ?p wdt:P569 ?d; wdt:P106 wd:Q937857; wikibase:sitelinks ?l.
    OPTIONAL { ?p rdfs:label ?en FILTER(LANG(?en)="en") } OPTIONAL { ?p rdfs:label ?ko FILTER(LANG(?ko)="ko") } }`;
  const res = await fetch('https://query.wikidata.org/sparql', {
    method: 'POST', headers: { ...UA, Accept: 'application/sparql-results+json', 'Content-Type': 'application/x-www-form-urlencoded' }, body: `query=${encodeURIComponent(query)}`,
  });
  if (!res.ok) throw new Error(`위키데이터 ${res.status}`);
  for (const b of (await res.json()).results.bindings) {
    people.push({ q: b.p.value.split('/').pop(), dob: b.d.value.slice(0, 10), en: b.en?.value ?? '', ko: (b.ko?.value ?? '').replace(/\s*\(.*\)/, '').replaceAll(' ', ''), links: Number(b.l.value) });
  }
  await sleep(1500);
}
for (const p of all) {
  const known = foreign[p.id];
  const korean = /Korea$/.test(p.nationality);
  p.name = known?.name ?? null;
  const score = (x) => (x.ko && x.ko === p.ko.replaceAll(' ', '') ? 3 : korean ? (sameName(englishName(p.ko), x.en) >= 2 ? 2 : 0) : sameName(p.official, x.en) || sameName(x.en, p.official));
  const found = people.filter((x) => x.dob === p.dateOfBirth).map((x) => [score(x) + Math.min(x.links, 500) / 1000, score(x), x]).filter((x) => x[1]).sort((a, b) => b[0] - a[0])[0]?.[2];
  p.q = known?.q ?? found?.q;
  p.name ??= korean ? englishName(p.ko) : found?.en || p.official;
}

// 5. 저장
const names = CLUBS;
const out = {
  year: YEAR,
  players: all.sort((a, b) => a.code.localeCompare(b.code) || a.number - b.number).map((p) => ({
    id: p.id, team: teamIdOf(p.code), name: p.name, ko: p.ko, position: p.position, number: p.number, nationality: p.nationality,
    dateOfBirth: p.dateOfBirth, height: p.height, weight: p.weight, seasons: p.seasons,
  })),
};
fs.writeFileSync(new URL('../data/kleague.json', import.meta.url), `{"year":${YEAR},"players":[\n${out.players.map((p) => JSON.stringify(p)).join(',\n')}\n]}\n`);
for (const p of all) {
  const key = photoKey(p.name, p.dateOfBirth);
  players[key] = { q: p.q ?? players[key]?.q, kit: p.photo ?? players[key]?.kit, photo: players[key]?.photo, img: players[key]?.img };
}
savePlayers(Object.fromEntries(Object.entries(players).sort(([a], [b]) => (a < b ? -1 : 1))));
const unknown = new Set(all.flatMap((p) => p.seasons.map((s) => s[1])).filter((n) => !Object.values(names).some((c) => c.short.includes(n))));
console.log('선수', all.length, '사진', all.filter((p) => p.photo).length, '위키데이터', all.filter((p) => p.q).length, '모르는 구단', [...unknown].join(', '));
