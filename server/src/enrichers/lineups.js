// 구단별 포메이션과 주전 라인업. 최근 5경기의 실제 선발 명단으로 정한다.
//   프리미어리그·세리에 A: 리그 공식 경기 자료 / 라리가·분데스리가·K리그: 공식 경기 페이지 / 그 외 챔스 구단: UEFA 경기 자료
// 결과: { 구단 번호: { formation, date, matches, rows: [[선수, …], …] } }  rows 는 골키퍼부터, 각 줄은 왼쪽부터(공격 방향 기준)
import fs from 'node:fs';
import { players as known, photoKey } from '../playerIndex.js';
import { sameName } from './names.js';
import { teamIdOf } from '../kleagueClubs.js';

const DATA = new URL('../../data/lineups.json', import.meta.url);
const CACHE = new URL('../../.cache/lineups.json', import.meta.url);
const read = (file) => { try { return JSON.parse(fs.readFileSync(file, 'utf8')); } catch { return null; } };
const MAP = read(new URL('../../data/lineup-teams.json', import.meta.url)) ?? { premier: {}, laliga: {}, bundesliga: {}, serieA: {}, uefa: {} };
const ROLES = read(new URL('../../data/roles.json', import.meta.url)) ?? {}; // 세부 포지션: { "이름|생일": "FB:L" } (왼쪽 풀백)

const SEASON = 2026;
const GAMES = 5;
const MAX_AGE = 3 * 24 * 3600 * 1000;
const UA = { 'User-Agent': 'FootballInfoApp/1.0 (student project)' };
export const SERIE_A = 'https://api-sdp.legaseriea.it/v1/serie-a/football/seasons/serie-a%3A%3AFootball_Season%3A%3Aed7fdc2a3e7b408b942ec177b7b956b5'; // 2026-27
const PREMIER = 'https://sdp-prem-prod.premier-league-prod.pulselive.com/api';

let data = [read(CACHE), read(DATA)].filter(Boolean).sort((a, b) => b.at - a.at)[0] ?? { at: 0, teams: {} };
export const lineupOf = (teamId) => data.teams[teamId] ?? null;

/** 하나씩 천천히. 막히면(429/403) 그 리그는 그만둔다 */
async function get(url, type = 'json') {
  await new Promise((r) => setTimeout(r, 500));
  const res = await fetch(url, { headers: { ...UA, 'Accept-Language': url.includes('kleague.com') ? 'ko-KR,ko' : 'en' }, signal: AbortSignal.timeout(30_000) });
  if (!res.ok) throw Object.assign(new Error(`HTTP ${res.status} ${url}`), { blocked: res.status === 429 || res.status === 403 });
  return res[type]();
}

/** 외부 선수 → 우리 선수. 유니폼 사진 주소에 들어 있는 번호가 가장 확실하고, 없으면 같은 구단 안에서 이름으로 */
export function matcher(roster) {
  const list = roster.map((p) => ({ ...p, kit: known[photoKey(p.name, p.dateOfBirth?.slice(0, 10))]?.kit ?? '' }));
  const byKit = (id) => id && list.find((p) => p.kit.endsWith(`/${id}.png`) || p.kit === `uefa:${id}` || p.kit.includes(`/p${id}/`) || (id.length > 8 && p.kit.includes(id)));
  const byName = (names) => {
    let best = null;
    let top = 0;
    for (const p of list) {
      for (const n of names.filter(Boolean)) {
        const score = Math.max(sameName(p.name, n), sameName(n, p.name));
        if (score > top) { top = score; best = p; }
      }
    }
    return best;
  };
  return ({ id, names, number, dateOfBirth = null }) => {
    const p = byKit(id) || byName(names);
    return p ? { id: p.id, name: p.name, dateOfBirth: p.dateOfBirth, number } : { id: null, name: names.find(Boolean), dateOfBirth, number };
  };
}

/** 경기들 [{ date, formation, rows }] → 가장 자주 쓴 포메이션 + 그 포메이션 경기 중 주전이 가장 많이 나온 선발 */
function choose(games) {
  const recent = games.sort((a, b) => b.date.localeCompare(a.date)).slice(0, GAMES);
  if (!recent.length) return null;
  const keyOf = (p) => p.id ?? p.name;
  const starts = {};
  for (const g of recent) for (const p of g.rows.flat()) starts[keyOf(p)] = (starts[keyOf(p)] ?? 0) + 1;
  const uses = {};
  for (const g of recent) uses[g.formation] = (uses[g.formation] ?? 0) + 1;
  // 횟수가 같으면 더 최근에 쓴 포메이션
  const formation = recent.map((g) => g.formation).sort((a, b) => uses[b] - uses[a])[0];
  const total = (g) => g.rows.flat().reduce((sum, p) => sum + starts[keyOf(p)], 0);
  const best = recent.filter((g) => g.formation === formation).sort((a, b) => total(b) - total(a))[0];
  return { formation, date: best.date, matches: recent.length, used: uses[formation], rows: best.rows };
}

