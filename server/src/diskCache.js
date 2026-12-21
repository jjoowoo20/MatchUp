// 아주 단순한 JSON 디스크 캐시 (server/.cache/<name>.json). 재시작해도 남아서 외부 API 호출을 줄인다.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const DIR = path.join(path.dirname(fileURLToPath(import.meta.url)), '..', '.cache');

export function createDiskCache(name) {
  const file = path.join(DIR, `${name}.json`);
  let entries = {};
  try {
    entries = JSON.parse(fs.readFileSync(file, 'utf8'));
  } catch {
    entries = {};
  }
  let timer = null;
  const save = () => {
    if (timer) return;
    timer = setTimeout(() => {
      timer = null;
      fs.mkdirSync(DIR, { recursive: true });
      fs.writeFile(file, JSON.stringify(entries), (e) => e && console.warn(`[diskCache:${name}]`, e.message));
    }, 1000);
  };
  return {
    /** ttlMs 안에 저장된 값이면 돌려주고, 아니면 undefined */
    get(key, ttlMs) {
      const e = entries[key];
      if (!e || Date.now() - e.at > ttlMs) return undefined;
      return e.value;
    },
    set(key, value) {
      entries[key] = { value, at: Date.now() };
      save();
    },
  };
}
