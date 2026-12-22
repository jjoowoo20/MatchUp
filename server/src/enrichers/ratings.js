// 구단의 가장 최근 경기에서 선수들이 받은 평점.
//   K리그: 공식 사이트의 평점 그대로
//   프리미어리그: 공식 평점이 없어서, 판타지 리그가 공개하는 경기 기록 점수(BPS)를 10점 만점으로 바꾼다 (computed)
//   다른 리그: 무료로 쓸 수 있는 평점이 없다 → null
import { cached } from '../cache.js';
import { createDiskCache } from '../diskCache.js';
import { codeOf, isKLeagueTeam } from '../kleagueClubs.js';
import { photoKey, players } from '../playerIndex.js';

const HEADERS = { 'User-Agent': 'FootballInfoApp/1.0 (student project)', 'Accept-Language': 'ko-KR,ko' };
const FPL = 'https://fantasy.premierleague.com/api';
const disk = createDiskCache('ratings');
const YEAR = 365 * 24 * 3600 * 1000;

async function json(url, options = {}) {
  const res = await fetch(url, { headers: HEADERS, signal: AbortSignal.timeout(20_000), ...options });
  if (!res.ok) throw new Error(`평점 HTTP ${res.status}`);
  return res.json();
}

/** match: 이 구단의 가장 최근에 끝난 경기 (kLeague 어댑터가 준 것) */
async function kLeague(match) {
  if (!match) return null;
  const key = `kl:${match.id}`;
  const old = disk.get(key, YEAR);
  if (old) return old;
  const [year, gameId] = [Math.floor(match.id / 1000), match.id % 1000];
  const { data } = await json('https://www.kleague.com/api/ddf/match/getMatchRecordAllDetail.do', {
    method: 'POST',
    body: new URLSearchParams({
      year, yearTst: year, meetSeq: 1, gameId, gameIdTst: gameId, roundId: match.matchday,
      homeTeam: codeOf(match.homeTeam.id), awayTeam: codeOf(match.awayTeam.id),
    }),
  });
  const rows = [...data?.listH ?? [], ...data?.listA ?? []].filter((p) => p.playerPoint > 0);
  if (!rows.length) return null;
  const result = { date: match.utcDate, official: true, players: Object.fromEntries(rows.map((p) => [Number(p.playerId), p.playerPoint])) };
  disk.set(key, result);
  return result;
}

const fplPlayers = () => cached('fpl:players', 6 * 3600, async () => (await json(`${FPL}/bootstrap-static/`)).elements, { staleSeconds: 86_400 });
const fplFixtures = () => cached('fpl:fixtures', 600, () => json(`${FPL}/fixtures/`), { staleSeconds: 86_400 });
const fplWeek = (week) => cached(`fpl:week:${week}`, 600, async () => (await json(`${FPL}/event/${week}/live/`)).elements, { staleSeconds: 86_400 });

/** BPS 14(선발 선수의 중간값) → 6.6, 30 → 7.6, 60 → 9.4 */
const fromBps = (bps) => Math.round(Math.min(10, Math.max(3, 5.8 + bps * 0.06)) * 10) / 10;

async function premier(squad) {
  const elements = await fplPlayers();
  const byCode = new Map(elements.map((e) => [String(e.code), e]));
  // 유니폼 사진 주소에 들어 있는 번호가 판타지 리그의 선수 번호와 같다
  const mine = squad.map((p) => {
    const code = players[photoKey(p.name, p.dateOfBirth?.slice(0, 10))]?.kit?.match(/premierleague\.com\/.*\/(\d+)\.png$/)?.[1];
    return [p.id, byCode.get(code)];
  }).filter(([, e]) => e);
  if (mine.length < 8) return null; // 프리미어리그 구단이 아니다
  const teams = Object.entries(Object.groupBy(mine, ([, e]) => e.team)).sort((a, b) => b[1].length - a[1].length);
  const team = Number(teams[0][0]);
  const last = (await fplFixtures()).filter((f) => f.finished_provisional && f.event && (f.team_h === team || f.team_a === team))
    .sort((a, b) => b.kickoff_time.localeCompare(a.kickoff_time))[0];
  if (!last) return null;
  const stats = new Map((await fplWeek(last.event)).map((x) => [x.id, x.stats]));
  const rated = mine.filter(([, e]) => stats.get(e.id)?.minutes > 0).map(([id, e]) => [id, fromBps(stats.get(e.id).bps)]);
  return { date: last.kickoff_time, official: false, players: Object.fromEntries(rated) };
}

export const latestRatings = (team, lastMatch) => cached(`ratings:${team.id}`, 600, () =>
  (isKLeagueTeam(team.id) ? kLeague(lastMatch) : premier(team.squad)), { staleSeconds: 86_400 });
