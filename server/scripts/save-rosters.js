// 받아 둔 구단 명단을 data/rosters.json 에 저장한다 (온라인 서버가 켜지자마자 쓰는 자료). 이적 시장이 끝나면 다시 실행
// 실행: npm run rosters:save
import fs from 'node:fs';

const cache = JSON.parse(fs.readFileSync(new URL('../.cache/rosters.json', import.meta.url), 'utf8'));
const rows = Object.entries(cache).filter(([k]) => k.startsWith('v2:')).map(([k, e]) => [k.slice(3), e.value]);
fs.writeFileSync(new URL('../data/rosters.json', import.meta.url), `{\n${rows.map(([k, v]) => `${JSON.stringify(k)}:${JSON.stringify(v)}`).join(',\n')}\n}\n`);
console.log(rows.map(([k, v]) => `${k} ${v.length}팀`).join(', '));
