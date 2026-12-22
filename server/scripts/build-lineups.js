// 포메이션·주전 라인업을 새로 받아 server/data/lineups.json 에 저장 (npm run lineups:build, 2~3분)
// 서버도 자료가 3일 이상 지나면 켤 때 알아서 새로 받는다.
import { refreshLineups } from '../src/enrichers/lineups.js';
import { lineupSources } from '../src/providers/footballData.js';

const { teams } = await refreshLineups({ ...await lineupSources(), file: new URL('../data/lineups.json', import.meta.url) });
const lost = Object.values(teams).flatMap((t) => t.rows.flat()).filter((p) => !p.id).map((p) => p.name);
console.log('구단', Object.keys(teams).length, '명단에서 못 찾은 선수', lost.length, lost.join(', '));
process.exit(0);
