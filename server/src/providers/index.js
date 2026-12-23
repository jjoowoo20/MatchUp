import { config } from '../config.js';
import { isKLeaguePlayer, isKLeagueTeam } from '../kleagueClubs.js';
import * as footballData from './footballData.js';
import * as kLeague from './kLeague.js';
import * as mock from './mock.js';
import * as theSportsDb from './theSportsDb.js';

/*
 * 모든 provider는 같은 함수를 export 하고, 같은 형태(공통 모델)로 데이터를 돌려준다.
 *   getStandings(league)                -> Standing[]
 *   getMatches(league, { from, to })    -> Match[]
 *   getScorers(league, { limit })       -> Scorer[]
 *   getTeam(teamId)                     -> TeamDetail
 *   getTeamMatches(teamId, { limit })   -> Match[]
 *   getPlayer(playerId, { league })     -> PlayerDetail (stats 를 못 구하면 stats: null)
 *
 * 다른 축구 API로 바꾸고 싶으면 이 형태를 맞추는 파일 하나만 새로 만들면 됨.
 */
const providers = {
  mock,
  'football-data': footballData,
  thesportsdb: theSportsDb,
};

if (!providers[config.provider]) {
  throw new Error(`알 수 없는 FOOTBALL_PROVIDER: ${config.provider}`);
}
if (config.provider === 'football-data' && !config.apiKey) {
  throw new Error('FOOTBALL_API_KEY 가 비어 있습니다. .env 를 확인하세요.');
}

const base = providers[config.provider];
const forLeague = (league) => (league === 'KL1' ? kLeague : base);
const forTeam = (id) => (isKLeagueTeam(id) ? kLeague : base);

/** K리그는 공식 사이트, 나머지 리그는 위에서 고른 축구 API */
export const provider = {
  ...base,
  getStandings: (league) => forLeague(league).getStandings(league),
  getMatches: (league, range) => forLeague(league).getMatches(league, range),
  getScorers: (league, options) => forLeague(league).getScorers(league, options),
  getTeam: (id) => forTeam(id).getTeam(id),
  getTeamMatches: (id, options) => forTeam(id).getTeamMatches(id, options),
  getPlayer: (id, options) => (isKLeaguePlayer(id) ? kLeague : base).getPlayer(id, options),
  getRosters: async () => [...await base.getRosters?.() ?? [], ...kLeague.getRosters()],
  getTeamSchedule: async (id) => forTeam(id).getTeamSchedule?.(id) ?? null,
  lineupSources: base.lineupSources && (async () => ({ ...await base.lineupSources(), kLeague: await kLeague.lineupSource() })),
};
