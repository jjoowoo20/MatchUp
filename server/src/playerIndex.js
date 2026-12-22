// 미리 모아 둔 선수 정보 (server/data/players.json, scripts/build-players.js 가 만든다)
// { "이름|생년월일": { q: 위키데이터 번호, photo: 배경 없는 사진, img: 위키미디어 사진 } }
import fs from 'node:fs';

const FILE = new URL('../data/players.json', import.meta.url);

// 아직 안 만들었으면 없는 채로 (한 명씩 찾는다)
const read = (file) => { try { return JSON.parse(fs.readFileSync(file, 'utf8')); } catch { return {}; } };

export const players = read(FILE);
/** { clubs: 위키데이터 구단 → 우리 구단 번호, labels: 번호 → [영어, 한국어], pages: 위키백과 구단 문서 → [번호, 한국어], stories: 선수별 경력 } */
const CAREERS = new URL('../data/careers.json', import.meta.url);
export const careers = { clubs: {}, labels: {}, pages: {}, stories: {}, ...read(CAREERS) };

export const photoKey = (name, dateOfBirth) => `${name.toLowerCase()}|${dateOfBirth ?? ''}`;
export const knownPlayer = (name, dateOfBirth) => players[photoKey(name, dateOfBirth)] ?? null;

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
