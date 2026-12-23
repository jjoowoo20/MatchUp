// 이번 시즌 선수별 기록 (출전, 골, 도움, 시간, 경고, 퇴장).
// football-data 무료 플랜은 리그별 득점 상위 50명만 주므로, 나머지 선수는 각 리그 공식 사이트의 기록을 쓴다.
//   프리미어리그·라리가·세리에 A·챔피언스리그: 전체 선수 기록을 한꺼번에 받아 둔다
//   분데스리가: 선수별로 하나씩 받는다
import fs from 'node:fs';
import { cached } from '../cache.js';
import { photoKey, players } from '../playerIndex.js';
import { matcher, SERIE_A } from './lineups.js';
import { sameName, words } from './names.js';

const HEADERS = { 'User-Agent': 'FootballInfoApp/1.0 (student project)', 'Accept-Language': 'en' };
const PREMIER = 'https://sdp-prem-prod.premier-league-prod.pulselive.com/api/v3/competitions/8/seasons/2026/players/stats/leaderboard';
const BUNDESLIGA = 'https://wapp.bapi.bundesliga.com/all/DFL-COM-000001/seasons/DFL-SEA-0001KA/stats/playerPage';
const UEFA = 'https://compstats.uefa.com/v1/player-ranking?competitionId=1&seasonYear=2027&phase=TOURNAMENT&order=DESC&optionalFields=PLAYER&stats=matches_appearance,goals,assists,minutes_played_official,yellow_cards,red_cards&limit=100';
const HOURS = 3600;

const MAP = (() => {
  try { return JSON.parse(fs.readFileSync(new URL('../../data/lineup-teams.json', import.meta.url), 'utf8')); } catch { return {}; }
})();
const LALIGA = Object.fromEntries(Object.entries(MAP.laliga ?? {}).map(([id, slug]) => [slug, Number(id)]));
// 경기 주소와 기록 페이지에서 이름을 다르게 쓰는 구단
Object.assign(LALIGA, { 'c-a-osasuna': 79, 'rcd-espanyol': 80, 'd-alaves': 263, 'elche-c-f': 285 });

async function get(url, type = 'json') {
  const res = await fetch(url, { headers: HEADERS, signal: AbortSignal.timeout(30_000) });
  if (!res.ok) throw new Error(`시즌 기록 HTTP ${res.status}`);
  return res[type]();
}

/** 2쪽부터 끝까지 세 쪽씩 */
async function rest(pages, load) {
  const out = [];
  for (let p = 2; p <= pages; p += 3) out.push(...await Promise.all([p, p + 1, p + 2].filter((n) => n <= pages).map(load)));
  return out.flat();
}

// 결과는 모두 [{ id, names, teamId, appearances, goals, assists, minutesPlayed, yellowCards, redCards }]
const LOADERS = {
  async PL() {
    const rows = [];
    let next = '';
    do {
      const { data, pagination } = await get(`${PREMIER}?_sort=appearances:desc&_limit=100${next && `&_next=${encodeURIComponent(next)}`}`);
      rows.push(...data);
      next = data.length ? pagination._next : null;
    } while (next && rows.length < 1500);
    return rows.map(({ playerMetadata: p, stats: s }) => ({
      id: p.id, names: [p.name, `${p.firstName} ${p.lastName}`], teamId: MAP.premier[p.currentTeam?.id],
      appearances: s.appearances, goals: s.goals, assists: s.goalAssists, minutesPlayed: s.timePlayed,
      yellowCards: s.yellowCards, redCards: s.totalRedCards ?? s.redCards,
    }));
  },
  async PD() {
    const load = async (page) => JSON.parse((await get(`https://www.laliga.com/en-GB/stats/laliga-easports/scorers/page/${page}`, 'text'))
      .match(/<script id="__NEXT_DATA__"[^>]*>([\s\S]*?)<\/script>/)[1]).props.pageProps.statsData;
    const first = await load(1);
    const rows = [...first.player_rankings, ...await rest(Math.ceil(first.total / first.player_rankings.length), async (p) => (await load(p)).player_rankings)];
    return rows.map((p) => {
      const s = Object.fromEntries(p.stats.map((x) => [x.name, x.stat]));
      return {
        id: String(p.opta_id ?? '').replace(/^p/, ''), names: [p.nickname, p.name], teamId: LALIGA[p.team?.slug],
        appearances: s.total_games, goals: s.total_goals, assists: s.total_assists, minutesPlayed: s.total_mins_played,
        yellowCards: s.total_yellow_card, redCards: s.total_red_card,
      };
    });
  },
  async SA() {
    const load = (page) => get(`${SERIE_A}/stats/players?locale=en-GB&page=${page}`);
    const first = await load(1);
    const rows = [...first.players, ...await rest(first.pagination.totalPages, async (p) => (await load(p)).players)];
    return rows.map((p) => {
      const s = Object.fromEntries(p.stats.map((x) => [x.statsId, x.statsValue]));
      return {
        id: p.playerId.split('::').pop(), names: [p.shortName, p.displayName, [p.mediaFirstName, p.mediaLastName].filter(Boolean).join(' ')], teamId: MAP.serieA[p.team?.teamId],
        appearances: s['games-played'], goals: s.goals, assists: s.assists, minutesPlayed: s['minutes-played'],
        yellowCards: s['yellow-cards'], redCards: s['red-cards'],
      };
    });
  },
  async CL() {
    const rows = [];
    for (let at = 0; at < 2000; at += 100) {
      const list = await get(`${UEFA}&offset=${at}`);
      rows.push(...list);
      if (list.length < 100) break;
    }
    return rows.filter((x) => x.player).map(({ player: p, statistics }) => {
      const s = Object.fromEntries(statistics.map((x) => [x.name, x.value]));
      return {
        id: String(p.id), names: [p.internationalName, p.clubShirtName], teamId: MAP.uefa[p.clubId],
        appearances: s.matches_appearance, goals: s.goals, assists: s.assists, minutesPlayed: s.minutes_played_official,
        yellowCards: s.yellow_cards, redCards: s.red_cards,
      };
    });
  },
};
const FIELDS = ['appearances', 'goals', 'assists', 'minutesPlayed', 'yellowCards', 'redCards'];
const NONE = Object.fromEntries(FIELDS.map((f) => [f, 0]));

