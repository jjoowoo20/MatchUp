// 구단 엠블럼에서 대표 색 두 개를 뽑아 data/kit-colors.json 에 저장한다 (서버가 켜져 있어야 한다)
// 실행: npm run kits:build
import fs from 'node:fs';
import sharp from 'sharp';

const API = 'http://localhost:3000/api';
const hex = (c) => `#${c.map((v) => Math.round(v).toString(16).padStart(2, '0')).join('')}`;
const distance = (a, b) => Math.hypot(...a.map((v, i) => v - b[i]));
const strength = ([r, g, b]) => (Math.max(r, g, b) - Math.min(r, g, b)) / 255; // 회색일수록 0

async function colorsOf(crest) {
  const res = await fetch(`${API}/img?url=${encodeURIComponent(crest)}`);
  if (!res.ok) throw new Error(`${res.status}`);
  const { data } = await sharp(Buffer.from(await res.arrayBuffer())).resize(80, 80, { fit: 'inside' }).ensureAlpha().raw().toBuffer({ resolveWithObject: true });
  const groups = new Map();
  for (let i = 0; i < data.length; i += 4) {
    if (data[i + 3] < 200) continue;
    const c = [data[i], data[i + 1], data[i + 2]];
    const key = c.map((v) => v >> 5).join();
    const g = groups.get(key) ?? { n: 0, sum: [0, 0, 0] };
    g.n++;
    c.forEach((v, k) => { g.sum[k] += v; });
    groups.set(key, g);
  }
  const list = [...groups.values()].map((g) => ({ n: g.n, c: g.sum.map((v) => v / g.n) }))
    .sort((a, b) => b.n * (0.25 + strength(b.c)) - a.n * (0.25 + strength(a.c)));
  const main = list[0].c;
  const trim = list.filter((x) => distance(x.c, main) > 110).sort((a, b) => b.n - a.n)[0]?.c ?? (main[0] + main[1] + main[2] > 380 ? [20, 24, 32] : [240, 243, 246]);
  return [hex(main), hex(trim)];
}

// 엠블럼 색과 실제 홈 유니폼 색이 다른 구단
const HOME = {
  'Real Madrid': ['#ffffff', '#c9a227'], Barça: ['#0b4a9c', '#a50044'], Atleti: ['#d2122e', '#ffffff'], 'Man City': ['#6cabdd', '#ffffff'],
  Tottenham: ['#ffffff', '#132257'], 'Leeds United': ['#ffffff', '#1d428a'], Newcastle: ['#1b1b1b', '#ffffff'], 'Aston Villa': ['#7a0f3b', '#95bfe5'],
  'Coventry City': ['#7cc4ec', '#ffffff'], Everton: ['#1c4fa0', '#ffffff'], Arsenal: ['#e0101f', '#ffffff'], Roma: ['#8e1f2f', '#f0bc42'], Lecce: ['#f6d21f', '#d0142c'],
  Fiorentina: ['#51308d', '#ffffff'], Udinese: ['#ffffff', '#111111'], Parma: ['#ffffff', '#1b1b1b'], Villarreal: ['#fbe122', '#0b5a9c'], Valencia: ['#ffffff', '#111111'],
  'Málaga': ['#6fb7e6', '#ffffff'], 'Real Sociedad': ['#1457a8', '#ffffff'], 'Rayo Vallecano': ['#ffffff', '#e2131f'], Celta: ['#8ac3ee', '#ffffff'],
  Elche: ['#ffffff', '#0a7a45'], Deportivo: ['#1f66b5', '#ffffff'], Athletic: ['#e2141f', '#ffffff'], Osasuna: ['#c8102e', '#0a2342'], Espanyol: ['#1a75c8', '#ffffff'],
  Santander: ['#ffffff', '#0d7a45'], 'Sevilla FC': ['#ffffff', '#d4121e'], Levante: ['#14387f', '#b1063a'], Stuttgart: ['#ffffff', '#e2141f'], '1. FC Köln': ['#ffffff', '#e2141f'], Augsburg: ['#ffffff', '#ba3733'],
  "M'gladbach": ['#ffffff', '#111111'], HSV: ['#ffffff', '#d4121e'], Galatasaray: ['#a90432', '#fdb912'], 'Fenerbahçe': ['#fdec1c', '#0c2a5b'], 'Club Brugge': ['#0f6fbe', '#111111'],
  'Fulham': ['#ffffff', '#111111'], 'Incheon United': ['#1457a8', '#111111'], 'Daejeon Hana Citizen': ['#7a1735', '#ffffff'], 'Jeju SK': ['#f26a1b', '#ffffff'], 'Gwangju FC': ['#ffd21f', '#c8102e'],
  'Pohang Steelers': ['#d4121e', '#111111'], 'Jeonbuk Hyundai Motors': ['#1c9a4b', '#ffffff'], 'Gangwon FC': ['#f36a21', '#ffffff'], LASK: ['#1b1b1b', '#ffffff'],
};

const out = {};
const unused = new Set(Object.keys(HOME));
for (const { team } of await (await fetch(`${API}/players`)).json()) {
  unused.delete(team.shortName);
  try { out[team.id] = HOME[team.shortName] ?? await colorsOf(team.crest); } catch (e) { console.warn(team.name, e.message); }
}
const lines = Object.entries(out).map(([k, v]) => `${JSON.stringify(k)}:${JSON.stringify(v)}`);
fs.writeFileSync(new URL('../data/kit-colors.json', import.meta.url), `{\n${lines.join(',\n')}\n}\n`);
console.log(`${lines.length}개 구단`, unused.size ? `이름이 안 맞는 구단: ${[...unused].join(', ')}` : '');
