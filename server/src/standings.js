/** 승점이 같을 때 차례로 비교하는 것 */
const UEFA_ORDER = ['points', 'goalDifference', 'goalsFor', 'awayGoals', 'won', 'awayWins'];
/** K리그1: 골득실보다 다득점이 먼저이고, 33라운드 뒤에는 상위 6팀과 하위 6팀으로 나뉘어 서로 순위가 안 바뀐다 */
export const K_LEAGUE = { order: ['points', 'goalsFor', 'goalDifference', 'won'], splitAfter: 33, splitSize: 6 };

/**
 * 경기 결과로 순위표를 만든다. 자료를 주는 곳이 순위표만 비워서 보낼 때가 있어서 쓴다
 * (2026년 12월 챔피언스리그, 해가 바뀐 뒤의 K리그)
 */
export function standingsFromMatches(matches, { order = UEFA_ORDER, splitAfter, splitSize } = {}) {
  let rows = table(matches, order);
  if (splitAfter && matches.some((m) => m.status === 'FINISHED' && m.matchday > splitAfter)) {
    const before = table(matches.filter((m) => m.matchday <= splitAfter), order);
    const top = new Set(before.slice(0, splitSize).map((r) => r.team.id));
    rows = [...rows.filter((r) => top.has(r.team.id)), ...rows.filter((r) => !top.has(r.team.id))];
  }
  return rows.map(({ awayGoals, awayWins, ...row }, i) => ({ position: i + 1, ...row }));
}

function table(matches, order) {
  const rows = new Map();
  const rowOf = (team) => {
    if (!rows.has(team.id)) {
      rows.set(team.id, { team, playedGames: 0, won: 0, draw: 0, lost: 0, points: 0, goalsFor: 0, goalsAgainst: 0, goalDifference: 0, awayGoals: 0, awayWins: 0 });
    }
    return rows.get(team.id);
  };
  const add = (row, scored, conceded, away) => {
    row.playedGames++;
    row.goalsFor += scored;
    row.goalsAgainst += conceded;
    row.goalDifference += scored - conceded;
    if (away) row.awayGoals += scored;
    if (scored > conceded) {
      row.won++;
      row.points += 3;
      if (away) row.awayWins++;
    } else if (scored === conceded) {
      row.draw++;
      row.points++;
    } else row.lost++;
  };
  for (const m of matches) {
    const home = rowOf(m.homeTeam); // 아직 안 뛴 팀도 0경기로 나오게
    const away = rowOf(m.awayTeam);
    if (m.status !== 'FINISHED' || m.score.home == null || m.score.away == null) continue;
    add(home, m.score.home, m.score.away, false);
    add(away, m.score.away, m.score.home, true);
  }
  return [...rows.values()]
    .sort((a, b) => order.reduce((r, k) => r || b[k] - a[k], 0) || a.team.name.localeCompare(b.team.name));
}
