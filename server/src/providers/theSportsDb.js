// TheSportsDB 어댑터 - API 키 없이(공개 무료 키 123) 실제 프리미어리그 데이터를 쓴다.
// 무료 키 제한 때문에 이렇게 만든다:
//   - 경기: 라운드별 조회(eventsround)는 한 라운드 10경기를 전부 줌 → 시즌 라운드를 차례로 모음
//   - 순위: 공식 순위표는 5위까지만 줌 → 끝난 경기 결과로 직접 계산 (승점 감점 등은 반영 안 됨)
//   - 선수 명단: 구단당 일부 선수만 줌 (사진 포함)
//   - 득점 랭킹: 무료로 제공하지 않음 → 빈 목록
// 끝난 라운드는 바뀌지 않으므로 디스크에 저장해서 서버를 다시 켜도 다시 부르지 않는다.
import { request } from '../enrichers/theSportsDb.js';
import { createDiskCache } from '../diskCache.js';

const LEAGUE_IDS = { PL: 4328 };
const MAX_ROUNDS = 38;

const disk = createDiskCache('thesportsdb');
const DAY = 24 * 60 * 60 * 1000;
const inflight = new Map();

/** 같은 키는 한 번만 부르고, 디스크 캐시에 저장 */
async function load(key, ttlMs, loader) {
  const hit = disk.get(key, ttlMs);
  if (hit !== undefined) return hit;
  if (!inflight.has(key)) {
    inflight.set(key, loader()
      .then((v) => { disk.set(key, v); return v; })
      .finally(() => inflight.delete(key)));
  }
  return inflight.get(key);
}

const leagueId = (league) => {
  const id = LEAGUE_IDS[league];
  if (!id) {
    const err = new Error(`TheSportsDB 에서 지원하지 않는 리그: ${league}`);
    err.status = 404;
    throw err;
  }
  return id;
};

/** 8월~ 은 새 시즌 (예: 2026-12 → "2026-2027") */
export function currentSeason(now = new Date()) {
  const y = now.getUTCFullYear();
  return now.getUTCMonth() >= 6 ? `${y}-${y + 1}` : `${y - 1}-${y}`;
}

// ---- 이름 정리 (앱 화면에 맞는 짧은 이름 / 약칭) ----
const SHORT = {
  'Manchester City': ['Man City', 'MCI'],
  'Manchester United': ['Man United', 'MUN'],
  'Tottenham Hotspur': ['Tottenham', 'TOT'],
  'Brighton and Hove Albion': ['Brighton', 'BHA'],
  'Wolverhampton Wanderers': ['Wolves', 'WOL'],
  'Nottingham Forest': ["Nott'm Forest", 'NFO'],
  'Newcastle United': ['Newcastle', 'NEW'],
  'West Ham United': ['West Ham', 'WHU'],
  'Leeds United': ['Leeds', 'LEE'],
  'Coventry City': ['Coventry', 'COV'],
  'Hull City': ['Hull', 'HUL'],
  'Leicester City': ['Leicester', 'LEI'],
  'Ipswich Town': ['Ipswich', 'IPS'],
  'Sheffield United': ['Sheffield Utd', 'SHU'],
  'Aston Villa': ['Aston Villa', 'AVL'],
  'Crystal Palace': ['Crystal Palace', 'CRY'],
  Arsenal: ['Arsenal', 'ARS'],
  Liverpool: ['Liverpool', 'LIV'],
  Chelsea: ['Chelsea', 'CHE'],
  Everton: ['Everton', 'EVE'],
  Fulham: ['Fulham', 'FUL'],
  Brentford: ['Brentford', 'BRE'],
  Bournemouth: ['Bournemouth', 'BOU'],
  Sunderland: ['Sunderland', 'SUN'],
  Burnley: ['Burnley', 'BUR'],
  Southampton: ['Southampton', 'SOU'],
};

const toTeam = (id, name, badge) => ({
  id: Number(id),
  name,
  shortName: SHORT[name]?.[0] ?? name,
  tla: SHORT[name]?.[1] ?? null,
  crest: badge || null,
});

const num = (v) => (v === null || v === undefined || v === '' ? null : Number(v));

