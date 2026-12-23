// 웹 앱을 온라인 서버에 같이 올리기: flutter build web 다음에 npm run web:copy → server/web 을 커밋
// (온라인 서버에는 Flutter 가 없어서, 만들어 둔 것을 저장소에 넣는다)
import fs from 'node:fs';
import { fileURLToPath } from 'node:url';

const from = fileURLToPath(new URL('../../build/web', import.meta.url));
const to = fileURLToPath(new URL('../web', import.meta.url));
if (!fs.existsSync(`${from}/index.html`)) throw new Error('먼저 flutter build web 을 실행하세요.');
fs.rmSync(to, { recursive: true, force: true });
// canvaskit 은 구글 서버에서 받으므로 뺀다
fs.cpSync(from, to, { recursive: true, filter: (f) => !/[\\/]canvaskit([\\/]|$)|\.map$/.test(f.slice(from.length)) });
console.log('server/web 에 복사했습니다.');
