// 받은 이미지를 server/.cache/images 에 저장 → 서버를 다시 켜도 사진이 바로 뜬다.
import crypto from 'node:crypto';
import fs from 'node:fs/promises';

const DIR = new URL('../.cache/images/', import.meta.url);
const TTL = 30 * 24 * 60 * 60 * 1000;
const fileOf = (url) => new URL(crypto.createHash('sha1').update(url).digest('hex'), DIR);

/** 저장 형식: 첫 줄에 content-type, 그다음 이미지 내용 */
export async function readImage(url) {
  try {
    const file = fileOf(url);
    if (Date.now() - (await fs.stat(file)).mtimeMs > TTL) return null;
    const data = await fs.readFile(file);
    const end = data.indexOf(10);
    return { type: data.toString('latin1', 0, end), body: data.subarray(end + 1) };
  } catch { return null; }
}

export async function writeImage(url, { type, body }) {
  try {
    await fs.mkdir(DIR, { recursive: true });
    await fs.writeFile(fileOf(url), Buffer.concat([Buffer.from(`${type}\n`), body]));
  } catch (e) { console.warn('[imageCache]', e.message); }
}
