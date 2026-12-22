// 전 리그 선수 명단 → 사진 주소(server/data/players.json)와 클럽 경력(careers.json)을 미리 모은다.
// 선수를 볼 때마다 부르면 위키미디어 호출 한도에 걸려서, 한 번에 모아 두고 쓴다.
// 이적 시장이 끝난 뒤 다시 실행하면 된다: npm run players:build   (10분 정도, .env 의 FOOTBALL_API_KEY 필요)
//   npm run players:build -- --squads   TheSportsDB 에서 배경 없는 사진까지 구단별로 모음 (20분 정도)
//   npm run players:build -- --resume   전에 모은 경력은 그대로 두고 새 선수만
import fs from 'node:fs';
import { BASE_LEAGUES as LEAGUES, config } from '../src/config.js';
import { careers, photoKey, saveCareers, savePlayers, players as saved } from '../src/playerIndex.js';
import { readInfobox } from '../src/enrichers/infobox.js';
import { isNational, readStory } from '../src/enrichers/wikidata.js';
import { words, sameName } from '../src/enrichers/names.js';

const kLeague = (() => {
  try { return JSON.parse(fs.readFileSync(new URL('../data/kleague.json', import.meta.url), 'utf8')).players; } catch { return []; }
})();
const RESUME = process.argv.includes('--resume');
const UA = { 'User-Agent': 'FootballInfoApp/1.0 (student project)' };
const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
const chunk = (a, n) => Array.from({ length: Math.ceil(a.length / n) }, (_, i) => a.slice(i * n, i * n + n));

async function getJson(url, headers = {}, tries = 5) {
  for (let i = 0; ; i++) {
    try {
      const res = await fetch(url, { headers: { ...UA, ...headers }, signal: AbortSignal.timeout(60_000) });
      if (res.ok) return await res.json();
      throw new Error(`HTTP ${res.status}`);
    } catch (e) {
      if (i >= tries) throw new Error(`${e.message} ${url.slice(0, 80)}`);
      console.warn('  다시 시도:', e.message, url.slice(0, 60));
      await sleep(/429/.test(e.message) ? 15_000 * (i + 1) : 3000 * (i + 1));
    }
  }
}
/** 위키미디어 API: 한 번에 하나씩, 서버가 쉬라고 하면(Retry-After) 그만큼 쉰다 */
async function wiki(url) {
  for (let i = 0; i < 20; i++) {
    await sleep(2500);
    const res = await fetch(url, { headers: UA, signal: AbortSignal.timeout(60_000) }).catch(() => null);
    if (res?.ok) return res.json();
    await sleep((Number(res?.headers.get('retry-after')) || 5) * 1000 + 3000 * (i + 1));
  }
  throw new Error(`위키미디어 응답 없음: ${url.slice(0, 80)}`);
}
/** 동시에 n 개씩 */
async function each(items, n, fn) {
  const queue = [...items];
  await Promise.all(Array.from({ length: n }, async () => {
    while (queue.length) {
      const item = queue.shift();
      try { await fn(item); } catch (e) { console.warn('  건너뜀:', e.message); }
    }
  }));
}

// 1. 명단
const people = new Map();
const teams = new Map();
for (const { code } of LEAGUES) {
  const { teams: list } = await getJson(`https://api.football-data.org/v4/competitions/${code}/teams`, { 'X-Auth-Token': config.apiKey });
  for (const t of list) {
    teams.set(t.id, t);
    for (const p of t.squad) {
      const key = photoKey(p.name, p.dateOfBirth);
      people.set(key, { ...saved[key], name: p.name, dob: p.dateOfBirth, team: t.id });
    }
  }
}
// K리그 명단은 공식 사이트에서 모아 둔 것 (npm run kleague:build)
for (const p of kLeague) {
  const key = photoKey(p.name, p.dateOfBirth);
  teams.set(p.team, { id: p.team, name: '' });
  people.set(key, { ...saved[key], name: p.name, dob: p.dateOfBirth, team: p.team });
}
console.log('선수', people.size, '구단', teams.size);