function toStatus(e) {
  const s = (e.strStatus ?? '').toUpperCase();
  if (['FT', 'AET', 'PEN', 'MATCH FINISHED', 'AWARDED'].includes(s)) return 'FINISHED';
  if (['1H', '2H', 'HT', 'ET', 'BT', 'P', 'LIVE', 'IN PROGRESS'].includes(s)) return 'IN_PLAY';
  if (s.includes('POSTPONED') || e.strPostponed === 'yes') return 'POSTPONED';
  if (s.includes('CANCEL')) return 'CANCELLED';
  // 상태가 비어 있어도 점수가 있고 날짜가 지났으면 끝난 경기로 본다
  if (num(e.intHomeScore) !== null && new Date(`${e.strTimestamp}Z`) < new Date(Date.now() - 3 * 60 * 60 * 1000)) {
    return 'FINISHED';
  }
  return 'TIMED';
}

const toMatch = (e) => {
  const status = toStatus(e);
  const hasScore = status === 'FINISHED' || status === 'IN_PLAY';
  return {
    id: Number(e.idEvent),
    utcDate: e.strTimestamp
      ? new Date(`${e.strTimestamp}Z`).toISOString()
      : new Date(`${e.dateEvent}T${e.strTime ?? '00:00:00'}Z`).toISOString(),
    status,
    matchday: num(e.intRound),
    homeTeam: toTeam(e.idHomeTeam, e.strHomeTeam, e.strHomeTeamBadge),
    awayTeam: toTeam(e.idAwayTeam, e.strAwayTeam, e.strAwayTeamBadge),
    score: {
      home: hasScore ? num(e.intHomeScore) : null,
      away: hasScore ? num(e.intAwayScore) : null,
    },
  };
};

// ---- 라운드 / 시즌 경기 ----
async function getRound(league, round, season = currentSeason()) {
  const key = `round:${league}:${season}:${round}`;
  // 모든 경기가 끝난 라운드는 30일, 아니면 2분 캐시
  const old = disk.get(key, 30 * DAY);
  if (old?.complete) return old.matches;
  const fresh = disk.get(key, 2 * 60 * 1000);
  if (fresh) return fresh.matches;
  const refresh = () => refreshRound(key, league, round, season, old);
  // 예전에 받은 게 있으면 바로 돌려주고 새로 받기는 뒤에서 (호출 제한 대기 때문에 앱이 기다리지 않도록)
  if (old) {
    refresh().catch((e) => console.warn(`[TheSportsDB] round ${round} 갱신 실패:`, e.message));
    return old.matches;
  }
  return refresh();
}

function refreshRound(key, league, round, season, old) {
  if (!inflight.has(key)) {
    inflight.set(key, (async () => {
      const data = await request(`/eventsround.php?id=${leagueId(league)}&r=${round}&s=${season}`);
      const matches = (data.events ?? []).map(toMatch);
      const complete = matches.length > 0 && matches.every((m) =>
        ['FINISHED', 'CANCELLED'].includes(m.status) && new Date(m.utcDate) < new Date(Date.now() - 2 * DAY));
      disk.set(key, { matches, complete });
      return matches;
    })().catch((e) => {
      // 실패하면 예전에 받아 둔 데이터라도 보여준다
      if (old) return old.matches;
      throw e;
    }).finally(() => inflight.delete(key)));
  }
  return inflight.get(key);
}

/** 1라운드부터 차례로 모아서, untilDate 이후에 시작하는 라운드가 나오면 멈춘다 */
async function seasonMatches(league, untilDate) {
  const until = new Date(untilDate);
  const all = [];
  for (let r = 1; r <= MAX_ROUNDS; r++) {
    const matches = await getRound(league, r);
    if (matches.length === 0) break;
    all.push(...matches);
    const first = Math.min(...matches.map((m) => new Date(m.utcDate).getTime()));
    if (first > until.getTime()) break;
  }
  return all;
}

const endOfDay = (d) => new Date(`${d}T23:59:59Z`);

// ---- provider 함수 ----
export async function getStandings(league) {
  const matches = await seasonMatches(league, new Date());
  const rows = new Map();
  const row = (team) => {
    if (!rows.has(team.id)) {
      rows.set(team.id, { team, playedGames: 0, won: 0, draw: 0, lost: 0, points: 0, goalsFor: 0, goalsAgainst: 0 });
    }
    return rows.get(team.id);
  };
  for (const m of matches) {
    const h = row(m.homeTeam);
    const a = row(m.awayTeam);
    if (m.status !== 'FINISHED' || m.score.home === null || m.score.away === null) continue;
    h.playedGames++; a.playedGames++;
    h.goalsFor += m.score.home; h.goalsAgainst += m.score.away;
    a.goalsFor += m.score.away; a.goalsAgainst += m.score.home;
    if (m.score.home > m.score.away) { h.won++; a.lost++; }
    else if (m.score.home < m.score.away) { a.won++; h.lost++; }
    else { h.draw++; a.draw++; }
  }
  return [...rows.values()]
    .map((r) => ({ ...r, points: r.won * 3 + r.draw, goalDifference: r.goalsFor - r.goalsAgainst }))
    .sort((x, y) => y.points - x.points || y.goalDifference - x.goalDifference
      || y.goalsFor - x.goalsFor || x.team.name.localeCompare(y.team.name))
    .map((r, i) => ({ position: i + 1, ...r }));
}

