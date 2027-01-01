// K리그1 어댑터. 순위·경기·득점은 공식 사이트(kleague.com)에서 바로 받고, 선수 명단은 미리 모아 둔 data/kleague.json 을 쓴다
// (scripts/build-kleague.js). 무료 축구 API 에는 K리그가 없어서 이 리그만 따로 있다.
import fs from 'node:fs';
import { cached } from '../cache.js';
import { createDiskCache } from '../diskCache.js';
import { CLUBS, clubByShort, codeOf, crestOf, teamIdOf } from '../kleagueClubs.js';
import { K_LEAGUE, standingsFromMatches } from '../standings.js';

const SITE = 'https://www.kleague.com';
const HEADERS = { 'User-Agent': 'FootballInfoApp/1.0 (student project)', 'Accept-Language': 'ko-KR,ko', 'Content-Type': 'application/json; charset=utf-8' };
const DAY = 24 * 3600;

const roster = (() => {
  try { return JSON.parse(fs.readFileSync(new URL('../../data/kleague.json', import.meta.url), 'utf8')).players; } catch { return []; }
})();
const byId = new Map(roster.map((p) => [p.id, p]));

async function post(path, body) {
  const res = await fetch(SITE + path, { method: 'POST', headers: HEADERS, body: JSON.stringify(body), signal: AbortSignal.timeout(20_000) });
  if (!res.ok) throw Object.assign(new Error(`kleague.com ${res.status}`), { status: 502 });
  const json = await res.json();
  return json.data ?? {};
}

const toTeam = (code) => {
  const c = CLUBS[code];
  return { id: teamIdOf(code), name: c?.en ?? code, shortName: c?.en ?? code, tla: c?.tla ?? null, crest: crestOf(code) };
};
const ofTeam = (teamId) => roster.filter((p) => p.team === Number(teamId));
const toPlayer = (p) => ({ id: p.id, name: p.name, position: p.position, nationality: p.nationality, dateOfBirth: p.dateOfBirth });

/** 검색용: 모든 구단의 선수 명단 */
export const getRosters = () => [...new Set(roster.map((p) => p.team))]
  .map((id) => ({ team: toTeam(codeOf(id)), players: ofTeam(id).map(toPlayer) }));

// 3월에 시작해 12월에 끝난다. 새 시즌 일정이 나오기 전에는 지난 시즌을 보여준다
const seasonYear = () => cached('kl:year', DAY / 4, async () => {
  const now = new Date();
  const year = now.getFullYear();
  if (now.getMonth() >= 3) return year;
  for (const month of ['02', '03']) if ((await schedule(year, month)).length) return year;
  return year - 1;
}, { staleSeconds: DAY });

// meetSeq 1 = 정규 라운드 (승강 플레이오프, 슈퍼컵은 순위에 안 들어가서 뺀다)
const schedule = async (year, month) => ((await post('/getScheduleList.do', { leagueId: '1', year: String(year), month, ticketYn: '' })).scheduleList ?? []).filter((g) => g.meetSeq === 1);

const toMatch = (g) => {
  const over = g.endYn === 'Y';
  const time = /^\d\d:\d\d$/.test(g.gameTime ?? '') ? g.gameTime : '14:00';
  return {
    id: g.year * 1000 + g.gameId,
    utcDate: new Date(`${g.gameDate.replaceAll('.', '-')}T${time}:00+09:00`).toISOString().replace('.000Z', 'Z'),
    status: over ? 'FINISHED' : g.gameStatus ? 'IN_PLAY' : 'TIMED',
    matchday: g.roundId,
    homeTeam: toTeam(g.homeTeam),
    awayTeam: toTeam(g.awayTeam),
    score: { home: over || g.gameStatus ? g.homeGoal ?? null : null, away: over || g.gameStatus ? g.awayGoal ?? null : null },
  };
};

const disk = createDiskCache('kleague');
/** 시즌 전체 경기. 지난 달은 바뀌지 않으므로 하루 동안 저장해 둔 것을 쓴다 */
const season = () => cached('kl:season', 60, async () => {
  const year = await seasonYear();
  const now = new Date();
  const current = now.getFullYear() * 12 + now.getMonth();
  const months = await Promise.all(Array.from({ length: 11 }, async (_, i) => {
    const month = String(i + 2).padStart(2, '0');
    const near = Math.abs(year * 12 + i + 1 - current) <= 0;
    const old = near ? undefined : disk.get(`${year}-${month}`, DAY * 1000);
    if (old) return old;
    const list = (await schedule(year, month)).map(toMatch);
    if (!near) disk.set(`${year}-${month}`, list);
    return list;
  }));
  return months.flat().sort((a, b) => a.utcDate.localeCompare(b.utcDate));
}, { staleSeconds: 3600 });

