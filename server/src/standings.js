/**
 * 경기 결과로 순위표를 만든다. 자료를 주는 곳이 순위표만 비워서 보낼 때가 있어서 쓴다 (2026년 12월 챔피언스리그)
 * 순서: 승점 → 골득실 → 다득점 → 원정 골 → 승리 수 → 원정 승리 수 (챔피언스리그 리그 단계 기준)
 */
export function standingsFromMatches(matches) {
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
  const order = ['points', 'goalDifference', 'goalsFor', 'awayGoals', 'won', 'awayWins'];
  return [...rows.values()]
    .sort((a, b) => order.reduce((r, k) => r || b[k] - a[k], 0) || a.team.name.localeCompare(b.team.name))
    .map(({ awayGoals, awayWins, ...row }, i) => ({ position: i + 1, ...row }));
}
