// 미리 모아 둔 선수 정보 (server/data/players.json, scripts/build-players.js 가 만든다)
// { "이름|생년월일": { q: 위키데이터 번호, kit: 현 소속팀 유니폼을 입은 공식 사진(주소 또는 "uefa:번호"), photo: 배경 없는 사진, img: 위키미디어 사진 } }
import fs from 'node:fs';
import { config } from './config.js';

const FILE = new URL('../data/players.json', import.meta.url);

// 아직 안 만들었으면 없는 채로 (한 명씩 찾는다)
const read = (file) => { try { return JSON.parse(fs.readFileSync(file, 'utf8')); } catch { return {}; } };

export const players = read(FILE);
/** { clubs: 위키데이터 구단 → 우리 구단 번호, labels: 번호 → [영어, 한국어], pages: 위키백과 구단 문서 → [번호, 한국어], stories: 선수별 경력 } */
const CAREERS = new URL('../data/careers.json', import.meta.url);
export const careers = { clubs: {}, labels: {}, pages: {}, stories: {}, ...read(CAREERS) };

const positions = read(new URL('../data/positions.json', import.meta.url));
/** football-data 에 포지션이 비어 있는 선수(주로 유스)의 포지션 */
export const positionOf = (name, dateOfBirth) => positions[photoKey(name, dateOfBirth?.slice(0, 10))] ?? null;

/** 지금 경기장과 감독 { 구단 번호: { venue: [영어, 한국어], coach: { name: [영어, 한국어], photo } | null } }
 *  football-data 자료가 오래돼서 이쪽을 먼저 쓴다. 감독이 바뀌면 이 파일을 고친다 */
export const clubInfo = read(new URL('../data/clubs.json', import.meta.url));

/** 구단 화면 뒷배경: 역사적인 순간 사진 { 구단 번호: { file: 위키미디어 파일 이름, title: [영어, 한국어], by: 작가, license, focus: 세로 중심(0 위 ~ 1 아래), width: 원본이 작을 때 받을 축소본 크기 } } */
const history = read(new URL('../data/club-history.json', import.meta.url));
/** 선수 화면 뒷배경: 세리머니 장면 { 위키데이터 번호: 위와 같은 모양 } */
const moments = read(new URL('../data/player-moments.json', import.meta.url));
export const clubHistory = (teamId) => heroPhoto(history[teamId]);
export function playerMoment(known) {
  // 세리에 A 는 공식 사이트에 선수마다 배경 없는 세리머니 사진이 있다 (주소는 유니폼 사진과 끝만 다르다)
  if (!config.freePhotosOnly && known?.kit?.includes('media-sdp.legaseriea.it') && known.kit.endsWith('_left.webp')) {
    return { photo: known.kit.replace('_left.webp', '_celeb.webp'), title: 'Goal celebration', titleKo: '세리머니', credit: 'Lega Serie A', focus: 0.5, cutout: true };
  }
  return heroPhoto(moments[known?.q]);
}
function heroPhoto(h) {
  return h ? {
    photo: `https://commons.wikimedia.org/wiki/Special:FilePath/${encodeURIComponent(h.file.replaceAll(' ', '_'))}${h.width === 0 ? '' : `?width=${h.width ?? 1600}`}`, // 0 = 작은 사진이라 원본 그대로
    title: h.title[0],
    titleKo: h.title[1],
    credit: [h.by, h.license].filter(Boolean).join(' · '),
    focus: h.focus ?? 0.4,
  } : null;
}

/** 경력에 나오는 다른 구단 로고 { "위키데이터 번호" 또는 "~이름": 주소 }. 빠진 구단은 이 파일에 직접 추가하면 된다 */
export const clubCrests = read(new URL('../data/club-crests.json', import.meta.url));

export const photoKey = (name, dateOfBirth) => `${name.toLowerCase()}|${dateOfBirth ?? ''}`;
// 즐겨찾기처럼 생년월일을 모르면, 이름이 같은 선수가 한 명일 때만
const byName = Map.groupBy(Object.keys(players), (key) => key.slice(0, key.indexOf('|')));
export function knownPlayer(name, dateOfBirth) {
  if (dateOfBirth) return players[photoKey(name, dateOfBirth)] ?? null;
  const keys = byName.get(name.toLowerCase()) ?? [];
  return keys.length === 1 ? players[keys[0]] : null;
}

// 공식 프로필 사진이 없는 선수: 위키미디어 사진에서 배경을 지운 것 (scripts/cut-photos.py 가 만든다)
const CUTOUTS = new URL('../data/cutouts/', import.meta.url);
const cutouts = new Set((() => { try { return fs.readdirSync(CUTOUTS); } catch { return []; } })());
// UEFA 공식 사진은 흰 배경을 지워서 쓴다. 저작권이 있어 커밋하지 않고 .cache 에만 둔다 (scripts/official-photos.js)
const OFFICIAL = new URL('../.cache/official/', import.meta.url);
/** 현 소속팀 유니폼 사진: { url } 또는 { file }, 없으면 null */
export function kitPhoto(known) {
  if (config.freePhotosOnly && !known?.kit?.startsWith('cutout:')) return null;
  if (known?.kit?.startsWith('https:')) return { url: known.kit };
  const [kind, id] = known?.kit?.split(':') ?? [];
  if (kind === 'cutout') return { file: new URL(`${id}.webp`, CUTOUTS) };
  const file = id && new URL(`${id}.webp`, OFFICIAL);
  return file && fs.existsSync(file) ? { file } : null;
}
export const cutoutFile = (q) => (q && cutouts.has(`${q}.webp`) ? new URL(`${q}.webp`, CUTOUTS) : null);

export function savePlayers(data) {
  fs.mkdirSync(new URL('../data/', import.meta.url), { recursive: true });
  const lines = Object.entries(data).map(([k, v]) => `${JSON.stringify(k)}:${JSON.stringify(v)}`);
  fs.writeFileSync(FILE, `{\n${lines.join(',\n')}\n}\n`);
}

export function saveCareers({ clubs, labels, pages, stories }) {
  const rows = (o) => Object.entries(o).map(([k, v]) => `${JSON.stringify(k)}:${JSON.stringify(v)}`).join(',\n');
  fs.mkdirSync(new URL('../data/', import.meta.url), { recursive: true });
  fs.writeFileSync(CAREERS, `{"clubs":${JSON.stringify(clubs)},\n"labels":{\n${rows(labels)}\n},\n"pages":{\n${rows(pages)}\n},\n"stories":{\n${rows(stories)}\n}}\n`);
}
