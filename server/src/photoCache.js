// 선수 사진 URL 디스크 캐시 (server/.cache/photos.json). 서버를 재시작해도 TheSportsDB 를 다시 부르지 않는다.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const DIR = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', '.cache');
const FILE = path.join(DIR, 'photos.json');
const FOUND_TTL = 30 * 24 * 60 * 60 * 1000; // 찾은 사진: 30일
// 사진 찾는 방법을 바꾸면 올린다 → 예전에 못 찾은 선수를 바로 다시 찾음
const LOOKUP_VERSION = 3;
const MISS_TTL = 3 * 24 * 60 * 60 * 1000; // 못 찾은 선수: 3일 뒤 다시 시도

let entries = {};
try {
  entries = JSON.parse(fs.readFileSync(FILE, 'utf8'));
} catch {
  entries = {};
}

let saveTimer = null;
function saveSoon() {
  if (saveTimer) return;
  saveTimer = setTimeout(() => {
    saveTimer = null;
    fs.mkdirSync(DIR, { recursive: true });
    fs.writeFile(FILE, JSON.stringify(entries), (e) => e && console.warn('[photoCache]', e.message));
  }, 2000);
}

/** undefined = 캐시에 없음, null = 사진 없음으로 확인됨, string = 사진 URL */
export function getCachedPhoto(key) {
  const e = entries[key];
  if (!e) return undefined;
  if (e.url && !e.url.includes('/cutout/') && !e.url.includes('/render/')) return undefined; // 예전에 저장한 일반 사진
  if (!e.url && e.v !== LOOKUP_VERSION) return undefined;
  const ttl = e.url ? FOUND_TTL : MISS_TTL;
  if (Date.now() - e.at > ttl) return undefined;
  return e.url;
}

export function setCachedPhoto(key, url) {
  entries[key] = { url: url ?? null, at: Date.now(), v: LOOKUP_VERSION };
  saveSoon();
}
