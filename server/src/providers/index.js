import { config } from '../config.js';
import * as footballData from './footballData.js';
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

export const provider = providers[config.provider];