// 2. 생년월일이 같은 축구선수 중 이름이 맞는 사람 = 위키데이터 번호 + 대표 사진
const byDob = Map.groupBy([...people.values()].filter((p) => p.dob), (p) => p.dob);
await each(chunk([...byDob.keys()], 40), 2, async (dobs) => {
  const query = `SELECT ?p ?dob ?label ?img ?links WHERE {
    VALUES ?dob { ${dobs.map((d) => `"${d}T00:00:00Z"^^xsd:dateTime`).join(' ')} }
    ?p wdt:P569 ?dob; wdt:P106 wd:Q937857; rdfs:label ?label; wikibase:sitelinks ?links. FILTER(LANG(?label) IN ("en","mul"))
    OPTIONAL { ?p wdt:P18 ?img } }`;
  const data = await getJson(`https://query.wikidata.org/sparql?query=${encodeURIComponent(query)}`, { Accept: 'application/sparql-results+json' });
  for (const row of data.results.bindings) {
    for (const p of byDob.get(row.dob.value.slice(0, 10)) ?? []) {
      const same = sameName(p.name, row.label.value);
      // 같은 사람이 두 번 등록된 경우가 있어서, 이름이 똑같이 맞으면 위키백과 문서가 많은 쪽
      const score = same && same + Math.min(Number(row.links.value), 500) / 1000;
      if (score > (p.score ?? 0)) {
        p.score = score;
        const q = row.p.value.split('/').pop();
        const img = row.img?.value.includes('/Special:FilePath/') && `${row.img.value.replace(/^http:/, 'https:')}?width=500`;
        p.img = img || (q === p.q ? p.img : undefined); // 전에 찾아 둔 사진은 유지
        p.q = q;
      }
    }
  }
});
const all = [...people.values()];
const count = (f) => all.filter(f).length;
console.log('위키데이터', count((p) => p.q), '사진', count((p) => p.img));

const write = () => {
  // 서버가 그동안 찾은 TheSportsDB 사진도 합친다
  let cache = {};
  try { cache = JSON.parse(fs.readFileSync(new URL('../.cache/photos.json', import.meta.url), 'utf8')); } catch { /* 없음 */ }
  const out = { ...saved }; // 구단 화면에서만 나오는 유스 선수처럼 명단에 없는 사람도 남긴다
  for (const [key, p] of [...people].sort(([a], [b]) => (a < b ? -1 : 1))) {
    const cut = p.photo ?? (cache[key]?.url?.includes('/cutout/') ? cache[key].url : undefined);
    if (p.q || p.img || p.kit || cut) out[key] = { q: p.q, kit: p.kit, photo: cut, img: p.img };
  }
  savePlayers(out);
  const ok = (p) => out[photoKey(p.name, p.dob)];
  console.log('저장', Object.keys(out).length, '사진 있음', count((p) => ok(p)?.photo || ok(p)?.img), '/', all.length);
};
write();