async function premier(rosters, add, { premierWeek }) {
  const all = [];
  for (let week = premierWeek; week > 0 && week > premierWeek - GAMES - 2; week--) {
    all.push(...(await get(`${PREMIER}/v2/matches?competition=8&season=${SEASON}&matchweek=${week}&_limit=20`)).data);
  }
  const done = all.filter((m) => m.period === 'FullTime').sort((a, b) => b.kickoff.localeCompare(a.kickoff));
  const left = Object.fromEntries(Object.values(MAP.premier).map((id) => [id, GAMES]));
  for (const m of done) {
    const sides = [[m.homeTeam.id, 'home_team'], [m.awayTeam.id, 'away_team']].filter(([id]) => left[MAP.premier[id]] > 0);
    if (!sides.length) continue;
    const lineups = await get(`${PREMIER}/v3/matches/${m.matchId}/lineups`);
    for (const [pid, side] of sides) {
      const t = lineups[side];
      const team = MAP.premier[pid];
      if (!t?.formation?.lineup?.length) continue;
      const find = matcher(rosters.get(team) ?? []);
      const byId = new Map(t.players.map((p) => [p.id, p]));
      left[team]--;
      add(team, {
        date: m.kickoff.slice(0, 10),
        formation: t.formation.formation,
        // 원본은 오른쪽 선수부터 적혀 있다
        rows: t.formation.lineup.map((row) => row.map((id) => {
          const p = byId.get(id);
          return find({ id, names: [`${p.firstName} ${p.lastName}`, p.knownName, p.lastName], number: Number(p.shirtNum) || null });
        }).reverse()),
      });
    }
  }
}