export async function getStandings() {
  const asked = await seasonYear();
  const { teamRank = [], year } = await post('/record/teamRank.do', { leagueId: '1', year: String(asked), stadium: 'all', recordType: 'rank' });
  // 해가 바뀌면 공식 사이트가 지난 시즌을 달라고 해도 새해의 빈 순위표를 준다 → 경기 결과로 만든다
  if (!teamRank.length || (year && Number(year) !== asked)) return standingsFromMatches(await season(), K_LEAGUE);
  return teamRank.map((t) => ({
    position: t.rank,
    team: toTeam(t.teamId),
    playedGames: t.gameCount,
    won: t.winCnt,
    draw: t.tieCnt,
    lost: t.lossCnt,
    points: t.gainPoint,
    goalsFor: t.gainGoal,
    goalsAgainst: t.lossGoal,
    goalDifference: t.gapCnt,
  }));
}

export async function getMatches(league, { from, to }) {
  return (await season()).filter((m) => {
    const day = m.utcDate.slice(0, 10);
    return (!from || day >= from) && (!to || day <= to);
  });
}

/** 득점 30위와 도움 30위를 합친 목록 (앱이 골·도움 순으로 다시 정렬한다) */
export async function getScorers(league, { limit }) {
  const ranking = async (year) => (await Promise.all(['GOAL', 'ASSIST'].map((recordType) => post('/record/rankSort.do', { year: String(year), leagueId: '1', recordType })))).flatMap((l) => l.list ?? []);
  const year = await seasonYear();
  let list = await ranking(year);
  if (!list.length) list = await ranking(year - 1); // 새 시즌 첫 경기 전에는 지난 시즌
  const rows = new Map(list.map((x) => [Number(x.playerId), x]));
  return [...rows].map(([id, x]) => {
    const p = byId.get(id);
    return {
      player: { id, name: p?.name ?? x.name, nationality: p?.nationality ?? null, position: p?.position ?? null, dateOfBirth: p?.dateOfBirth ?? null },
      team: toTeam(x.teamId),
      goals: x.goalQty ?? 0,
      assists: x.assistQty ?? 0,
      playedMatches: x.gameQty ?? 0,
    };
  }).sort((a, b) => b.goals - a.goals || b.assists - a.assists || a.playedMatches - b.playedMatches).slice(0, Math.max(limit, 60));
}

export async function getTeam(teamId) {
  const code = codeOf(Number(teamId));
  if (!CLUBS[code]) throw Object.assign(new Error('없는 구단'), { status: 404 });
  return { ...toTeam(code), venue: null, founded: CLUBS[code].founded, coach: null, squad: ofTeam(teamId).map(toPlayer) };
}

const matchesOf = async (teamId) => (await season()).filter((m) => m.homeTeam.id === Number(teamId) || m.awayTeam.id === Number(teamId));

export async function getTeamMatches(teamId, { limit }) {
  return (await matchesOf(teamId)).filter((m) => m.status === 'FINISHED').slice(-limit).reverse();
}

export async function getTeamSchedule(teamId) {
  const all = await matchesOf(teamId);
  const now = new Date().toISOString();
  return { recent: all.filter((m) => m.status === 'FINISHED').slice(-5).reverse(), upcoming: all.filter((m) => m.utcDate > now).slice(0, 3) };
}

export async function getPlayer(playerId) {
  const p = byId.get(Number(playerId));
  if (!p) throw Object.assign(new Error('없는 선수'), { status: 404 });
  const year = await seasonYear();
  const now = p.seasons.filter((s) => s[0] === year && s[2] === 1);
  const sum = (i) => now.reduce((n, s) => n + s[i], 0);
  return {
    ...toPlayer(p),
    shirtNumber: p.number,
    team: toTeam(codeOf(p.team)),
    contractUntil: null,
    height: p.height,
    weight: p.weight,
    stats: { league: 'KL1', appearances: sum(3), goals: sum(4), assists: sum(5) },
    clubs: careerOf(p),
    recentMatches: [],
  };
}

/** 공식 연도별 기록 → 구단별 경력 (이어서 뛴 해는 한 줄로) */
function careerOf(p) {
  const rows = [];
  for (const [year, short, , apps, goals] of p.seasons) {
    const last = rows.at(-1);
    if (last?.short === short && year - last.to <= 1) { last.to = year; last.apps += apps; last.goals += goals; } else rows.push({ short, from: year, to: year, apps, goals });
  }
  return rows.map((r) => {
    const c = clubByShort(r.short);
    const known = c && roster.some((x) => x.team === teamIdOf(c.code)); // 앱에 구단 화면이 있는 K리그1 구단만
    return {
      name: { en: c?.en ?? r.short, ko: c?.ko ?? r.short },
      teamId: known ? teamIdOf(c.code) : null,
      crest: c ? crestOf(c.code) : null,
      from: String(r.from), to: String(r.to), ended: true, appearances: r.apps, goals: r.goals, loan: false, youth: false, national: false,
    };
  });
}

/** 라인업에 쓰는 끝난 경기와 선수 이름 */
export async function lineupSource() {
  return { matches: (await season()).filter((m) => m.status === 'FINISHED'), players: byId };
}
