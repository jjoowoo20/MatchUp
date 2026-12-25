// 공식 사진 대신 보여주는 그림: 팀 색 유니폼을 입은 사람 모양 (온라인 서버용, config.freePhotosOnly)
import fs from 'node:fs';
import sharp from 'sharp';
import { cached } from './cache.js';
import { photoKey } from './playerIndex.js';
import { provider } from './providers/index.js';

/** { 구단 번호: [유니폼 색, 줄 색] } - scripts/build-kit-colors.js 가 엠블럼에서 뽑는다 */
const colors = JSON.parse(fs.readFileSync(new URL('../data/kit-colors.json', import.meta.url), 'utf8'));

const svg = ([main, trim]) => `<svg xmlns="http://www.w3.org/2000/svg" width="512" height="556" viewBox="0 0 512 556">
<defs><linearGradient id="s" x1="0" x2="1"><stop offset="0" stop-color="#000" stop-opacity=".28"/><stop offset=".3" stop-color="#fff" stop-opacity=".1"/><stop offset=".62" stop-color="#fff" stop-opacity=".04"/><stop offset="1" stop-color="#000" stop-opacity=".32"/></linearGradient>
<linearGradient id="f" x1="0" x2="1"><stop offset="0" stop-color="#7d8894"/><stop offset=".5" stop-color="#a3adb8"/><stop offset="1" stop-color="#717b87"/></linearGradient></defs>
<path d="M212 208h88v62q-44 44-88 0z" fill="#75808c"/>
<path d="M256 62c50 0 74 36 72 84-2 54-34 96-72 96s-70-42-72-96c-2-48 22-84 72-84z" fill="url(#f)"/>
<path id="b" d="M198 246q58 62 116 0l74 28q44 18 56 66l34 216H34l34-216q12-48 56-66z" fill="${main}"/>
<path d="M198 246q58 62 116 0l74 28q44 18 56 66l34 216H34l34-216q12-48 56-66z" fill="url(#s)"/>
<path d="M193 248q63 74 126 0" fill="none" stroke="${trim}" stroke-width="13"/>
<path d="M132 556V414M380 556V414" stroke="#000" stroke-opacity=".28" stroke-width="5"/>
<path d="M150 266Q96 290 78 350M362 266q54 24 72 84" fill="none" stroke="${trim}" stroke-width="8" stroke-opacity=".9"/>
</svg>`;

const images = new Map(); // 구단마다 한 장이면 된다
async function draw(teamId) {
  if (!images.has(teamId)) {
    const body = sharp(Buffer.from(svg(colors[teamId] ?? ['#3b6f8f', '#e8eef2']))).webp({ quality: 88 }).toBuffer();
    images.set(teamId, body);
    body.catch(() => images.delete(teamId));
  }
  return { type: 'image/webp', body: await images.get(teamId) };
}

const teamsByPlayer = () => cached('playerTeams', 3600, async () => {
  const map = new Map();
  for (const { team, players } of await provider.getRosters()) {
    for (const p of players) {
      map.set(photoKey(p.name, p.dateOfBirth?.slice(0, 10)), team.id);
      map.set(photoKey(p.name), team.id);
    }
  }
  return map;
}, { staleSeconds: 86_400 });

/** 선수의 팀 색 유니폼 그림. 명단에 없는 선수는 기본 색 */
export async function teamKitImage(name, dateOfBirth) {
  const teams = await teamsByPlayer().catch(() => new Map());
  return draw(teams.get(photoKey(name, dateOfBirth)) ?? teams.get(photoKey(name)));
}
