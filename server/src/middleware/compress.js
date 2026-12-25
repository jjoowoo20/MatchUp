// 보내는 양 줄이기: JSON 응답과 웹 앱 파일을 압축해서 보낸다 (main.dart.js 3.4MB → 약 1MB)
import fs from 'node:fs/promises';
import path from 'node:path';
import { promisify } from 'node:util';
import zlib from 'node:zlib';

const gzip = promisify(zlib.gzip);
const brotli = promisify(zlib.brotliCompress);
const MIN = 1400; // 이보다 작으면 압축해도 이득이 없다

/** JSON 응답 압축 */
export function compressJson(req, res, next) {
  const send = res.json.bind(res);
  res.json = (data) => {
    const text = JSON.stringify(data);
    res.vary('Accept-Encoding');
    if (text === undefined || text.length < MIN || req.method === 'HEAD' || !req.acceptsEncodings('gzip')) return send(data);
    gzip(text, { level: 5 }).then((body) => {
      res.set({ 'Content-Type': 'application/json; charset=utf-8', 'Content-Encoding': 'gzip' });
      res.send(body);
    }).catch(next);
    return res;
  };
  next();
}

const TYPES = { '.js': 'text/javascript', '.json': 'application/json', '.html': 'text/html', '.wasm': 'application/wasm', '.otf': 'font/otf', '.ttf': 'font/ttf' };
const files = new Map(); // 압축한 웹 앱 파일. 파일이 바뀌면(다시 빌드) 새로 압축한다

/** 웹 앱 파일 압축. 압축할 것이 아니면 다음(express.static)으로 넘긴다 */
export function compressStatic(dir) {
  return async (req, res, next) => {
    const type = TYPES[path.extname(req.path)];
    // 브라우저는 gzip 을 앞에 적지만 br 이 더 작으므로, 되면 br 을 먼저 쓴다
    const encoding = type && req.method === 'GET' && !req.headers.range && (req.acceptsEncodings('br') || req.acceptsEncodings('gzip'));
    if (!encoding) return next();
    try {
      const file = path.resolve(dir, `.${decodeURIComponent(req.path)}`);
      if (!file.startsWith(path.resolve(dir) + path.sep)) return next();
      const { mtimeMs, size } = await fs.stat(file);
      if (size < MIN) return next();
      const key = `${encoding}:${file}`;
      let hit = files.get(key);
      if (hit?.mtimeMs !== mtimeMs) {
        // 미리 압축해 둔 파일이 있으면(scripts/copy-web.js) 그대로 쓴다. 온라인 서버는 느려서 직접 압축하면 오래 걸린다
        const ready = encoding === 'br' ? fs.readFile(`${file}.br`) : Promise.reject(new Error());
        const body = ready.catch(() => fs.readFile(file).then((b) => (encoding === 'br'
          ? brotli(b, { params: { [zlib.constants.BROTLI_PARAM_QUALITY]: 9 } }) : gzip(b))));
        hit = { mtimeMs, body };
        files.set(key, hit);
        body.catch(() => files.delete(key));
      }
      const body = await hit.body;
      res.set({ 'Content-Type': `${type}; charset=utf-8`, 'Content-Encoding': encoding, 'Cache-Control': 'public, max-age=0', Vary: 'Accept-Encoding' });
      res.send(body);
    } catch { next(); }
  };
}
