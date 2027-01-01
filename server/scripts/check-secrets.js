// 커밋하려는 파일(git add 한 것)에 .env 의 비밀 값이 섞였는지 확인한다. 값은 출력하지 않는다
// 실행: npm run secrets:check  (문제가 있으면 실패로 끝난다)
import { spawnSync } from 'node:child_process';
import fs from 'node:fs';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('../..', import.meta.url));
const NAMES = ['FOOTBALL_API_KEY', 'DB_PASSWORD', 'JWT_SECRET'];
const env = Object.fromEntries(fs.readFileSync(new URL('../.env', import.meta.url), 'utf8').split(/\r?\n/)
  .map((l) => l.match(/^([A-Z_]+)=(.*)$/)).filter(Boolean)
  .map(([, k, v]) => [k, v.trim().replace(/^["']|["']$/g, '')]));

for (const name of NAMES) {
  if (!env[name]) { console.log(`${name}: .env 에 값이 없어서 확인하지 않음`); continue; }
  const r = spawnSync('git', ['grep', '--cached', '-lF', '-f', '-'], { input: env[name], cwd: root, encoding: 'utf8' });
  const clean = r.status === 1; // git grep: 1 = 못 찾음
  console.log(`${name}: ${clean ? '없음' : `확인 필요 ${r.stdout}`}`);
  if (!clean) process.exitCode = 1;
}
