// football-data.org v4 어댑터 (무료 티어에 프리미어리그, 챔피언스리그, 라리가 포함)
// 문서: https://www.football-data.org/documentation/api
import { cached } from '../cache.js';
import { BASE_LEAGUES as LEAGUES, config } from '../config.js';
import { createDiskCache } from '../diskCache.js';
import { positionOf } from '../playerIndex.js';
import { createWindowLimiter, within } from '../rateLimit.js';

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
  const total = data.standings.find((s) => s.type === 'TOTAL') ?? data.standings[0];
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
const loadSeason = (league) => cached(`fd:season:${league}`, 45, async () => {
  const data = await request(`/competitions/${league}/matches`);
  // 토너먼트 대진이 아직 안 정해진 경기는 팀 정보가 비어 있어서 뺀다
  const matches = data.matches.filter((m) => m.homeTeam?.id && m.awayTeam?.id).map(toMatch);
  seasonDisk.set(league, matches);
  refreshed.add(league);
  return matches;
}, { staleSeconds: 600 });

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
const squads = (league) => cached(`fd:squads:${league}`, DAY / 2, async () => {
  let rows = squadDisk.get(league, DAY * 1000);
  if (!rows) {
    const { teams } = await request(`/competitions/${league}/teams`);
    rows = teams.map((t) => ({ team: toTeam(t), players: (t.squad ?? []).map(toPlayer) }));
    squadDisk.set(league, rows);
  }
  return new Map(rows.flatMap((r) => r.players.map((p) => [p.id, { ...p, team: r.team }])));
}, { staleSeconds: DAY });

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
  const data = await request(`/teams/${teamId}/matches?status=FINISHED&limit=${limit}`);
  // 최신 경기가 위로 오도록
  return data.matches.map(toMatch).sort((a, b) => b.utcDate.localeCompare(a.utcDate));
}

export async function getPlayer(playerId) {
  const known = await rosterPlayer(Number(playerId));
  // 등번호, 계약 기간은 여기에만 있다. 호출 한도(분당 10회) 때문에 늦으면 명단 정보로 먼저 보여준다
  const load = cached(`fd:person:${playerId}`, DAY, () => request(`/persons/${playerId}`));
  const p = known ? await within(load, 2500) : await load;
  const team = known?.team ?? (p.currentTeam ? toTeam(p.currentTeam) : null);
  return {
    ...toPlayer(p ?? known),
    position: p?.position ?? known?.position ?? p?.section ?? positionOf(p?.name ?? known.name, p?.dateOfBirth),
    shirtNumber: p?.currentTeam?.id === team?.id ? p?.shirtNumber ?? null : null,
    team,
    contractUntil: p?.currentTeam?.id === team?.id ? p?.currentTeam?.contract?.until ?? null : null,
    stats: null, // 무료 플랜은 선수별 기록이 없어서 득점 랭킹에서 찾는다 (routes/football.js)
    recentMatches: [],
  };
}