const rowsOf = (league) => cached(`season2:${league}`, 3 * HOURS, async () => (await LOADERS[league]()).filter((r) => r.teamId)
  .map((r) => ({ ...r, ...Object.fromEntries(FIELDS.map((f) => [f, Math.round(Number(r[f]) || 0)])) })), { staleSeconds: 7 * 24 * HOURS, persist: true });

/** 한 구단의 기록을 우리 명단과 잇는다: 사진 번호가 같은 선수 먼저, 나머지는 이름이 가장 비슷한 순서로 */
function link(rows, squad) {
  const byKit = matcher(squad);
  const found = new Map();
  const left = rows.filter((r) => {
    const { id } = byKit({ id: r.id, names: [] });
    if (!id || found.has(id)) return true;
    found.set(id, r);
    return false;
  });
  const pairs = left.flatMap((r) => squad.filter((p) => !found.has(p.id)).map((p) => ({
    r, p, score: Math.max(0, ...r.names.filter(Boolean).map((n) => Math.max(sameName(p.name, n), sameName(n, p.name)))),
  }))).filter((x) => x.score > 0).sort((a, b) => b.score - a.score);
  const used = new Set();
  for (const { r, p } of pairs) {
    if (used.has(r) || found.has(p.id)) continue;
    used.add(r);
    found.set(p.id, r);
  }
  // 누구 것인지 모르고 남은 기록 (대부분 떠난 선수). 이름이 겹치면 0경기라고 말할 수 없다
  const strangers = new Set(left.filter((r) => !used.has(r) && r.appearances).flatMap((r) => r.names.flatMap(words)));
  return { found, unsure: (p) => words(p.name).some((w) => strangers.has(w)) };
}

async function bundesliga(player) {
  const id = players[photoKey(player.name, player.dateOfBirth?.slice(0, 10))]?.kit?.match(/dfl-obj-\w+/)?.[0].toUpperCase();
  if (!id) return null;
  const s = await cached(`season:BL1:${id}`, 3 * HOURS, async () => (await get(`${BUNDESLIGA}/${id}/seasonStats.json`)) ?? {}, { staleSeconds: 7 * 24 * HOURS, persist: true });
  const v = (name) => s[name]?.value ?? 0;
  return {
    appearances: v('matchesPlayed'), goals: v('shotsAtGoalSuccessful'), assists: v('assists'),
    yellowCards: v('cardsYellow'), redCards: v('cardsRed') + v('cardsYellowRed'),
  };
}

/** player 의 대회별 이번 시즌 기록 [{ league, appearances, … }]. 못 구한 대회는 뺀다 */
export async function seasonStats(player, team) {
  const jobs = [];
  if (Object.values(MAP.bundesliga ?? {}).includes(team.id)) jobs.push(['BL1', () => bundesliga(player)]);
  for (const [league, ids] of [['PL', MAP.premier], ['PD', LALIGA], ['SA', MAP.serieA], ['CL', MAP.uefa]]) {
    if (!Object.values(ids ?? {}).includes(team.id)) continue;
    jobs.push([league, async () => {
      const all = await rowsOf(league);
      const rows = all.filter((r) => r.teamId === team.id);
      if (!rows.length) return null; // 이번 시즌 이 대회에 없는 구단
      const { found, unsure } = link(rows, team.squad);
      const row = found.get(player.id)
        ?? all.find((r) => matcher([player])({ id: r.id, names: [] }).id) // 시즌 중에 옮긴 선수는 전 구단에 적혀 있기도 하다
        ?? (unsure(player) ? null : NONE);
      return row && Object.fromEntries(FIELDS.map((f) => [f, row[f]]));
    }]);
  }
  const list = await Promise.all(jobs.map(async ([league, load]) => {
    const s = await load().catch((e) => { console.warn(`[시즌 기록] ${league} ${player.name}:`, e.message); return null; });
    return s && { league, ...s };
  }));
  return list.filter(Boolean);
}

/** 서버를 켤 때 미리 받아 둔다 */
export const warmSeasonStats = async () => {
  for (const league of Object.keys(LOADERS)) await rowsOf(league).catch((e) => console.warn(`[시즌 기록] ${league}:`, e.message));
};