// 3. 위키데이터에서 경력, 수상, 키, 출생지 → server/data/careers.json
const withQ = all.filter((p) => p.q);
const pages = new Map(); // 위키데이터 번호 → 위키백과 문서 제목
const stories = {};
if (RESUME) Object.assign(stories, careers.stories);
for (const ps of chunk(withQ.filter((p) => !stories[p.q]), 50)) {
  const { entities } = await wiki(`https://www.wikidata.org/w/api.php?action=wbgetentities&format=json&props=claims|sitelinks&ids=${ps.map((p) => p.q).join('|')}`);
  for (const p of ps) {
    const e = entities[p.q];
    if (!e?.claims) continue;
    pages.set(p.q, e.sitelinks ?? {});
    stories[p.q] = readStory(e);
  }
  process.stdout.write('.');
}
const ids = [...new Set(Object.values(stories).flatMap((s) => [...s.spells, ...s.awards].map((x) => x.id).concat(s.birth ?? [])))];
console.log('\n경력', Object.keys(stories).length, '이름을 가져올 구단·상·도시', ids.length);
const labels = RESUME ? { ...careers.labels } : {};
for (const part of chunk(ids.filter((id) => !labels[id]), 50)) {
  const { entities } = await wiki(`https://www.wikidata.org/w/api.php?action=wbgetentities&format=json&props=labels&languages=ko|en|mul&ids=${part.join('|')}`);
  for (const id of part) {
    const l = entities[id]?.labels ?? {};
    const en = l.en?.value ?? l.mul?.value ?? l.ko?.value;
    if (en) labels[id] = l.ko ? [en, l.ko.value] : [en];
  }
  process.stdout.write('.');
}
// 우리 구단 ↔ 위키데이터 구단: 그 구단 선수들의 "현재 소속" 중 가장 많은 곳
const votes = {};
for (const p of withQ) {
  for (const s of stories[p.q]?.spells ?? []) {
    if (s.to || s.ended || !labels[s.id] || isNational(labels[s.id][0])) continue;
    const v = votes[p.team] ??= {};
    v[s.id] = (v[s.id] ?? 0) + 1;
  }
}
const clubs = {};
for (const [team, v] of Object.entries(votes)) {
  const [club, n] = Object.entries(v).sort((x, y) => y[1] - x[1])[0];
  if (n >= 3) clubs[club] = Number(team);
}
// 영어 위키백과 정보 상자: 더 최신인 경력 + 유스팀
const boxes = withQ.filter((p) => stories[p.q]?.en && !stories[p.q].box);
for (const ps of chunk(boxes, 50)) {
  const byTitle = new Map(ps.map((p) => [stories[p.q].en, p]));
  const { query } = await wiki(`https://en.wikipedia.org/w/api.php?action=query&format=json&prop=revisions&rvprop=content&rvslots=main&rvsection=0&titles=${encodeURIComponent([...byTitle.keys()].join('|'))}`);
  for (const page of Object.values(query?.pages ?? {})) {
    const p = byTitle.get(page.title);
    const box = p && readInfobox(page.revisions?.[0]?.slots?.main?.['*'] ?? '');
    if (box?.length) stories[p.q].box = box;
  }
  process.stdout.write('.');
}
const pageInfo = RESUME ? { ...careers.pages } : {};
const saveAll = () => saveCareers({ clubs, labels, pages: pageInfo, stories });
saveAll();
// 정보 상자에 나온 구단 문서 → 위키데이터 번호와 한국어 이름
const titles = [...new Set(Object.values(stories).flatMap((s) => (s.box ?? []).map((x) => x.page)))].filter((t) => t && !pageInfo[t]);
console.log('\n정보 상자', Object.values(stories).filter((s) => s.box).length, '구단 문서', titles.length);
for (const part of chunk(titles, 50)) {
  const { query } = await wiki(`https://en.wikipedia.org/w/api.php?action=query&format=json&redirects=1&prop=pageprops|langlinks&ppprop=wikibase_item&lllang=ko&lllimit=500&titles=${encodeURIComponent(part.join('|'))}`);
  const moved = Object.fromEntries([...(query?.normalized ?? []), ...(query?.redirects ?? [])].map((r) => [r.from, r.to]));
  const byTitle = Object.fromEntries(Object.values(query?.pages ?? {}).map((x) => [x.title, x]));
  for (const t of part) {
    let to = t;
    for (let i = 0; i < 3 && moved[to]; i++) to = moved[to];
    const x = byTitle[to];
    if (x) pageInfo[t] = [x.pageprops?.wikibase_item ?? null, x.langlinks?.[0]?.['*'].replace(/\s*\(.*?\)/g, '') ?? null];
  }
  process.stdout.write('.');
}
// 정보 상자의 "현재 소속" 이 더 정확해서, 셀 만큼 있으면 위키데이터로 정한 것보다 먼저 쓴다
for (const [team, ps] of Map.groupBy(withQ, (p) => p.team)) {
  const v = {};
  for (const x of ps.flatMap((p) => stories[p.q]?.box ?? [])) {
    const id = pageInfo[x.page]?.[0];
    if (id && x.from && !x.to && !x.youth && !x.national) v[id] = (v[id] ?? 0) + 1;
  }
  const [club, n] = Object.entries(v).sort((a, b) => b[1] - a[1])[0] ?? [];
  if (!(n >= 3)) continue;
  for (const id of Object.keys(clubs)) if (clubs[id] === team) delete clubs[id];
  clubs[club] = team;
}
// 동명이인 거르기: 지금 구단에 있었던 적이 없는데, 생일이 불확실하거나(1월 1일) 이미 몇 년 전에 경력이 끝난 사람
const suspects = withQ.filter((p) => {
  const s = stories[p.q];
  const spells = (s?.box ?? s?.spells ?? []).filter((x) => !x.national);
  if (!spells.length || spells.some((x) => clubs[x.id ?? pageInfo[x.page]?.[0]] === p.team)) return false;
  const last = Math.max(...spells.map((x) => Number((x.to ?? (x.ended ? x.from : null) ?? '9999').slice(0, 4))));
  return p.dob.endsWith('-01-01') || last < new Date().getFullYear() - 3;
});
for (const p of suspects) { p.q = undefined; p.img = undefined; }
console.log('\n동명이인으로 보고 뺌:', suspects.map((p) => p.name).join(', '));
saveAll();
console.log('\n구단 연결', Object.keys(clubs).length, '/', teams.size);

