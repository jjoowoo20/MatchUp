// 웹 앱을 온라인 서버에 같이 올리기: flutter build web 다음에 npm run web:copy → server/web 을 커밋
// (온라인 서버에는 Flutter 가 없어서, 만들어 둔 것을 저장소에 넣는다)
import fs from 'node:fs';
import { fileURLToPath } from 'node:url';
import zlib from 'node:zlib';

const from = fileURLToPath(new URL('../../build/web', import.meta.url));
const to = fileURLToPath(new URL('../web', import.meta.url));
if (!fs.existsSync(`${from}/index.html`)) throw new Error('먼저 flutter build web 을 실행하세요.');
fs.rmSync(to, { recursive: true, force: true });
// canvaskit 은 구글 서버에서 받으므로 뺀다
fs.cpSync(from, to, { recursive: true, filter: (f) => !/[\\/]canvaskit([\\/]|$)|\.map$/.test(f.slice(from.length)) });
// 큰 파일은 미리 압축해 둔다 (middleware/compress.js 가 쓴다)
for (const f of fs.readdirSync(to, { recursive: true })) {
  if (/\.(js|json|html|otf|ttf)$/.test(f) && fs.statSync(`${to}/${f}`).size > 50_000) fs.writeFileSync(`${to}/${f}.br`, zlib.brotliCompressSync(fs.readFileSync(`${to}/${f}`)));
}
console.log('server/web 에 복사했습니다.');
