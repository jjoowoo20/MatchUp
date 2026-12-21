// API 키 없이 개발하기 위한 샘플 데이터. 숫자/선수는 전부 가짜.
const TEAMS = [
  { id: 1, name: 'Arsenal FC', shortName: 'Arsenal', tla: 'ARS', fd: 57 },
  { id: 2, name: 'Liverpool FC', shortName: 'Liverpool', tla: 'LIV', fd: 64 },
  { id: 3, name: 'Manchester City FC', shortName: 'Man City', tla: 'MCI', fd: 65 },
  { id: 4, name: 'Chelsea FC', shortName: 'Chelsea', tla: 'CHE', fd: 61 },
  { id: 5, name: 'Tottenham Hotspur FC', shortName: 'Tottenham', tla: 'TOT', fd: 73 },
  { id: 6, name: 'Manchester United FC', shortName: 'Man United', tla: 'MUN', fd: 66 },
  // 엠블럼은 football-data.org 공개 이미지 (fd = 그쪽 구단 id)
].map(({ fd, ...t }) => ({ ...t, crest: `https://crests.football-data.org/${fd}.png` }));

const POSITIONS = ['Goalkeeper', 'Defence', 'Defence', 'Midfield', 'Midfield', 'Offence', 'Offence'];

const SQUADS = Object.fromEntries(
  TEAMS.map((t) => [
    t.id,
    POSITIONS.map((position, i) => ({
      id: t.id * 100 + i,
      name: `${t.tla} Player ${i + 1}`,
      position,
      nationality: 'England',
      dateOfBirth: `199${i}-0${(i % 9) + 1}-15`,
    })),
  ]),
);

function dayOffset(days, hour) {
  const d = new Date();
  d.setUTCDate(d.getUTCDate() + days);
  d.setUTCHours(hour, 0, 0, 0);
  return d.toISOString();
}

// 지난 경기 / 진행 중 / 예정 경기를 오늘 기준으로 생성
const MATCHES = [
  [-7, 15, 0, 1, 2, 1], [-7, 17, 2, 3, 1, 1], [-7, 19, 4, 5, 0, 2],
  [-3, 15, 1, 2, 3, 0], [-3, 17, 3, 4, 1, 2], [-3, 19, 5, 0, 1, 1],
  [0, 15, 0, 2, 1, 0, 'IN_PLAY'], [0, 17, 1, 3, null, null, 'TIMED'],
  [4, 15, 2, 4], [4, 17, 3, 5], [4, 19, 0, 1],
].map(([days, hour, h, a, hs = null, as = null, status], i) => ({
  id: 1000 + i,
  utcDate: dayOffset(days, hour),
  status: status ?? (days < 0 ? 'FINISHED' : 'TIMED'),
  matchday: 17 + Math.floor((days + 7) / 4),
  homeTeam: TEAMS[h],
  awayTeam: TEAMS[a],
  score: { home: hs, away: as },
}));

export async function getStandings() {
  const rows = TEAMS.map((team) => ({
    team, playedGames: 0, won: 0, draw: 0, lost: 0, points: 0, goalsFor: 0, goalsAgainst: 0,
  }));
  const byId = Object.fromEntries(rows.map((r) => [r.team.id, r]));
  for (const m of MATCHES.filter((m) => m.status === 'FINISHED')) {
    const h = byId[m.homeTeam.id];
    const a = byId[m.awayTeam.id];
    h.playedGames++; a.playedGames++;
    h.goalsFor += m.score.home; h.goalsAgainst += m.score.away;
    a.goalsFor += m.score.away; a.goalsAgainst += m.score.home;
    if (m.score.home > m.score.away) { h.won++; a.lost++; }
    else if (m.score.home < m.score.away) { a.won++; h.lost++; }
    else { h.draw++; a.draw++; }
  }
  return rows
    .map((r) => ({ ...r, points: r.won * 3 + r.draw, goalDifference: r.goalsFor - r.goalsAgainst }))
    .sort((x, y) => y.points - x.points || y.goalDifference - x.goalDifference || y.goalsFor - x.goalsFor)
    .map((r, i) => ({ position: i + 1, ...r }));
}

export async function getMatches(_league, { from, to }) {
  return MATCHES.filter((m) => {
    const day = m.utcDate.slice(0, 10);
    return (!from || day >= from) && (!to || day <= to);
  });
}

export async function getScorers(_league, { limit }) {
  return TEAMS.flatMap((team, ti) =>
    SQUADS[team.id].slice(5).map((p, pi) => ({
      player: { id: p.id, name: p.name, nationality: p.nationality, position: p.position, dateOfBirth: p.dateOfBirth },
      team,
      goals: 12 - ti - pi * 3,
      assists: (ti * 3 + pi * 5) % 8,
      playedMatches: 17,
    })),
  )
    .sort((a, b) => b.goals - a.goals)
    .slice(0, limit);
}

export async function getTeam(teamId) {
  const team = TEAMS.find((t) => t.id === Number(teamId));
  if (!team) {
    const err = new Error('팀을 찾을 수 없습니다.');
    err.status = 404;
    throw err;
  }
  return { ...team, venue: `${team.shortName} Stadium`, founded: 1880 + team.id, coach: 'Sample Coach', squad: SQUADS[team.id] };
}

export async function getTeamMatches(teamId, { limit }) {
  const id = Number(teamId);
  return MATCHES.filter((m) => m.status === 'FINISHED' && (m.homeTeam.id === id || m.awayTeam.id === id))
    .sort((a, b) => b.utcDate.localeCompare(a.utcDate))
    .slice(0, limit);
}

export async function getPlayer(playerId) {
  const id = Number(playerId);
  const team = TEAMS.find((t) => SQUADS[t.id].some((p) => p.id === id));
  if (!team) {
    const err = new Error('선수를 찾을 수 없습니다.');
    err.status = 404;
    throw err;
  }
  const p = SQUADS[team.id].find((x) => x.id === id);
  const scorer = (await getScorers('PL', { limit: 100 })).find((s) => s.player.id === id);
  return {
    ...p,
    shirtNumber: (id % 100) + 1,
    team,
    stats: {
      appearances: 17,
      goals: scorer?.goals ?? 0,
      assists: scorer?.assists ?? 0,
      minutesPlayed: 1350,
      yellowCards: 2,
      redCards: 0,
    },
    recentMatches: await getTeamMatches(team.id, { limit: 5 }),
  };
}
