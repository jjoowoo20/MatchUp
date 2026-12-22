// 위키데이터 + 위키백과 - 클럽 경력, 대표팀, 수상, 키/출생지, 소개글 (키 필요 없음)
// 경력은 scripts/build-players.js 가 미리 모아 둔 server/data/careers.json 에서 읽고, 소개글만 그때그때 받는다.
import { createDiskCache } from '../diskCache.js';
import { flagOf } from './flags.js';
import { careers, clubCrests } from '../playerIndex.js';

const UA = { 'User-Agent': 'FootballInfoApp/1.0 (student project)' };
const LOAN = 'Q2914547';

const valueOf = (snak) => snak?.datavalue?.value;
const live = (claims) => (claims ?? []).filter((c) => c.rank !== 'deprecated' && valueOf(c.mainsnak));
const best = (claims) => live(claims).find((c) => c.rank === 'preferred') ?? live(claims)[0];
const amount = (snak) => {
  const n = Number(valueOf(snak)?.amount);
  return Number.isFinite(n) ? n : undefined;
};

/** "2018" 또는 "2018-07" (위키데이터에 적힌 만큼만) */
function dateOf(snak) {
  const v = valueOf(snak);
  if (!v || v.precision < 9) return undefined;
  return v.precision >= 10 ? v.time.slice(1, 8) : v.time.slice(1, 5);
}

/** 위키데이터 원본 → 필요한 것만 (careers.json 에 저장되는 모양. 없는 값은 빠진다) */
export function readStory({ claims, sitelinks }) {
  const spells = live(claims.P54).map((c) => {
    const x = c.qualifiers ?? {};
    return {
      id: valueOf(c.mainsnak).id,
      from: dateOf(x.P580?.[0]),
      to: dateOf(x.P582?.[0]),
      ended: x.P582 ? true : undefined, // 떠난 건 알지만 날짜는 모르는 경우도 있다
      apps: amount(x.P1350?.[0]),
      goals: amount(x.P1351?.[0]),
      loan: (x.P1642 ?? []).some((s) => valueOf(s)?.id === LOAN) || undefined,
    };
  });
  const height = best(claims.P2048)?.mainsnak;
  const cm = amount(height) * (/Q11573$/.test(valueOf(height)?.unit ?? '') ? 100 : 1);
  const kg = amount(best(claims.P2067)?.mainsnak);
  return {
    spells,
    awards: live(claims.P166).map((c) => ({ id: valueOf(c.mainsnak).id, year: dateOf(c.qualifiers?.P585?.[0])?.slice(0, 4) })),
    birth: valueOf(best(claims.P19)?.mainsnak)?.id,
    height: cm > 140 && cm < 220 ? Math.round(cm) : undefined, // 단위가 잘못 적힌 값 거르기
    weight: kg > 40 && kg < 130 ? Math.round(kg) : undefined,
    ko: sitelinks?.kowiki?.title,
    en: sitelinks?.enwiki?.title,
  };
}

export const isNational = (name) => /\bnational\b.*\bteam\b|olympic/i.test(name);

const nameOf = (id) => {
  const l = careers.labels[id];
  return l ? { en: l[0], ko: l[1] ?? null } : null;
};

/** 표시 이름 → [한국어, 우리 구단 번호]. 유스팀 문서("Ajax Youth Academy")에는 한국어 이름이 없어서,
 *  같은 이름으로 적힌 본 구단 것을 쓴다. 같은 이름의 다른 구단이 섞이면(80% 미만) 쓰지 않는다 */
let byName;
function sameClub(name) {
  if (!byName) {
    const votes = new Map();
    for (const s of Object.values(careers.stories)) {
      for (const x of s.box ?? []) {
        const [id, ko] = careers.pages[x.page] ?? [];
        if (x.national || x.youth || !id || !(ko || careers.clubs[id])) continue;
        const v = votes.get(x.name) ?? votes.set(x.name, new Map()).get(x.name);
        v.set(id, { n: (v.get(id)?.n ?? 0) + 1, ko, team: careers.clubs[id] });
      }
    }
    byName = new Map();
    for (const [key, v] of votes) {
      const list = [...v.values()].sort((a, b) => b.n - a.n);
      if (list[0].n >= 0.8 * list.reduce((sum, x) => sum + x.n, 0)) byName.set(key, list[0]);
    }
  }
  return byName.get(name);
}