export async function getMatches(league, { from, to }) {
  const until = to ? endOfDay(to) : new Date(Date.now() + 7 * DAY);
  const matches = await seasonMatches(league, until);
  return matches
    .filter((m) => {
      const day = m.utcDate.slice(0, 10);
      return (!from || day >= from) && (!to || day <= to);
    })
    .sort((a, b) => a.utcDate.localeCompare(b.utcDate));
}

// 무료 키로는 득점 랭킹을 구할 수 없음
export async function getScorers() {
  return [];
}

const PLAYER_ROLES = /goalkeeper|back|defen|midfield|wing|forward|striker|attack/i;

const toPlayer = (p) => ({
  id: Number(p.idPlayer),
  name: p.strPlayer,
  position: p.strPosition || null,
  nationality: p.strNationality || null,
  dateOfBirth: p.dateBorn || null,
  shirtNumber: num(p.strNumber),
  photo: p.strCutout || p.strThumb || p.strRender || null,
});

export async function getTeam(teamId) {
  const [teamData, playerData] = await Promise.all([
    load(`team:${teamId}`, 12 * 60 * 60 * 1000, () => request(`/lookupteam.php?id=${Number(teamId)}`)),
    load(`players:${teamId}`, 12 * 60 * 60 * 1000, () => request(`/lookup_all_players.php?id=${Number(teamId)}`)),
  ]);
  const t = teamData.teams?.[0];
  if (!t) {
    const err = new Error('팀을 찾을 수 없습니다.');
    err.status = 404;
    throw err;
  }
  const squad = (playerData.player ?? [])
    .filter((p) => p.strStatus !== 'Coaching' && PLAYER_ROLES.test(p.strPosition ?? ''))
    .map(toPlayer);
  const coach = (playerData.player ?? []).find((p) => /^manager$|head coach/i.test(p.strPosition ?? ''));
  return {
    ...toTeam(t.idTeam, t.strTeam, t.strBadge),
    venue: t.strStadium || null,
    founded: num(t.intFormedYear),
    coach: coach?.strPlayer ?? null,
    squad,
  };
}

export async function getTeamMatches(teamId, { limit }) {
  const id = Number(teamId);
  const matches = await seasonMatches('PL', new Date());
  return matches
    .filter((m) => m.status === 'FINISHED' && (m.homeTeam.id === id || m.awayTeam.id === id))
    .sort((a, b) => b.utcDate.localeCompare(a.utcDate))
    .slice(0, limit);
}

export async function getPlayer(playerId) {
  const data = await load(`player:${playerId}`, 12 * 60 * 60 * 1000,
    () => request(`/lookupplayer.php?id=${Number(playerId)}`));
  const p = data.players?.[0];
  if (!p) {
    const err = new Error('선수를 찾을 수 없습니다.');
    err.status = 404;
    throw err;
  }
  // 리그 경기에서 구단 엠블럼을 찾아서 붙인다
  const recent = p.idTeam ? await getTeamMatches(p.idTeam, { limit: 5 }) : [];
  const fromMatch = recent.map((m) => (m.homeTeam.id === Number(p.idTeam) ? m.homeTeam : m.awayTeam))[0];
  const player = toPlayer(p);
  return {
    id: player.id,
    name: player.name,
    position: player.position,
    nationality: player.nationality,
    dateOfBirth: player.dateOfBirth,
    shirtNumber: player.shirtNumber,
    team: fromMatch ?? (p.idTeam ? toTeam(p.idTeam, p.strTeam, null) : null),
    stats: null, // 무료 키로는 시즌 기록 없음
    recentMatches: recent,
    profile: {
      photo: player.photo,
      height: p.strHeight || null,
      weight: p.strWeight || null,
      birthPlace: p.strBirthLocation || null,
      description: p.strDescriptionEN || null,
      source: 'TheSportsDB',
    },
  };
}

/** 서버 시작 시 이번 시즌 경기를 미리 받아 둔다 (처음 화면이 빨리 뜨도록) */
export async function warmUp() {
  const n = (await seasonMatches('PL', new Date(Date.now() + 14 * DAY))).length;
  console.log(`- TheSportsDB: ${currentSeason()} 시즌 경기 ${n}개 준비 완료`);
}
