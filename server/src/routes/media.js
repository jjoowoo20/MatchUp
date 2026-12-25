// 이미지 프록시 + 선수 사진. 앱(특히 Flutter 웹)이 외부 이미지 서버의 CORS 에 막히지 않도록 우리 서버가 대신 받아서 준다.
import fs from 'node:fs/promises';
import { Router } from 'express';
import sharp from 'sharp';
import { findPlayerPhoto } from '../enrichers/theSportsDb.js';
import { clubInfo, cutoutFile, kitPhoto, knownPlayer, photoKey } from '../playerIndex.js';
import { readImage, writeImage } from '../imageCache.js';
import { getCachedPhoto, setCachedPhoto } from '../photoCache.js';
import { config } from '../config.js';
import { teamKitImage } from '../kitDrawing.js';

export const mediaRouter = Router();

// 오픈 프록시가 되지 않도록 허용한 이미지 서버만
const ALLOWED_HOSTS = [/^crests\.football-data\.org$/, /(^|\.)thesportsdb\.com$/, /^resources\.premierleague\.com$/, /^assets\.laliga\.com$/, /^assets\.bundesliga\.com$/, /^media-sdp\.legaseriea\.it$/, /^(commons|upload|thumb)\.wikimedia\.org$/, /^flagcdn\.com$/, /^www\.kleague\.com$/, /^d2tfp74nsbbrkr\.cloudfront\.net$/];
// 공개 서버에서는 선수 공식 사진이 있는 곳을 뺀다 (엠블럼, 국기, 위키미디어만)
const PHOTO_HOSTS = /premierleague|laliga|bundesliga|legaseriea|cloudfront/;
const isAllowed = (u) => u.protocol === 'https:' && ALLOWED_HOSTS.some((re) => re.test(u.hostname))
  && !(config.freePhotosOnly && (PHOTO_HOSTS.test(u.hostname) || /\/player\//.test(u.pathname)));

// 메모리 이미지 캐시 (최근 것 위주로 최대 MAX 개)
const MAX = 400;
const images = new Map();

function remember(url, img) {
  images.delete(url);
  images.set(url, img);
  if (images.size > MAX) images.delete(images.keys().next().value);
  return img;
}

// 명단을 열면 사진 수십 장을 한꺼번에 받으므로, 이미지 서버에 부담을 주지 않게 동시에 4개까지만
let active = 0;
const waiting = [];
async function download(url) {
  if (active >= 4) await new Promise((r) => waiting.push(r));
  else active++;
  try {
    const options = { headers: { 'User-Agent': 'FootballInfoApp/1.0 (student project)' }, signal: AbortSignal.timeout(15_000) };
    const res = await fetch(url, options);
    if (res.status !== 429) return res;
    await new Promise((r) => setTimeout(r, 2000));
    return await fetch(url, { ...options, signal: AbortSignal.timeout(15_000) });
  } finally {
    const next = waiting.shift();
    if (next) next(); else active--;
  }
}

async function fetchImage(url) {
  const hit = images.get(url) ?? await readImage(url);
  if (hit) return remember(url, hit);
  const res = await download(url);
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
  const img = await shrink({ type, body: Buffer.from(await res.arrayBuffer()) });
  writeImage(url, img);
  return remember(url, img);
}

/** 큰 사진은 줄여서 보관한다 (K리그 공식 사진은 한 장에 최대 25MB) */
async function shrink(img) {
  if (img.body.length < 700_000 || !/png|jpe?g|webp/.test(img.type)) return img;
  try {
    return { type: 'image/webp', body: await sharp(img.body).resize({ height: 720, withoutEnlargement: true }).webp({ quality: 88 }).toBuffer() };
  } catch { return img; }
}

// 목록의 동그란 사진처럼 작게 보이는 곳에는 줄인 사진을 준다 (한 장 200KB → 약 5KB)
const WIDTHS = [160, 512];
const thumbs = new Map(); // 줄인 사진은 작아서 넉넉히 기억한다
/** key: 원본이 바뀌면 달라지는 이름, load: 원본을 읽는 함수 */
async function thumbnail(key, width, load) {
  if (!WIDTHS.includes(width)) return load();
  const id = `${key}#w${width}`;
  const hit = thumbs.get(id) ?? await readImage(id);
  if (hit) { thumbs.set(id, hit); return hit; }
  const img = await load();
  if (!/png|jpe?g|webp/.test(img.type)) return img;
  try {
    const small = { type: 'image/webp', body: await sharp(img.body).resize({ width, withoutEnlargement: true }).webp({ quality: 86 }).toBuffer() };
    if (small.body.length >= img.body.length) return img;
    if (thumbs.size > 4000) thumbs.delete(thumbs.keys().next().value);
    thumbs.set(id, small);
    writeImage(id, small);
    return small;
  } catch { return img; }
}
const fileImage = async (file) => ({ type: 'image/webp', body: await fs.readFile(file) });
const fileKey = async (file) => `${file}:${(await fs.stat(file)).mtimeMs}`;

function sendImage(res, img, maxAge = 604800) {
  res.set('Content-Type', img.type);
  res.set('Cache-Control', `public, max-age=${maxAge}`);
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
    sendImage(res, await thumbnail(target.href, Number(req.query.w), () => fetchImage(target.href)));
  } catch (e) { next(e); }
});

