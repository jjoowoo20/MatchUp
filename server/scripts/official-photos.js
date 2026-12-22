// 이번 시즌 유니폼을 입은 공식 프로필 사진을 찾아 server/data/players.json 의 kit 에 적는다.
//   프리미어리그: 리그 공식 사진 주소 (배경 없음)
//   라리가·분데스리가·세리에 A: 이미 적혀 있는 이번 시즌 주소(KEEP)는 그대로 둔다. 구단 페이지에서 따로 모은 것이라 여기서 새로 찾지는 않는다
//   챔스·유로파·컨퍼런스 구단: UEFA 공식 사진. 흰 배경이라 받아 둔 뒤 cut-photos.py --uefa 로 배경을 지운다
// 사진 자체는 저작권이 있어 커밋하지 않고 .cache/official 에만 둔다.
// 실행: npm run players:photos   (players:build 다음에, 새 시즌이면 아래 SEASON 을 올린다)
import fs from 'node:fs';
import { BASE_LEAGUES as LEAGUES, config } from '../src/config.js';
import { photoKey, players, savePlayers } from '../src/playerIndex.js';
import { sameName, words } from '../src/enrichers/names.js';

const SEASON = 2027; // UEFA 는 시즌이 끝나는 해
// 이번 시즌 주소에 들어 있는 글자 (분데스리가·세리에 A 는 시즌 번호)
const KEEP = [`assets.laliga.com/squad/${SEASON - 1}/`, '-dfl-sea-0001ka', '/ed7fdc2a3e7b408b942ec177b7b956b5/'];
const SEASON_START = new Date(`${SEASON - 1}-07-01`);
const UA = { 'User-Agent': 'FootballInfoApp/1.0 (student project)' };
const DIR = new URL('../.cache/official/', import.meta.url);
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
async function json(url, headers = {}) {
  const res = await fetch(url, { headers: { ...UA, ...headers }, signal: AbortSignal.timeout(60_000) });
  if (!res.ok) throw new Error(`HTTP ${res.status} ${url}`);
  return res.json();
}

const people = new Map();
for (const { code } of LEAGUES) {
  const { teams } = await json(`https://api.football-data.org/v4/competitions/${code}/teams`, { 'X-Auth-Token': config.apiKey });
  for (const t of teams) for (const p of t.squad) people.set(photoKey(p.name, p.dateOfBirth), { name: p.name, dob: p.dateOfBirth, team: t.id });
}

const uefa = [];
for (const competition of [1, 14, 2019]) {
  for (let offset = 0; ; offset += 500) {
    const page = await json(`https://comp.uefa.com/v2/players?competitionId=${competition}&seasonYear=${SEASON}&phase=ALL&limit=500&offset=${offset}`);
    uefa.push(...page.map((x) => ({ id: x.id, names: [x.internationalName, x.clubShirtName].filter(Boolean), dob: x.birthDate, club: x.clubId, url: x.imageUrl })));
    await sleep(500);
    if (page.length < 500) break;
  }
}
const premier = (await json('https://fantasy.premierleague.com/api/bootstrap-static/')).elements
  .map((e) => ({ id: e.code, names: [`${e.first_name} ${e.second_name}`, e.web_name], dob: e.birth_date }));

const best = (list, p, score) => list.map((x) => [x, Math.max(...x.names.map((n) => score(n, x)))]).filter((x) => x[1] > 0).sort((a, b) => b[1] - a[1])[0]?.[0];
const byDob = (list, p) => best(list.filter((x) => x.dob === p.dob), p, (n) => sameName(p.name, n));
for (const p of people.values()) { p.premier = byDob(premier, p); p.uefa = byDob(uefa, p); }

// 생일이 며칠 다르게 등록됐거나 이름 표기가 다른 선수: 같은 구단 안에서만 다시 찾는다
const club = new Map();
for (const [team, ps] of Map.groupBy([...people.values()].filter((p) => p.uefa), (p) => p.team)) {
  const [id, list] = [...Map.groupBy(ps, (p) => p.uefa.club)].sort((a, b) => b[1].length - a[1].length)[0];
  if (list.length >= 5) club.set(team, id);
}
const used = new Set([...people.values()].map((p) => p.uefa?.id));
for (const p of people.values()) {
  if (p.uefa || !club.has(p.team)) continue;
  p.uefa = best(uefa.filter((x) => x.club === club.get(p.team) && !used.has(x.id)), p, (n, x) => {
    const same = sameName(p.name, n);
    const whole = same && (same >= 2 || words(n).join() === words(p.name).join());
    if (whole && (!p.dob || Math.abs(new Date(p.dob) - new Date(x.dob)) < 400 * 864e5)) return same;
    return p.dob && x.dob === p.dob ? 0.5 : 0;
  });
  if (p.uefa) used.add(p.uefa.id);
}

fs.mkdirSync(DIR, { recursive: true });
const queue = [...people];
const count = { premier: 0, uefa: 0 };
await Promise.all([1, 2, 3].map(async () => {
  while (queue.length) {
    const [key, p] = queue.shift();
    let kit = KEEP.some((x) => players[key]?.kit?.includes(x)) ? players[key].kit : undefined;
    if (!kit && p.premier) {
      const url = `https://resources.premierleague.com/premierleague25/photos/players/500x500/${p.premier.id}.png`;
      const res = await fetch(url, { method: 'HEAD', headers: UA }).catch(() => null);
      // 이번 시즌에 올라온 사진만 (예전 구단 유니폼일 수 있다)
      if (res?.ok && new Date(res.headers.get('last-modified')) >= SEASON_START) { kit = url; count.premier++; }
      await sleep(250);
    }
    if (!kit && p.uefa) {
      const file = new URL(`${p.uefa.id}.jpg`, DIR);
      if (!fs.existsSync(file)) {
        const res = await fetch(p.uefa.url, { headers: UA }).catch(() => null);
        if (res?.ok) fs.writeFileSync(file, Buffer.from(await res.arrayBuffer()));
        await sleep(250);
      }
      if (fs.existsSync(file)) { kit = `uefa:${p.uefa.id}`; count.uefa++; }
    }
    if (kit || players[key]) players[key] = { q: players[key]?.q, kit, photo: players[key]?.photo, img: players[key]?.img };
  }
}));
savePlayers(Object.fromEntries(Object.entries(players).sort(([a], [b]) => (a < b ? -1 : 1))));
console.log('프리미어리그', count.premier, 'UEFA', count.uefa, '/', people.size, '→ 이제 python scripts/cut-photos.py <모델> --uefa');
