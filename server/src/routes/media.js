// 이미지 프록시 + 선수 사진. 앱(특히 Flutter 웹)이 외부 이미지 서버의 CORS 에 막히지 않도록 우리 서버가 대신 받아서 준다.
import { Router } from 'express';
import { findPlayerPhoto } from '../enrichers/theSportsDb.js';
import { getCachedPhoto, setCachedPhoto } from '../photoCache.js';
import { config } from '../config.js';

export const mediaRouter = Router();

// 오픈 프록시가 되지 않도록 허용한 이미지 서버만
const ALLOWED_HOSTS = [/^crests\.football-data\.org$/, /(^|\.)thesportsdb\.com$/];
const isAllowed = (u) => u.protocol === 'https:' && ALLOWED_HOSTS.some((re) => re.test(u.hostname));

// 메모리 이미지 캐시 (최근 것 위주로 최대 MAX 개)
const MAX = 400;
const images = new Map();

async function fetchImage(url) {
  const hit = images.get(url);
  if (hit) {
    images.delete(url);
    images.set(url, hit);
    return hit;
  }
  const res = await fetch(url);
  if (!res.ok || !isAllowed(new URL(res.url))) {
    const err = new Error(`이미지를 가져오지 못했습니다 (${res.status})`);
    err.status = 502;
    throw err;
  }
  const type = res.headers.get('content-type') ?? 'application/octet-stream';
  if (!type.startsWith('image/')) {
    const err = new Error('이미지가 아닙니다.');
    err.status = 502;
    throw err;
  }
  const img = { type, body: Buffer.from(await res.arrayBuffer()) };
  images.set(url, img);
  if (images.size > MAX) images.delete(images.keys().next().value);
  return img;
}

function sendImage(res, img) {
  res.set('Content-Type', img.type);
  res.set('Cache-Control', 'public, max-age=604800');
  res.send(img.body);
}

// GET /api/img?url=https://crests.football-data.org/57.png
mediaRouter.get('/img', async (req, res, next) => {
  let target;
  try {
    target = new URL(String(req.query.url ?? ''));
  } catch {
    return res.status(400).json({ error: '잘못된 url' });
  }
  if (!isAllowed(target)) return res.status(400).json({ error: '허용되지 않은 이미지 주소' });
  try {
    sendImage(res, await fetchImage(target.href));
  } catch (e) { next(e); }
});

// 같은 선수 사진을 동시에 여러 번 찾지 않도록
const pending = new Map();

async function lookupPhoto(name, dateOfBirth) {
  const key = `${name.toLowerCase()}|${dateOfBirth ?? ''}`;
  const cachedUrl = getCachedPhoto(key);
  if (cachedUrl !== undefined) return cachedUrl;
  if (!pending.has(key)) {
    pending.set(key, findPlayerPhoto({ name, dateOfBirth })
      .then((url) => {
        // 네트워크 오류(undefined)는 캐시하지 않고 다음에 다시 시도
        if (url !== undefined) setCachedPhoto(key, url);
        return url ?? null;
      })
      .finally(() => pending.delete(key)));
  }
  return pending.get(key);
}

// GET /api/photos/player?name=Bukayo%20Saka&dob=2001-09-05  → 이미지, 없으면 404
mediaRouter.get('/photos/player', async (req, res, next) => {
  const name = String(req.query.name ?? '').trim();
  const dob = /^\d{4}-\d{2}-\d{2}$/.test(String(req.query.dob ?? '')) ? String(req.query.dob) : null;
  if (!name || name.length > 80) return res.status(400).json({ error: 'name 필요' });
  if (config.playerProfileSource !== 'thesportsdb') return res.status(404).json({ error: '사진 없음' });
  try {
    const url = await lookupPhoto(name, dob);
    if (!url) {
      res.set('Cache-Control', 'public, max-age=3600');
      return res.status(404).json({ error: '사진 없음' });
    }
    sendImage(res, await fetchImage(url));
  } catch (e) { next(e); }
});