// 같은 선수 사진을 동시에 여러 번 찾지 않도록
const pending = new Map();

// final: false = 오류/한도 초과라 임시 결과. 저장하지 않고 다음에 다시 찾는다.
async function findPhoto(player) {
  const url = await findPlayerPhoto(player);
  return { url: url ?? null, final: url !== undefined };
}

async function lookupPhoto(name, dateOfBirth) {
  if (config.freePhotosOnly) {
    const file = kitPhoto(knownPlayer(name, dateOfBirth))?.file ?? cutoutFile(knownPlayer(name, dateOfBirth)?.q);
    return file ? { file, final: true } : { image: await teamKitImage(name, dateOfBirth), final: true };
  }
  const key = photoKey(name, dateOfBirth);
  const cachedUrl = getCachedPhoto(key);
  const known = knownPlayer(name, dateOfBirth);
  const kit = kitPhoto(known); // 이번 시즌 유니폼이 가장 먼저
  if (kit) return { ...kit, final: true };
  if (known?.photo) return { url: known.photo, final: true };
  if (cachedUrl) return { url: cachedUrl, final: true };
  // 공식 사진이 없으면 배경을 지운 사진
  const file = cutoutFile(known?.q);
  if (file) return { file, final: true };
  if (cachedUrl !== undefined) return { url: cachedUrl, final: true };
  if (!pending.has(key)) {
    pending.set(key, findPhoto({ name, dateOfBirth })
      .then((result) => {
        if (result.final) setCachedPhoto(key, result.url);
        return result;
      })
      .finally(() => pending.delete(key)));
  }
  return pending.get(key);
}

// 사진 찾기는 줄이 길면 몇 분도 걸린다. 요청을 붙잡고 있으면 브라우저 연결(서버당 6개)이 다 차서
// 경기 데이터까지 멈추므로, 이 시간 안에 못 찾으면 일단 404 를 주고 뒤에서 계속 찾는다 (앱이 다시 물어봄).
const PHOTO_WAIT_MS = 1500;
const waitAtMost = (promise, ms) => {
  let timer;
  const timeout = new Promise((r) => { timer = setTimeout(() => r({ url: null, final: false }), ms); });
  return Promise.race([promise, timeout]).finally(() => clearTimeout(timer));
};

// GET /api/photos/coach/57  (구단 번호)
mediaRouter.get('/photos/coach/:teamId', async (req, res, next) => {
  try {
    const photo = kitPhoto({ kit: clubInfo[req.params.teamId]?.coach?.photo });
    if (!photo) return res.status(404).json({ error: '사진 없음' });
    // 감독은 시즌 중에도 바뀌므로 하루만 기억하게 한다
    sendImage(res, photo.file ? { type: 'image/webp', body: await fs.readFile(photo.file) } : await fetchImage(photo.url), 86_400);
  } catch (e) { next(e); }
});

// GET /api/photos/player?name=Bukayo%20Saka&dob=2001-09-05  → 이미지, 없으면 404
mediaRouter.get('/photos/player', async (req, res, next) => {
  const name = String(req.query.name ?? '').trim();
  const dob = /^\d{4}-\d{2}-\d{2}$/.test(String(req.query.dob ?? '')) ? String(req.query.dob) : null;
  if (!name || name.length > 80) return res.status(400).json({ error: 'name 필요' });
  if (config.playerProfileSource !== 'thesportsdb') return res.status(404).json({ error: '사진 없음' });
  try {
    const { url, file, image, final } = await waitAtMost(lookupPhoto(name, dob), PHOTO_WAIT_MS);
    if (image) return sendImage(res, image, 86_400);
    const width = Number(req.query.w);
    if (file) return sendImage(res, await thumbnail(await fileKey(file), width, () => fileImage(file)));
    if (!url) {
      // 아직 찾는 중이면 기억하지 않고, 없다고 확인된 것도 나중에 생길 수 있으니 짧게
      res.set('Cache-Control', final ? 'public, max-age=300' : 'no-store');
      return res.status(404).json({ error: '사진 없음' });
    }
    sendImage(res, await thumbnail(url, width, () => fetchImage(url)), final ? undefined : 300);
  } catch (e) { next(e); }
});
