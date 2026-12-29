// football-data.org v4 어댑터 (무료 티어에 프리미어리그, 챔피언스리그, 라리가 포함)
// 문서: https://www.football-data.org/documentation/api
import fs from 'node:fs';
import { cached } from '../cache.js';
import { BASE_LEAGUES as LEAGUES, config } from '../config.js';
import { createDiskCache } from '../diskCache.js';
import { positionOf } from '../playerIndex.js';
import { standingsFromMatches } from '../standings.js';
import { createWindowLimiter, lateTracker, within } from '../rateLimit.js';

const BASE_URL = 'https://api.football-data.org/v4';

const acquire = createWindowLimiter(10); // 무료 플랜: 분당 10회

async function request(path) {
  const call = async () => {
    await acquire();
    return fetch(`${BASE_URL}${path}`, { headers: { 'X-Auth-Token': config.apiKey } });
  };
  let res = await call();
  if (res.status === 429) {
    // 한도 초과: 곧 풀리면 기다렸다가 한 번만 더 (앱은 30초까지 기다림)
    const reset = Number(res.headers.get('x-requestcounter-reset')) || 60;
    if (reset <= 20) {
      await new Promise((r) => setTimeout(r, (reset + 1) * 1000));
      res = await call();
    }
  }
  if (!res.ok) {
    const err = new Error(`football-data.org ${res.status}: ${await res.text()}`);
    err.status = res.status === 429 ? 429 : 502;
    throw err;
  }
  return res.json();
}

// ---- 응답 -> 공통 모델 변환 ----
const toTeam = (t) => ({
  id: t.id,
  name: t.name,
  shortName: t.shortName ?? t.name,
  tla: t.tla ?? null,
  crest: t.crest ?? null,
});

const toMatch = (m) => ({
  id: m.id,
  utcDate: m.utcDate,
  status: m.status, // SCHEDULED | TIMED | IN_PLAY | PAUSED | FINISHED ...
  matchday: m.matchday ?? null,
  homeTeam: toTeam(m.homeTeam),
  awayTeam: toTeam(m.awayTeam),
  score: {
    home: m.score?.fullTime?.home ?? null,
    away: m.score?.fullTime?.away ?? null,
  },
});

// ---- provider 함수 ----
export async function getStandings(league) {
  const data = await request(`/competitions/${league}/standings`);
  const total = data.standings?.find((s) => s.type === 'TOTAL') ?? data.standings?.[0];
  // 순위표만 비어서 올 때가 있다 → 받아 둔 경기 결과로 만든다
  if (!total?.table?.length) return standingsFromMatches(await seasonMatches(league));
  return total.table.map((row) => ({
    position: row.position,
    team: toTeam(row.team),
    playedGames: row.playedGames,
    won: row.won,
    draw: row.draw,
    lost: row.lost,
    points: row.points,
    goalsFor: row.goalsFor,
    goalsAgainst: row.goalsAgainst,
    goalDifference: row.goalDifference,
  }));
}

export async function getMatches(league, { from, to }) {
  // 기간마다 부르면 분당 10회를 금방 넘어서, 시즌 전체를 한 번에 받아 두고 기간으로 자른다
  const season = await seasonMatches(league);
  return season.filter((m) => {
    const day = m.utcDate.slice(0, 10);
    return (!from || day >= from) && (!to || day <= to);
  });
}

// 서버를 켠 직후에는 리그마다 새로 받느라 호출 한도가 모자라서, 전에 받아 둔 것을 먼저 보여주고 뒤에서 새로 받는다
const seasonDisk = createDiskCache('season');
const SEASON_TTL = 24 * 3600 * 1000;
const refreshed = new Set();
async function seasonMatches(league) {
  const old = refreshed.has(league) ? undefined : seasonDisk.get(league, SEASON_TTL);
  const load = loadSeason(league);
  if (!old) return load;
  load.catch((e) => console.warn('[football-data]', e.message));
  return old;
}
/** 경기 중이거나 곧 시작할 때만 45초마다 새로 받고, 아니면 10분 (분당 10회 한도를 아낀다) */
function seasonTtl(matches) {
  const now = Date.now();
  const live = matches.some((m) => {
    const start = Date.parse(m.utcDate);
    return m.status !== 'FINISHED' && start - now < 10 * 60_000 && now - start < 4 * 3600_000;
  });
  return live ? 45 : 600;
}
const loadSeason = (league) => cached(`fd:season:${league}`, seasonTtl, async () => {
  const data = await request(`/competitions/${league}/matches`);
  // 토너먼트 대진이 아직 안 정해진 경기는 팀 정보가 비어 있어서 뺀다
  const matches = data.matches.filter((m) => m.homeTeam?.id && m.awayTeam?.id).map(toMatch);
  seasonDisk.set(league, matches);
  refreshed.add(league);
  return matches;
}, { staleSeconds: 1800 });