// 4. 대표 사진이 없으면: 각 나라 위키백과 문서의 자유 라이선스 사진
const LANGS = ['en', 'es', 'de', 'fr', 'it', 'pt', 'nl', 'tr', 'no', 'da', 'uk', 'pl', 'cs', 'ca', 'ru', 'ar'];
const filePath = (title) => `https://commons.wikimedia.org/wiki/Special:FilePath/${encodeURIComponent(title.replace(/^File:/, '').replaceAll(' ', '_'))}?width=500`;
const isPhoto = (n) => /\.(jpe?g|png|webp)$/i.test(n) && !/logo|flag|crest|badge|signature|stadium|firma|kit/i.test(n);
const noImg = () => all.filter((p) => p.q && !p.img);
for (const lang of LANGS) { // --resume 면 새로 추가된 선수만
  const need = noImg().filter((p) => pages.get(p.q)?.[`${lang}wiki`]); // --resume 면 새 선수만
  for (const ps of chunk(need, 50)) {
    const byTitle = new Map(ps.map((p) => [pages.get(p.q)[`${lang}wiki`].title, p]));
    const data = await wiki(`https://${lang}.wikipedia.org/w/api.php?action=query&format=json&prop=pageimages&piprop=name|original&pilicense=free&pilimit=50&titles=${encodeURIComponent([...byTitle.keys()].join('|'))}`);
    for (const page of Object.values(data.query?.pages ?? {})) {
      const p = byTitle.get(page.title);
      // 공용(commons)에 있는 파일만
      if (p && page.pageimage && isPhoto(page.pageimage) && page.original?.source.includes('/commons/')) p.img = filePath(page.pageimage);
    }
  }
}
write();

// 그래도 없으면: 커먼스에서 "이 선수가 찍힌 사진"으로 표시된 파일 (파일 이름에 성이 있을 때만)
for (const ps of chunk(noImg(), 15)) {
  const search = ps.map((p) => `P180=${p.q}`).join('|');
  const data = await wiki(`https://commons.wikimedia.org/w/api.php?action=query&format=json&list=search&srnamespace=6&srlimit=100&srsearch=${encodeURIComponent(`haswbstatement:${search}`)}`);
  const files = (data.query?.search ?? []).map((x) => x.title).filter(isPhoto);
  for (const p of ps) {
    const mine = files.filter((t) => words(p.name).every((w) => words(t).includes(w)));
    const best = mine.find((t) => /crop/i.test(t)) ?? mine[0];
    if (best) p.img = filePath(best);
  }
}
write();

// 5. (선택) TheSportsDB 구단별 명단 10명씩: 배경 없는 사진
if (process.argv.includes('--squads')) {
  const api = async (p) => { await sleep(6000); return getJson(`https://www.thesportsdb.com/api/v1/json/${config.theSportsDbKey}${p}`); };
  for (const t of teams.values()) {
    try {
      const name = t.name.replace(/\b(FC|CF|AFC|SK|FK|AS|AC|SC|RC|CA|RCD|UD|SL)\b/g, ' ').replace(/\s+/g, ' ').trim();
      const found = ((await api(`/searchteams.php?t=${encodeURIComponent(name)}`)).teams ?? []).find((x) => x.strSport === 'Soccer' && x.strGender !== 'Female');
      const list = found ? (await api(`/lookup_all_players.php?id=${found.idTeam}`)).player ?? [] : [];
      let n = 0;
      for (const x of list) {
        const url = x.strCutout || x.strRender;
        const p = all.find((y) => y.dob === x.dateBorn && sameName(y.name, x.strPlayer));
        if (p && url && !p.photo) { p.photo = url; n++; }
      }
      console.log(' ', t.name, found ? `+${n}` : '못 찾음');
    } catch (e) { console.warn('  건너뜀:', t.name, e.message); }
  }
  write();
}
