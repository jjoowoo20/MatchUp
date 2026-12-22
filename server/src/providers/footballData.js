// football-data.org v4 어댑터 (무료 티어에 프리미어리그, 챔피언스리그, 라리가 포함)
// 문서: https://www.football-data.org/documentation/api
import { cached } from '../cache.js';
import { config, LEAGUES } from '../config.js';
import { createWindowLimiter } from '../rateLimit.js';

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

const seasonMatches = (league) => cached(`fd:season:${league}`, 45, async () => {
  const data = await request(`/competitions/${league}/matches`);
  // 토너먼트 대진이 아직 안 정해진 경기는 팀 정보가 비어 있어서 뺀다
  return data.matches.filter((m) => m.homeTeam?.id && m.awayTeam?.id).map(toMatch);
}, { staleSeconds: 600 });

/** 서버를 켤 때 리그별 경기를 미리 받아 둔다 */
export async function warmUp() {
  for (const l of LEAGUES) await seasonMatches(l.code).catch((e) => console.warn('[football-data]', e.message));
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
    squad: (t.squad ?? []).map((p) => ({
      id: p.id,
      name: p.name,
      position: p.position ?? null,
      nationality: p.nationality ?? null,
      dateOfBirth: p.dateOfBirth ?? null,
    })),
  };
}

export async function getTeamMatches(teamId, { limit }) {
  const data = await request(`/teams/${teamId}/matches?status=FINISHED&limit=${limit}`);
  // 최신 경기가 위로 오도록
  return data.matches.map(toMatch).sort((a, b) => b.utcDate.localeCompare(a.utcDate));
}

export async function getPlayer(playerId, { league }) {
  const p = await request(`/persons/${playerId}`);

  // 시즌 기록(aggregations) + 최근 경기. 플랜에 따라 막혀 있을 수 있어서 실패해도 기본 정보는 보여준다.
  let stats = null;
  let recentMatches = [];
  try {
    const data = await request(`/persons/${playerId}/matches?competitions=${league}&limit=5`);
    const a = data.aggregations;
    if (a) {
      stats = {
        appearances: a.matchesOnPitch ?? 0,
        goals: a.goals ?? 0,
        assists: a.assists ?? 0,
        minutesPlayed: a.minutesPlayed ?? null,
        yellowCards: a.yellowCards ?? null,
        redCards: (a.redCards ?? 0) + (a.yellowRedCards ?? 0),
      };
    }
    recentMatches = (data.matches ?? []).map(toMatch);
  } catch (e) {
    console.warn(`[football-data] persons/${playerId}/matches 실패: ${e.message}`);
  }

  return {
    id: p.id,
    name: p.name,
    position: p.position ?? p.section ?? null,
    nationality: p.nationality ?? null,
    dateOfBirth: p.dateOfBirth ?? null,
    shirtNumber: p.shirtNumber ?? null,
    team: p.currentTeam ? toTeam(p.currentTeam) : null,
    stats,
    recentMatches,
  };
}