async function laliga(rosters, add, { laligaMatches: matches }) {
  const european = new Set(Object.values(MAP.uefa)); // 자리 좌표가 있는 UEFA 자료가 더 정확하다
  const left = Object.fromEntries(Object.keys(MAP.laliga).filter((id) => !european.has(Number(id))).map((id) => [id, GAMES]));
  const done = matches.filter((m) => m.status === 'FINISHED').sort((a, b) => b.utcDate.localeCompare(a.utcDate));
  for (const m of done) {
    if (!(left[m.homeTeam.id] > 0 || left[m.awayTeam.id] > 0)) continue;
    const slug = `temporada-${SEASON}-${SEASON + 1}-laliga-ea-sports-${MAP.laliga[m.homeTeam.id]}-${MAP.laliga[m.awayTeam.id]}-${m.matchday}`;
    let page;
    try {
      const html = await get(`https://www.laliga.com/en-GB/match/${slug}`, 'text');
      page = JSON.parse(html.match(/<script id="__NEXT_DATA__"[^>]*>([\s\S]*?)<\/script>/)[1]).props.pageProps;
    } catch (e) {
      if (e.blocked) throw e;
      continue; // 주소가 다른 경기는 건너뛴다
    }
    for (const [side, team] of [['home', m.homeTeam.id], ['away', m.awayTeam.id]]) {
      const starts = page.data?.lineups?.[side]?.starts ?? [];
      const digits = String(page.match?.[`${side}_formation`] ?? '').split('').map(Number);
      if (!(left[team] > 0) || starts.length !== 11 || digits.reduce((a, b) => a + b, 0) !== 10) continue;
      const find = matcher(rosters.get(team) ?? []);
      const list = [...starts].sort((a, b) => a.position - b.position).map((s) => find({
        id: JSON.stringify(s.photos ?? '').match(/\/p(\d+)\//)?.[1],
        names: [s.person.name, s.person.nickname],
        number: s.shirt_number,
      }));
      left[team]--;
      add(team, {
        date: m.utcDate.slice(0, 10),
        formation: digits.join('-'),
        rows: [[list.shift()], ...place(list, digits, rosters.get(team) ?? [])],
      });
    }
  }
}

// 세부 포지션별 앞뒤 순서 (작을수록 수비 쪽)
const DEPTH = { CB: 0, D: 1, FB: 2, WB: 3, DM: 4, CM: 5, AM: 6, W: 7, SS: 8, F: 9, ST: 10 };
const BY_LINE = { Defence: 'D', Midfield: 'CM', Offence: 'F' };

/** 라리가 자료에는 선발 11명과 포메이션만 있고 자리가 없어서, 선수의 세부 포지션으로 앞뒤와 좌우를 정한다 */
function place(outfield, sizes, roster) {
  const list = outfield.map((p) => {
    const [role, side] = (ROLES[photoKey(p.name, p.dateOfBirth?.slice(0, 10))] ?? '').split(':');
    return { p, side, role: role || BY_LINE[roster.find((x) => x.id === p.id)?.position] || 'CM' };
  }).sort((a, b) => DEPTH[a.role] - DEPTH[b.role]);
  return sizes.map((n) => {
    const row = list.splice(0, n);
    const wide = (x) => ['FB', 'WB', 'W'].includes(x.role);
    const left = row.filter((x) => x.side === 'L');
    const right = row.filter((x) => x.side === 'R');
    const middle = row.filter((x) => !x.side);
    // 좌우를 모르는 측면 선수는 비어 있는 바깥 자리로
    for (const x of middle.filter(wide)) {
      if (!left.length) left.push(x); else if (!right.length) right.push(x); else continue;
      middle.splice(middle.indexOf(x), 1);
    }
    left.sort((a, b) => wide(b) - wide(a));
    right.sort((a, b) => wide(a) - wide(b));
    return [...left, ...middle, ...right].map((x) => x.p);
  });
}

// UEFA 좌표는 같은 줄이라도 높이가 조금씩 달라서, 아는 포메이션 가운데 가장 잘 맞는 것으로 줄을 나눈다
const FORMATIONS = ['4-4-2', '4-3-3', '4-2-3-1', '4-1-4-1', '4-5-1', '4-4-1-1', '4-3-1-2', '4-3-2-1', '4-1-3-2', '4-2-2-2',
  '3-4-3', '3-5-2', '3-4-2-1', '3-4-1-2', '3-1-4-2', '3-5-1-1', '5-3-2', '5-4-1', '5-2-3'];
function fit(outfield) {
  const sorted = [...outfield].sort((a, b) => a.fieldCoordinate.y - b.fieldCoordinate.y);
  let best = null;
  for (const formation of FORMATIONS) {
    let at = 0;
    let cost = 0;
    const rows = formation.split('-').map((n) => {
      const row = sorted.slice(at, at += Number(n));
      const mean = row.reduce((sum, p) => sum + p.fieldCoordinate.y, 0) / row.length;
      cost += 1500 + row.reduce((sum, p) => sum + (p.fieldCoordinate.y - mean) ** 2, 0);
      return row;
    });
    if (!best || cost < best.cost) best = { cost, formation, rows };
  }
  return best;
}

/** 줄 높이(y, 큰 쪽이 수비)와 좌우(x, 작은 쪽이 왼쪽)가 있는 자료 → 포메이션 숫자대로 줄을 나눈다 */
function byPosition(outfield, formation) {
  const sorted = [...outfield].sort((a, b) => b.y - a.y);
  const sizes = formation.split('-').map(Number);
  if (sizes.reduce((a, b) => a + b, 0) !== sorted.length) return null;
  return sizes.map((n) => sorted.splice(0, n).sort((a, b) => a.x - b.x));
}

async function serieA(rosters, add) {
  const left = Object.fromEntries(Object.values(MAP.serieA).map((id) => [id, GAMES]));
  const { matches } = await get(`${SERIE_A}/matches?locale=en-GB`);
  const done = matches.filter((m) => m.status === 'FINISHED').sort((a, b) => b.matchDateUtc.localeCompare(a.matchDateUtc));
  for (const m of done) {
    const sides = ['home', 'away'].filter((s) => left[MAP.serieA[m[s].teamId]] > 0);
    if (!sides.length) continue;
    const lineups = await get(`${SERIE_A}/matches/${encodeURIComponent(m.matchId)}/lineups?locale=en-GB`);
    for (const s of sides) {
      const team = MAP.serieA[m[s].teamId];
      const { fielded = [], tacticalFormation: formation } = lineups[s] ?? {};
      const spots = fielded.map((p) => ({ p, x: Number(p.tacticalXPosition), y: Number(p.tacticalYPosition) }));
      const keeper = spots.find((q) => q.p.isGoalkeeper);
      const rows = keeper && formation && spots.every((q) => Number.isFinite(q.y)) && byPosition(spots.filter((q) => q !== keeper), formation);
      if (!rows) continue;
      const find = matcher(rosters.get(team) ?? []);
      left[team]--;
      add(team, {
        date: m.matchDateUtc.slice(0, 10),
        formation,
        rows: [[keeper], ...rows].map((row) => row.map(({ p }) => find({
          id: p.playerId.split('::').pop(), names: [p.shortName, p.displayName], number: Number(p.bibNumber) || null,
        }))),
      });
    }
  }
}

async function bundesliga(rosters, add, { bundesligaWeek }) {
  const left = Object.fromEntries(Object.values(MAP.bundesliga).map((id) => [id, GAMES]));
  const base = `https://www.bundesliga.com/en/bundesliga/matchday/${SEASON}-${SEASON + 1}`;
  for (let week = bundesligaWeek; week > 0 && week > bundesligaWeek - GAMES - 1; week--) {
    const list = await get(`${base}/${week}`, 'text');
    const slugs = new Set([...list.matchAll(new RegExp(`matchday/${SEASON}-${SEASON + 1}/${week}/([a-z0-9-]+-vs-[a-z0-9-]+)`, 'g'))].map((m) => m[1]));
    for (const slug of slugs) {
      const teams = slug.split('-vs-').map((x) => MAP.bundesliga[x]);
      if (!teams.some((t) => left[t] > 0)) continue;
      const html = await get(`${base}/${week}/${slug}/lineup`, 'text');
      const date = html.match(/"plannedKickOff":"(\d{4}-\d{2}-\d{2})/)?.[1] ?? html.match(/"startDate":"(\d{4}-\d{2}-\d{2})/)?.[1];
      // 페이지 안에 원정, 홈 순서로 들어 있다
      for (const [side, team] of [['home', teams[0]], ['away', teams[1]]]) {
        const from = html.indexOf(`"${side}":{"bench"`);
        const at = html.indexOf('"startingEleven":', from);
        const formation = html.slice(at).match(/"tacticalFormationName":"([\d-]+)"/)?.[1];
        if (from < 0 || at < 0 || !date || !formation || !(left[team] > 0)) continue;
        const part = html.slice(at, html.indexOf('"tacticalFormationName"', at));
        const spots = [...part.matchAll(/"dflDatalibraryObjectId":"([^"]+)"[^}]*?"name":"([^"]+)","position":\{"x":([\d.]+),"y":([\d.]+)\},"role":"([A-Z]+)","shirtNumber":(\d+)/g)]
          .map(([, id, name, x, y, role, number]) => ({ id: id.toLowerCase(), name, x: Number(x), y: Number(y), role, number: Number(number) }));
        const keeper = spots.find((p) => p.role === 'GOALKEEPER');
        const rows = keeper && spots.length === 11 && byPosition(spots.filter((p) => p !== keeper), formation);
        if (!rows) continue;
        const find = matcher(rosters.get(team) ?? []);
        left[team]--;
        add(team, { date, formation, rows: [[keeper], ...rows].map((row) => row.map((p) => find({ id: p.id, names: [p.name], number: p.number }))) });
      }
    }
  }
}

async function kLeague(rosters, add, { kLeague: source }) {
  if (!source) return;
  const left = {};
  for (const m of [...source.matches].sort((a, b) => b.utcDate.localeCompare(a.utcDate))) {
    const sides = [[m.homeTeam.id, 'h'], [m.awayTeam.id, 'a']].filter(([id]) => (left[id] ??= GAMES) > 0);
    if (!sides.length) continue;
    const html = await get(`https://www.kleague.com/match.do?year=${Math.floor(m.id / 1000)}&leagueId=1&gameId=${m.id % 1000}&meetSeq=1`, 'text');
    const spots = [...html.matchAll(/playerDetailPop\('(K\d+)', '(\d+)'\)"[^>]*top: ([\d.]+)%; left: ([\d.]+)%[^>]*>[\s\S]*?<p[^>]*>\s*(\d+)\.([^<(]+)/g)]
      .map(([, code, id, top, x, number, name]) => ({ team: teamIdOf(code), id: Number(id), top: Number(top), x: Number(x), number: Number(number), name: name.trim() }));
    for (const [team, side] of sides) {
      const formation = html.match(new RegExp(`\\.${side}Formation"\\)\\.text\\(separateNumber\\('(\\d+)'`))?.[1].split('').join('-');
      // 그림에서 홈은 오른쪽으로, 원정은 왼쪽으로 공격한다
      const mine = spots.filter((p) => p.team === team).map((p) => ({ ...p, y: side === 'h' ? -p.x : p.x, x: side === 'h' ? p.top : 100 - p.top }));
      const [keeper, ...outfield] = [...mine].sort((a, b) => b.y - a.y);
      const rows = formation && mine.length === 11 && byPosition(outfield, formation);
      if (!rows) continue;
      left[team]--;
      add(team, {
        date: m.utcDate.slice(0, 10),
        formation,
        rows: [[keeper], ...rows].map((row) => row.map((p) => {
          const known = source.players.get(p.id);
          return { id: known ? p.id : null, name: known?.name ?? p.name, dateOfBirth: known?.dateOfBirth ?? null, number: p.number };
        })),
      });
    }
  }
}

async function uefa(rosters, add) {
  const skip = new Set([MAP.premier, MAP.bundesliga, MAP.serieA].flatMap((m) => Object.values(m)));
  const left = Object.fromEntries(Object.values(MAP.uefa).filter((id) => !skip.has(id)).map((id) => [id, GAMES]));
  const matches = [];
  for (const competition of [1, 14, 2019]) { // 챔스, 유로파, 컨퍼런스
    matches.push(...await get(`https://match.uefa.com/v5/matches?competitionId=${competition}&seasonYear=${SEASON + 1}&phase=TOURNAMENT&order=DESC&offset=0&limit=100&status=FINISHED`));
  }
  for (const m of matches.sort((a, b) => b.kickOffTime.dateTime.localeCompare(a.kickOffTime.dateTime))) {
    const sides = ['homeTeam', 'awayTeam'].filter((s) => left[MAP.uefa[m[s].id]] > 0);
    if (!sides.length) continue;
    const lineups = await get(`https://match.uefa.com/v5/matches/${m.id}/lineups`);
    for (const s of sides) {
      const team = MAP.uefa[m[s].id];
      const field = lineups[s]?.field ?? [];
      if (field.length !== 11 || field.some((p) => !p.fieldCoordinate)) continue;
      const find = matcher(rosters.get(team) ?? []);
      const keeper = field.find((p) => p.type === 'GOALKEEPER') ?? field.toSorted((a, b) => a.fieldCoordinate.y - b.fieldCoordinate.y)[0];
      const { formation, rows } = fit(field.filter((p) => p !== keeper));
      left[team]--;
      add(team, {
        date: m.kickOffTime.dateTime.slice(0, 10),
        formation,
        // x 가 큰 쪽이 왼쪽
        rows: [[keeper], ...rows].map((ps) => ps.sort((a, b) => b.fieldCoordinate.x - a.fieldCoordinate.x)
          .map((p) => find({ id: p.player.id, names: [p.player.internationalName, p.player.clubShirtName], number: p.jerseyNumber ?? null, dateOfBirth: p.player.birthDate }))),
      });
    }
  }
}

/** 새로 받아서 저장한다. rosters: Map(구단 번호 → 선수들), laligaMatches: 이번 시즌 라리가 경기, premierWeek·bundesligaWeek: 최근 라운드 */
export async function refreshLineups({ rosters, laligaMatches, premierWeek, bundesligaWeek, kLeague: kLeagueSource, file = CACHE }) {
  const games = {};
  const add = (team, game) => (games[team] ??= []).push(game);
  for (const [name, load] of [['프리미어리그', premier], ['라리가', laliga], ['분데스리가', bundesliga], ['세리에 A', serieA], ['K리그', kLeague], ['UEFA', uefa]]) {
    await load(rosters, add, { laligaMatches, premierWeek, bundesligaWeek, kLeague: kLeagueSource }).catch((e) => console.warn(`[라인업] ${name}:`, e.message));
  }
  const teams = { ...data.teams }; // 이번에 못 받은 구단은 전 것을 그대로
  for (const [team, list] of Object.entries(games)) teams[team] = choose(list) ?? teams[team];
  data = { at: Date.now(), teams };
  fs.mkdirSync(new URL('.', file), { recursive: true });
  fs.writeFileSync(file, `{"at":${data.at},"teams":{\n${Object.entries(teams).map(([k, v]) => `"${k}":${JSON.stringify(v)}`).join(',\n')}\n}}\n`);
  return data;
}
export const lineupsAreOld = () => Date.now() - data.at > MAX_AGE;