const toPlayer = (p) => ({
  id: p.id,
  name: p.name,
  position: p.position ?? p.section ?? positionOf(p.name, p.dateOfBirth),
  nationality: p.nationality ?? null,
  dateOfBirth: p.dateOfBirth ?? null,
});

// 선수 → 기본 정보 + 소속 구단. /persons 는 국가대표 선수의 소속을 대표팀으로 주기도 해서 구단 명단을 기준으로 한다
// (잘 안 바뀌므로 디스크에 저장해서, 서버를 다시 켤 때 호출 한도를 쓰지 않는다)
const squadDisk = createDiskCache('rosters');
const DAY = 24 * 3600;
// 온라인 서버는 쉬었다 켜질 때마다 디스크가 비워진다. 명단을 다 받는 데 1분 넘게 걸리므로(분당 10회 한도),
// 저장소에 넣어 둔 명단(data/rosters.json, npm run rosters:save)을 먼저 쓰고 5분 뒤부터 새로 받는다
const savedRows = (() => {
  try { return JSON.parse(fs.readFileSync(new URL('../../data/rosters.json', import.meta.url), 'utf8')); } catch { return {}; }
})();
const usedSaved = new Set();
const teamRows = (league) => cached(`fd:teams:${league}`, (rows) => (rows === savedRows[league] ? 300 : DAY / 2), async () => {
  const old = squadDisk.get(`v2:${league}`, DAY * 1000);
  if (old) return old;
  if (savedRows[league] && !usedSaved.has(league) && !squadDisk.get(`v2:${league}`, Infinity)) {
    usedSaved.add(league);
    return savedRows[league];
  }
  const { teams } = await request(`/competitions/${league}/teams`);
  const rows = teams.map((t) => ({
    team: toTeam(t),
    venue: t.venue ?? null,
    founded: t.founded ?? null,
    coach: t.coach?.name ?? null,
    players: (t.squad ?? []).map(toPlayer),
  }));
  squadDisk.set(`v2:${league}`, rows);
  return rows;
}, { staleSeconds: 7 * DAY, persist: true });
const squads = async (league) => new Map((await teamRows(league))
  .flatMap((r) => r.players.map((p) => [p.id, { ...p, team: r.team }])));

/** 검색용: 모든 구단의 선수 명단 [{ team, players }]. 여러 대회에 나오는 구단은 한 번만 */
export async function getRosters() {
  const teams = new Map();
  for (const l of LEAGUES) for (const r of await teamRows(l.code).catch(() => [])) if (!teams.has(r.team.id)) teams.set(r.team.id, r);
  return [...teams.values()].map(({ team, players }) => ({ team, players }));
}

async function rosterPlayer(playerId) {
  for (const l of LEAGUES) {
    const player = (await squads(l.code).catch(() => null))?.get(playerId);
    if (player) return player;
  }
  return null;
}

/** 구단의 최근 경기(끝난 것)와 다음 경기. 지원하는 모든 리그에서 찾고, 이미 받아 둔 일정을 쓴다 */
export async function getTeamSchedule(teamId) {
  const all = (await Promise.all(LEAGUES.map((l) => seasonMatches(l.code).catch(() => []))))
    .flat().filter((m) => m.homeTeam.id === teamId || m.awayTeam.id === teamId)
    .sort((a, b) => a.utcDate.localeCompare(b.utcDate));
  const now = new Date().toISOString();
  return {
    recent: all.filter((m) => m.status === 'FINISHED').slice(-5).reverse(),
    upcoming: all.filter((m) => m.utcDate > now).slice(0, 3),
  };
}

/** 라인업을 만들 때 쓰는 구단별 명단과 라리가 경기 */
export async function lineupSources() {
  const rosters = new Map();
  for (const l of LEAGUES) {
    for (const p of (await squads(l.code)).values()) {
      const list = rosters.get(p.team.id) ?? rosters.set(p.team.id, []).get(p.team.id);
      if (!list.some((x) => x.id === p.id)) list.push(p);
    }
  }
  const lastWeek = async (league) => Math.max(0, ...(await seasonMatches(league)).filter((m) => m.status === 'FINISHED').map((m) => m.matchday));
  return {
    rosters,
    laligaMatches: await seasonMatches('PD'),
    premierWeek: await lastWeek('PL'),
    bundesligaWeek: await lastWeek('BL1'),
  };
}