/** 한국어 이름: 문서 → 같은 이름의 본 구단 → "벤피카" + " B" */
function koClub(name) {
  const same = sameClub(name)?.ko;
  if (same) return same;
  const reserve = name.match(/^(.+) (B|C|II)$/);
  const parent = reserve && sameClub(reserve[1])?.ko;
  return parent ? `${parent.replace(/ (FC|CF)$/, '')} ${reserve[2]}` : null;
}

/** 2군 문서가 본 구단 문서로 넘어가는 경우가 있어서 "AS 모나코 FC" → "AS 모나코 II" */
function withReserve(name, ko) {
  const mark = name.match(/ (B|C|II|2)$/)?.[1];
  if (!mark || !ko || /(\bB|\bC|II|2|카스티야|2군|용 .*)$/.test(ko)) return ko;
  return `${ko.replace(/ (FC|CF)$/, '')} ${mark}`;
}

/** 경력·수상·신체 정보. 모아 둔 게 없으면 null */
export function playerStory(q) {
  const s = careers.stories[q];
  if (!s) return null;
  // 위키백과 정보 상자가 더 최신이라 먼저 쓰고, 없으면 위키데이터
  const fromBox = (s.box ?? []).map((x) => {
    const [id, ko] = careers.pages[x.page] ?? [];
    const label = id ? careers.labels[id] : null;
    // 대표팀은 "France U19" 같은 표시 이름보다 문서 제목이 정확하다
    return { ...x, id, name: { en: (x.national ? x.page ?? x.name : x.name).replace(/^\[+/, ''), ko: x.national ? ko : withReserve(x.name, ko ?? label?.[1] ?? koClub(x.name)) } };
  });
  const fromData = s.spells.map((x) => ({ ...x, name: nameOf(x.id) })).filter((x) => x.name)
    .map((x) => ({ ...x, national: isNational(x.name.en) }));
  const useBox = fromBox.some((x) => !x.national);
  const career = (useBox ? fromBox : fromData)
    .map((x) => ({
      name: x.name,
      teamId: x.national ? null : careers.clubs[x.id] ?? (x.youth ? sameClub(x.name)?.team : null) ?? null,
      crest: x.national ? flagOf(x.name.en) : clubCrests[x.id] ?? clubCrests[`~${x.name.en}`] ?? null,
      from: x.from ?? null,
      to: x.to ?? null,
      ended: Boolean(x.ended || (useBox && x.to)),
      appearances: x.apps ?? null,
      goals: x.goals ?? null,
      loan: x.loan ?? false,
      youth: x.youth ?? false,
      national: x.national ?? false,
    }));
  // 정보 상자는 이미 시간순으로 적혀 있다
  if (!useBox) {
    career.sort((a, b) => (a.from ?? a.to ?? '9999').localeCompare(b.from ?? b.to ?? '9999')
      || (a.to ?? '9999').localeCompare(b.to ?? '9999'));
  }
  return {
    clubs: career.filter((x) => !x.national),
    national: career.filter((x) => x.national),
    // 연도 없는 항목은 중복이거나 상이 아닌 경우가 많아서 뺀다
    awards: s.awards.filter((a) => a.year).map((a) => ({ name: nameOf(a.id), year: a.year })).filter((a) => a.name && !/^(title of honor|(gold|silver|bronze) medal|medal for .*)$/i.test(a.name.en))
      .sort((a, b) => b.year.localeCompare(a.year)),
    height: s.height ? `${s.height} cm` : null,
    weight: s.weight ? `${s.weight} kg` : null,
    birthPlace: s.birth ? nameOf(s.birth) : null,
  };
}

const bios = createDiskCache('bios');
const WEEK = 7 * 24 * 3600 * 1000;

async function bio(lang, title) {
  if (!title) return null;
  const key = `${lang}:${title}`;
  const hit = bios.get(key, WEEK);
  if (hit !== undefined) return hit;
  const res = await fetch(
    `https://${lang}.wikipedia.org/api/rest_v1/page/summary/${encodeURIComponent(title.replaceAll(' ', '_'))}`,
    { headers: UA, signal: AbortSignal.timeout(8000) },
  );
  if (!res.ok && res.status !== 404) throw new Error(`Wikipedia ${res.status}`);
  const text = res.ok ? (await res.json()).extract || null : null;
  bios.set(key, text);
  return text;
}

/** 위키백과 첫 문단 {ko, en} */
export async function playerBio(q) {
  const s = careers.stories[q];
  // 한쪽이 실패해도 다른 쪽은 보여준다
  const [ko, en] = await Promise.all([bio('ko', s?.ko), bio('en', s?.en)].map((p) => p.catch(() => null)));
  return { ko, en };
}
