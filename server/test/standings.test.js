// 실행: npm test
import assert from 'node:assert/strict';
import test from 'node:test';
import { K_LEAGUE, standingsFromMatches } from '../src/standings.js';

const team = (id) => ({ id, name: `팀${id}` });
const match = (home, away, h, a, status = 'FINISHED') => ({ status, homeTeam: team(home), awayTeam: team(away), score: { home: h, away: a } });

test('승점, 골득실 순으로 순위를 매긴다', () => {
  const table = standingsFromMatches([match(1, 2, 2, 0), match(2, 3, 1, 1), match(3, 1, 0, 3), match(4, 2, null, null, 'TIMED')]);
  assert.deepEqual(table.map((r) => [r.position, r.team.id, r.playedGames, r.points, r.goalDifference]), [
    [1, 1, 2, 6, 5],
    [2, 2, 2, 1, -2],
    [3, 3, 2, 1, -3],
    [4, 4, 0, 0, 0], // 아직 안 뛴 팀
  ]);
  assert.ok(!('awayGoals' in table[0]));
});

test('승점과 골득실, 다득점이 같으면 원정 골이 많은 팀이 위', () => {
  const table = standingsFromMatches([match(1, 3, 2, 1), match(4, 2, 1, 2)]);
  assert.deepEqual(table.map((r) => r.team.id).slice(0, 2), [2, 1]);
});

test('K리그: 33라운드 뒤에는 하위 팀이 승점이 더 많아도 상위 팀 위로 못 간다', () => {
  const round = (m, matchday) => ({ ...m, matchday });
  const first = [round(match(1, 2, 1, 0), 33), round(match(3, 4, 0, 0), 33)];
  const later = round(match(4, 3, 5, 0), 34);
  const rule = { ...K_LEAGUE, splitSize: 1 };
  assert.deepEqual(standingsFromMatches([...first, later], rule).map((r) => r.team.id)[0], 1); // 4번 팀은 승점 4
  assert.deepEqual(standingsFromMatches([...first, later], { order: K_LEAGUE.order }).map((r) => r.team.id)[0], 4);
});

test('경기가 없으면 빈 표', () => assert.deepEqual(standingsFromMatches([]), []));