/** 서버를 켤 때 리그별 경기와 명단을 미리 받아 둔다. 전에 받아 둔 경기가 있으면 화면이 쓸 호출 횟수를 남기도록 천천히 */
export async function warmUp() {
  for (const load of [loadSeason, squads]) {
    for (const l of LEAGUES) {
      if (load === loadSeason && seasonDisk.get(l.code, SEASON_TTL)) await new Promise((r) => setTimeout(r, 12_000));
      await load(l.code).catch((e) => console.warn('[football-data]', e.message));
    }
  }
}

export async function getScorers(league, { limit }) {
  const data = await request(`/competitions/${league}/scorers?limit=${limit}`);
  return data.scorers.map((s) => ({
    player: {
      id: s.player.id,
      name: s.player.name,
      nationality: s.player.nationality ?? null,
      position: s.player.section ?? s.player.position ?? null,
      dateOfBirth: s.player.dateOfBirth ?? null,
    },
    team: toTeam(s.team),
    goals: s.goals ?? 0,
    assists: s.assists ?? 0,
    playedMatches: s.playedMatches ?? 0,
  }));
}

export async function getTeam(teamId) {
  // 리그별 명단에 구단 정보가 다 들어 있어서, 구단마다 따로 부르지 않는다
  for (const l of LEAGUES) {
    const row = (await teamRows(l.code).catch(() => null))?.find((r) => r.team.id === Number(teamId));
    if (row?.players.length) return { ...row.team, venue: row.venue, founded: row.founded, coach: row.coach, squad: row.players };
  }
  const t = await request(`/teams/${teamId}`);
  return {
    ...toTeam(t),
    venue: t.venue ?? null,
    founded: t.founded ?? null,
    coach: t.coach?.name ?? null,
    squad: (t.squad ?? []).map(toPlayer),
  };
}

export async function getTeamMatches(teamId, { limit }) {
  // 우리 리그의 구단은 받아 둔 시즌 일정에서 찾는다
  const id = Number(teamId);
  const mine = (await Promise.all(LEAGUES.map(async (l) => (await seasonMatches(l.code).catch(() => []))
    .filter((m) => m.homeTeam.id === id || m.awayTeam.id === id).map((m) => ({ m, league: l.code }))))).flat();
  const known = mine.map((x) => x.m).filter((m) => m.status === 'FINISHED').sort((a, b) => b.utcDate.localeCompare(a.utcDate)).slice(0, limit);
  if (mine.some((x) => x.league !== 'CL')) return known;
  // 챔스에만 나오는 구단은 자국 리그 경기까지 물어보고, 한도 때문에 늦으면 챔스 경기만
  const load = request(`/teams/${teamId}/matches?status=FINISHED&limit=${limit}`);
  const data = known.length ? await within(load, 3000) : await load;
  if (!data) return known;
  // 최신 경기가 위로 오도록
  return data.matches.map(toMatch).sort((a, b) => b.utcDate.localeCompare(a.utcDate));
}

export async function getPlayer(playerId, { wait = 1200 } = {}) {
  const known = await rosterPlayer(Number(playerId));
  // 등번호, 계약 기간은 여기에만 있다. 호출 한도(분당 10회) 때문에 늦으면 명단 정보로 먼저 보여준다
  const load = cached(`fd:person:${playerId}`, DAY, () => request(`/persons/${playerId}`), { staleSeconds: 30 * DAY, persist: true });
  const tracker = lateTracker();
  const p = known ? await tracker.within(load, wait) : await load;
  const team = known?.team ?? (p.currentTeam ? toTeam(p.currentTeam) : null);
  return {
    ...toPlayer(p ?? known),
    position: p?.position ?? known?.position ?? p?.section ?? positionOf(p?.name ?? known.name, p?.dateOfBirth),
    shirtNumber: p?.currentTeam?.id === team?.id ? p?.shirtNumber ?? null : null,
    team,
    contractUntil: p?.currentTeam?.id === team?.id ? p?.currentTeam?.contract?.until ?? null : null,
    stats: null, // 무료 플랜은 선수별 기록이 없어서 득점 랭킹에서 찾는다 (routes/football.js)
    recentMatches: [],
    partial: tracker.late,
  };
}
