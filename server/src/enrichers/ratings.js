// 구단의 가장 최근 경기에서 선수들이 받은 평점.
//   K리그: 공식 사이트의 평점 그대로
//   프리미어리그: 공식 평점이 없어서, 판타지 리그가 공개하는 경기 기록 점수(BPS)를 10점 만점으로 바꾼다 (computed)
//   라리가: 공식 경기 페이지의 문자 중계(골, 도움, 슈팅, 선방, 파울, 카드)로 계산한다 (computed)
//   세리에 A, UEFA 대회(챔스·유로파·컨퍼런스): 공식 사이트의 선수별 경기 기록으로 계산한다 (computed)
//   분데스리가: 선수별 기록이 공개되지 않아 골, 도움, 카드, 교체, 실점, 부문별 상위 선수만으로 계산한다 (basic)
// 리그 경기와 UEFA 경기 가운데 더 최근 것을 쓴다.
// 라인업 선수가 그 경기에 안 뛰었으면, 마지막으로 뛴 경기의 평점을 쓴다 (older)
import fs from 'node:fs';
import { cached } from '../cache.js';
import { createDiskCache } from '../diskCache.js';
import { codeOf, isKLeagueTeam } from '../kleagueClubs.js';
import { photoKey, players } from '../playerIndex.js';
import { matcher, SERIE_A } from './lineups.js';

const HEADERS = { 'User-Agent': 'FootballInfoApp/1.0 (student project)', 'Accept-Language': 'ko-KR,ko' };
const FPL = 'https://fantasy.premierleague.com/api';
const disk = createDiskCache('ratings');
const YEAR = 365 * 24 * 3600 * 1000;

async function json(url, options = {}) {
  const res = await fetch(url, { headers: HEADERS, signal: AbortSignal.timeout(20_000), ...options });
  if (!res.ok) throw new Error(`평점 HTTP ${res.status}`);
  return res.json();
}

/** match: 이 구단의 끝난 경기 (kLeague 어댑터가 준 것) */
async function kLeague(match) {
  if (!match) return null;
  const key = `kl:${match.id}`;
  const old = disk.get(key, YEAR);
  if (old) return old;
  const [year, gameId] = [Math.floor(match.id / 1000), match.id % 1000];
  const { data } = await json('https://www.kleague.com/api/ddf/match/getMatchRecordAllDetail.do', {
    method: 'POST',
    body: new URLSearchParams({
      year, yearTst: year, meetSeq: 1, gameId, gameIdTst: gameId, roundId: match.matchday,
      homeTeam: codeOf(match.homeTeam.id), awayTeam: codeOf(match.awayTeam.id),
    }),
  });
  const rows = [...data?.listH ?? [], ...data?.listA ?? []].filter((p) => p.playerPoint > 0);
  if (!rows.length) return null;
  const result = { date: match.utcDate, official: true, players: Object.fromEntries(rows.map((p) => [Number(p.playerId), p.playerPoint])) };
  disk.set(key, result);
  return result;
}

const fplPlayers = () => cached('fpl:players', 6 * 3600, async () => (await json(`${FPL}/bootstrap-static/`)).elements, { staleSeconds: 86_400 });
const fplFixtures = () => cached('fpl:fixtures', 600, () => json(`${FPL}/fixtures/`), { staleSeconds: 86_400 });
const fplWeek = (week) => cached(`fpl:week:${week}`, 600, async () => (await json(`${FPL}/event/${week}/live/`)).elements, { staleSeconds: 86_400 });

/** BPS 14(선발 선수의 중간값) → 6.6, 30 → 7.6, 60 → 9.4 */
const fromBps = (bps) => Math.round(Math.min(10, Math.max(3, 5.8 + bps * 0.06)) * 10) / 10;

async function premier(squad, before) {
  const elements = await fplPlayers();
  const byCode = new Map(elements.map((e) => [String(e.code), e]));
  // 유니폼 사진 주소에 들어 있는 번호가 판타지 리그의 선수 번호와 같다
  const mine = squad.map((p) => {
    const code = players[photoKey(p.name, p.dateOfBirth?.slice(0, 10))]?.kit?.match(/premierleague\.com\/.*\/(\d+)\.png$/)?.[1];
    return [p.id, byCode.get(code)];
  }).filter(([, e]) => e);
  if (mine.length < 8) return null; // 프리미어리그 구단이 아니다
  const teams = Object.entries(Object.groupBy(mine, ([, e]) => e.team)).sort((a, b) => b[1].length - a[1].length);
  const team = Number(teams[0][0]);
  // 사진 번호가 없는 선수는 같은 구단 안에서 이름으로 찾는다
  const linked = new Set(mine.map(([id]) => id));
  const codes = new Set(mine.map(([, e]) => e.code));
  const find = matcher(squad.filter((p) => !linked.has(p.id)));
  for (const e of elements.filter((x) => x.team === team && !codes.has(x.code))) {
    const { id } = find({ names: [`${e.first_name} ${e.second_name}`, e.web_name] });
    if (id && !linked.has(id)) { linked.add(id); mine.push([id, e]); }
  }
  const last = (await fplFixtures()).filter((f) => f.finished_provisional && f.event && f.kickoff_time < before && (f.team_h === team || f.team_a === team))
    .sort((a, b) => b.kickoff_time.localeCompare(a.kickoff_time))[0];
  if (!last) return null;
  const stats = new Map((await fplWeek(last.event)).map((x) => [x.id, x.stats]));
  const rated = mine.filter(([, e]) => stats.get(e.id)?.minutes > 0).map(([id, e]) => [id, fromBps(stats.get(e.id).bps)]);
  return { date: last.kickoff_time, official: false, players: Object.fromEntries(rated) };
}

const MAP = (() => {
  try { return JSON.parse(fs.readFileSync(new URL('../../data/lineup-teams.json', import.meta.url), 'utf8')); } catch { return {}; }
})();
const LALIGA = MAP.laliga ?? {};
const keyOf = (map, id) => Object.keys(map ?? {}).find((k) => map[k] === id);
/** 가장 최근 경기를 football-data 에서 찾아야 하는 리그 */
export const ratingLeague = (id) => (isKLeagueTeam(id) ? 'KL1' : LALIGA[id] ? 'PD' : keyOf(MAP.bundesliga, id) ? 'BL1' : null);

const round = (n) => Math.round(Math.min(10, Math.max(3, n)) * 10) / 10;
const BACK = { Goalkeeper: [0.6, 0.3], Defence: [0.5, 0.15] }; // [무실점, 실점마다]
/** 실점과 승패 몫. margin: 우리 골 - 상대 골 */
function teamPart(position, minutes, conceded, margin) {
  const back = BACK[position];
  const defence = !back ? 0 : conceded === 0 ? (minutes >= 60 ? back[0] : 0) : -back[1] * conceded * Math.min(1, minutes / 90);
  return defence + 0.2 * Math.sign(margin) * Math.min(1, minutes / 60);
}

/** 선수별 공식 경기 기록 → 평점. s: 기록 이름 → 값 */
function fromStats(position, s, conceded, margin) {
  const passes = s.passes ? Math.max(-0.4, Math.min(0.4, (s.passesOk / s.passes - 0.8) * s.passes * 0.03)) : 0;
  return round(6.2 + s.goals * 1 + s.assists * 0.7 + Math.max(0, s.onTarget - s.goals) * 0.15 + s.keyPasses * 0.12
    + s.tackles * 0.08 + s.recoveries * 0.04 + s.clearances * 0.03 + s.saves * 0.25 + passes
    - s.fouls * 0.06 - s.yellow * 0.3 - s.red * 1.5 - s.ownGoals * 1 - s.missedPenalties * 0.8
    + teamPart(position, s.minutes, conceded, margin));
}

async function serieA(squad, teamId, before) {
  const sdpId = keyOf(MAP.serieA, teamId);
  const matches = await cached('ratings:sa:matches', 600, async () => (await json(`${SERIE_A}/matches?locale=en-GB`)).matches, { staleSeconds: 86_400, persist: true });
  const m = matches.filter((x) => x.status === 'FINISHED' && x.matchDateUtc < before && (x.home.teamId === sdpId || x.away.teamId === sdpId))
    .sort((a, b) => b.matchDateUtc.localeCompare(a.matchDateUtc))[0];
  if (!m) return null;
  const key = `sa:${m.matchId}:${teamId}`;
  const old = disk.get(key, YEAR);
  if (old) return old;
  // 이 자료만 주소가 matches 가 아니라 match 다
  const { players: list } = await json(`${SERIE_A}/match/${encodeURIComponent(m.matchId)}/playerstats?locale=en-GB`);
  const home = m.home.teamId === sdpId;
  const [mine, theirs] = home ? [m.providerHomeScore, m.providerAwayScore] : [m.providerAwayScore, m.providerHomeScore];
  const find = matcher(squad);
  const rated = [];
  for (const { player: p, team, stats } of list) {
    if (team.teamId !== sdpId) continue;
    const v = Object.fromEntries(stats.map((x) => [x.statsId, Number(x.statsValue) || 0]));
    if (!(v.minsPlayed > 0)) continue;
    const { id } = find({ id: p.playerId.split('::').pop(), names: [p.shortName, p.displayName, [p.mediaFirstName, p.mediaLastName].filter(Boolean).join(' ')] });
    if (!id) continue;
    rated.push([id, fromStats(squad.find((x) => x.id === id).position, {
      minutes: v.minsPlayed, goals: v.goals ?? 0, assists: v.goalAssist ?? 0, onTarget: v.ontargetScoringAtt ?? 0, keyPasses: v.totalAttAssist ?? 0,
      tackles: (v.wonTackle ?? 0) + (v.interception ?? 0), recoveries: v.ballRecovery ?? 0, clearances: v.totalClearance ?? 0, saves: v.saves ?? 0,
      passes: v.totalPass ?? 0, passesOk: v.accuratePass ?? 0, fouls: v.fouls ?? 0, yellow: v.yellowCard ?? 0, red: Math.max(v.redCard ?? 0, v.secondYellow ?? 0),
      ownGoals: v.ownGoals ?? 0, missedPenalties: v.penaltyMissed ?? 0,
    }, theirs, mine - theirs)]);
  }
  if (rated.length < 8) return null;
  const out = { date: m.matchDateUtc, official: false, players: Object.fromEntries(rated) };
  disk.set(key, out);
  return out;
}

async function uefa(squad, teamId, before) {
  const uefaId = keyOf(MAP.uefa, teamId);
  if (!uefaId) return null;
  const now = new Date();
  const year = now.getFullYear() + (now.getMonth() >= 6 ? 1 : 0);
  const matches = await cached('ratings:uefa:matches', 600, async () => (await Promise.all([1, 14, 2019].map((c) => // 챔스, 유로파, 컨퍼런스
    json(`https://match.uefa.com/v5/matches?competitionId=${c}&seasonYear=${year}&phase=TOURNAMENT&order=DESC&offset=0&limit=100&status=FINISHED`)))).flat()
    .map((m) => ({ id: m.id, date: m.kickOffTime.dateTime, home: String(m.homeTeam.id), away: String(m.awayTeam.id), score: m.score?.regular ?? m.score?.total })), { staleSeconds: 86_400, persist: true });
  const m = matches.filter((x) => x.date < before && (x.home === uefaId || x.away === uefaId)).sort((a, b) => b.date.localeCompare(a.date))[0];
  if (!m?.score) return null;
  const key = `uefa:${m.id}:${teamId}`;
  const old = disk.get(key, YEAR);
  if (old) return old;
  const [lineups, list] = await Promise.all([
    json(`https://match.uefa.com/v5/matches/${m.id}/lineups`), json(`https://matchstats.uefa.com/v2/player-statistics/${m.id}`)]);
  const home = m.home === uefaId;
  const side = lineups[home ? 'homeTeam' : 'awayTeam'];
  const [mine, theirs] = home ? [m.score.home, m.score.away] : [m.score.away, m.score.home];
  const byId = new Map(list.map((x) => [String(x.playerId), x.statistics]));
  const find = matcher(squad);
  const rated = [];
  for (const { player: p } of [...side.field ?? [], ...side.bench ?? []]) {
    const v = Object.fromEntries((byId.get(String(p.id)) ?? []).map((x) => [x.name, Number(x.value) || 0]));
    if (!(v.played_time > 0)) continue;
    const { id } = find({ id: String(p.id), names: [p.internationalName, p.clubShirtName] });
    if (!id) continue;
    rated.push([id, fromStats(squad.find((x) => x.id === id).position, {
      minutes: v.played_time, goals: v.goals ?? 0, assists: v.assists ?? 0, onTarget: v.attempts_on_target ?? 0, keyPasses: v.key_passes ?? v.chance_created ?? 0,
      tackles: v.tackles_won ?? 0, recoveries: v.recovered_ball ?? 0, clearances: v.clearance_completed ?? 0, saves: v.saves ?? 0,
      passes: v.passes_attempted ?? 0, passesOk: v.passes_completed ?? 0, fouls: v.fouls_committed ?? 0, yellow: v.yellow_cards ?? 0, red: v.red_cards ?? 0,
      ownGoals: v.own_goal_conceded ?? 0, missedPenalties: v.penalty_miss ?? 0,
    }, theirs, mine - theirs)]);
  }
  if (rated.length < 8) return null;
  const out = { date: m.date, official: false, players: Object.fromEntries(rated) };
  disk.set(key, out);
  return out;
}

async function bundesliga(squad, teamId, match) {
  if (!match) return null;
  const key = `bl:${match.id}:${teamId}`;
  const old = disk.get(key, YEAR);
  if (old) return old;
  const year = Number(match.utcDate.slice(0, 4)) - (Number(match.utcDate.slice(5, 7)) < 7 ? 1 : 0);
  const slug = `${keyOf(MAP.bundesliga, match.homeTeam.id)}-vs-${keyOf(MAP.bundesliga, match.awayTeam.id)}`;
  const res = await fetch(`https://www.bundesliga.com/en/bundesliga/matchday/${year}-${year + 1}/${match.matchday}/${slug}/stats`, { headers: { 'User-Agent': HEADERS['User-Agent'] }, signal: AbortSignal.timeout(25_000) });
  if (!res.ok) throw new Error(`평점 HTTP ${res.status}`);
  const scripts = [...(await res.text()).matchAll(/<script[^>]*type="application\/json"[^>]*>([\s\S]*?)<\/script>/g)].map((x) => x[1]);
  const state = JSON.parse(scripts.sort((a, b) => b.length - a.length)[0]);
  const parts = Object.values(state).filter((x) => x?.b && x.u);
  const side = match.homeTeam.id === teamId ? 'home' : 'away';
  const eleven = parts.find((x) => x.u.includes('/lineup.json'))?.b?.[side];
  const stats = parts.find((x) => x.u.includes('/stats.json'))?.b;
  let entries = null;
  (function look(o) { // 중계는 경기 번호 아래 liveBlogEntries 에 들어 있다
    if (!o || typeof o !== 'object' || entries) return;
    if (o.liveBlogEntries) { entries = Object.values(o.liveBlogEntries); return; }
    Object.values(o).forEach(look);
  })(state);
  const starters = eleven?.startingEleven?.persons;
  if (!starters?.length || !entries) return null;

  const people = new Map(starters.map((p) => [p.dflDatalibraryObjectId, { name: p.name, on: 0, off: 90, score: 0 }]));
  const add = (p, points) => { const row = people.get(p?.dflDatalibraryObjectId); if (row) row.score += points; };
  const events = entries.filter((e) => e.side === side || e.entryType === 'playerOfTheMatch' || e.entryType === 'ownGoal')
    .sort((a, b) => a.order - b.order);
  for (const { entryType, detail, playtime } of events) {
    if (entryType === 'sub') {
      const out = people.get(detail.out?.dflDatalibraryObjectId);
      if (out) out.off = playtime.minute;
      if (detail.in) people.set(detail.in.dflDatalibraryObjectId, { name: detail.in.name, on: Math.min(89, playtime.minute), off: 90, score: 0 });
    } else if (entryType === 'goal') { add(detail.scorer, detail.penalty ? 0.8 : 1.1); add(detail.assist, 0.8); }
    else if (entryType === 'ownGoal') add(detail.scorer ?? detail.person, -1);
    else if (entryType === 'yellowCard') add(detail.person, -0.35);
    else if (/red/i.test(entryType)) add(detail.person, -1.5);
    else if (entryType === 'playerOfTheMatch') add(detail.playerOfTheMatch, 0.4);
  }
  (stats?.fantasyManagerRanking?.[side] ?? []).forEach((p, i) => add(p, [0.6, 0.45, 0.3][i] ?? 0)); // 공식 판타지 점수 상위 3명
  for (const kind of ['challengesWon', 'shots']) add(stats?.playerRankings?.[kind]?.[side], 0.2);

  const [mine, theirs] = side === 'home' ? [match.score.home, match.score.away] : [match.score.away, match.score.home];
  const find = matcher(squad);
  const rated = [];
  for (const [dfl, p] of people) {
    const { id } = find({ id: dfl.toLowerCase(), names: [p.name] });
    if (!id) continue;
    const minutes = Math.max(1, p.off - p.on);
    rated.push([id, round(6.4 + p.score + teamPart(squad.find((x) => x.id === id).position, minutes, theirs, mine - theirs))]);
  }
  if (rated.length < 8) return null;
  const out = { date: match.utcDate, official: false, basic: true, players: Object.fromEntries(rated) };
  disk.set(key, out);
  return out;
}

/** 문자 중계 한 줄에서 [선수 이름, 점수] 들 */
function scoreLine(line) {
  const assist = line.match(/Assisted by ([^.]+?)(?: with| following|\.|$)/)?.[1];
  let m;
  if ((m = line.match(/^Goal! .*?\d\. (.+?) \([^)]+\)/))) return [[m[1], /penalty/i.test(line) ? 0.8 : 1.1], [assist, 0.8]];
  if ((m = line.match(/^Own Goal by (.+?),/))) return [[m[1], -1]];
  if ((m = line.match(/^Penalty (?:missed|saved)\S* .*?\. ?(.+?) \(/i))) return [[m[1], -0.8]];
  if ((m = line.match(/^Attempt saved\. (.+?) \([^)]+\).*?(?:by (.+?) \([^)]+\))?\.(?: Assisted|$)/))) return [[m[1], 0.2], [m[2], 0.25], [assist, 0.15]];
  if ((m = line.match(/^Attempt (?:missed|blocked)\. (.+?) \(/))) return [[m[1], 0.02], [assist, 0.12]];
  if ((m = line.match(/^(.+?) \([^)]+\) hits /))) return [[m[1], 0.2], [assist, 0.15]];
  if ((m = line.match(/^Foul by (.+?) \(/))) return [[m[1], -0.08]];
  if ((m = line.match(/^(.+?) \([^)]+\) wins a free kick/))) return [[m[1], 0.06]];
  if ((m = line.match(/^(?:Second yellow card to )?(.+?) \([^)]+\)(?: is shown the (yellow|red) card|.*)/)) && /card/i.test(line)) {
    return [[m[1], /red card|second yellow/i.test(line) ? -1.5 : -0.35]];
  }
  return [];
}

async function laliga(squad, teamId, match) {
  if (!match) return null;
  const key = `pd3:${match.id}:${teamId}`;
  const old = disk.get(key, YEAR);
  if (old) return old;
  const year = Number(match.utcDate.slice(0, 4)) - (Number(match.utcDate.slice(5, 7)) < 7 ? 1 : 0);
  const slug = `temporada-${year}-${year + 1}-laliga-ea-sports-${LALIGA[match.homeTeam.id]}-${LALIGA[match.awayTeam.id]}-${match.matchday}`;
  const res = await fetch(`https://www.laliga.com/en-GB/match/${slug}`, { headers: { 'User-Agent': HEADERS['User-Agent'] }, signal: AbortSignal.timeout(20_000) });
  if (!res.ok) throw new Error(`평점 HTTP ${res.status}`);
  const page = JSON.parse((await res.text()).match(/<script id="__NEXT_DATA__"[^>]*>([\s\S]*?)<\/script>/)[1]).props.pageProps;
  const home = match.homeTeam.id === teamId;
  const side = page.data?.lineups?.[home ? 'home' : 'away'];
  const lines = (page.data?.comments ?? []).map((c) => c.content ?? '');
  if (!side?.starts?.length || lines.length < 20) return null; // 중계가 아직 없다

  // 등장한 선수: 이름 → { 우리 선수, 뛴 시간 }
  const byPhoto = new Map(squad.map((p) => [players[photoKey(p.name, p.dateOfBirth?.slice(0, 10))]?.kit?.match(/\/p(\d+)\//)?.[1], p]).filter(([photo]) => photo));
  const find = matcher(squad);
  const seen = new Map();
  const people = [];
  const minuteOf = (test) => page.data.comments.find((c) => test(c.content ?? ''))?.time;
  for (const [list, start] of [[side.starts, true], [side.subs ?? [], false]]) {
    for (const s of list) {
      const names = [s.person.nickname, s.person.name].filter(Boolean);
      const on = start ? 0 : minuteOf((t) => names.some((n) => t.startsWith('Substitution') && t.includes(`. ${n} replaces `)));
      if (on === undefined) continue; // 안 뛴 후보
      const off = minuteOf((t) => names.some((n) => t.startsWith('Substitution') && t.includes(` replaces ${n}`))) ?? 90;
      const p = byPhoto.get(JSON.stringify(s.photos ?? '').match(/\/p(\d+)\//)?.[1]) ?? squad.find((x) => x.id === find({ names }).id);
      const row = { p, minutes: Math.max(1, off - on), score: 0 };
      people.push(row);
      for (const n of names) seen.set(n, row);
    }
  }
  for (const line of lines) for (const [name, points] of scoreLine(line)) if (seen.has(name)) seen.get(name).score += points;

  const [mine, theirs] = home ? [match.score.home, match.score.away] : [match.score.away, match.score.home];
  const rated = people.filter((x) => x.p).map(({ p, minutes, score }) => {
    return [p.id, round(6.3 + score + teamPart(p.position, minutes, theirs, mine - theirs))];
  });
  if (rated.length < 8) return null;
  const out = { date: match.utcDate, official: false, players: Object.fromEntries(rated) };
  disk.set(key, out);
  return out;
}

/**
 * played: ratingLeague 가 있는 구단의 끝난 리그 경기들 (오래된 것부터)
 * lineup: 라인업. 이 선수들의 평점이 다 찰 때까지, 라인업이 나온 경기까지만 거슬러 올라간다
 */
export const latestRatings = (team, played, lineup) => cached(`ratings3:${team.id}`, 600, async () => {
  const { id, squad } = team;
  const before = (date) => played?.findLast((m) => m.utcDate < date);
  const league = isKLeagueTeam(id) ? (date) => kLeague(before(date))
    : LALIGA[id] ? (date) => laliga(squad, id, before(date))
      : keyOf(MAP.serieA, id) ? (date) => serieA(squad, id, date)
        : keyOf(MAP.bundesliga, id) ? (date) => bundesliga(squad, id, before(date))
          : (date) => premier(squad, date);
  const sources = [league, (date) => uefa(squad, id, date)];
  const next = (load, date) => load(date).catch((e) => { console.warn(`[평점] ${team.name}:`, e.message); return null; });
  const heads = await Promise.all(sources.map((load) => next(load, '9999')));

  let result = null;
  let missing = new Set(lineup.rows.flat().map((p) => p.id).filter(Boolean));
  for (let step = 0; step < 16 && missing.size; step++) {
    const at = heads[1] && (!heads[0] || heads[1].date > heads[0].date) ? 1 : 0;
    const game = heads[at];
    if (!game || (result && game.date.slice(0, 10) < lineup.date)) break;
    if (!result) result = { ...game, players: { ...game.players }, older: {} };
    else {
      for (const p of missing) {
        if (!game.players[p]) continue;
        result.players[p] = game.players[p];
        result.older[p] = game.date;
      }
    }
    missing = new Set([...missing].filter((p) => !result.players[p]));
    if (missing.size) heads[at] = await next(sources[at], game.date);
  }
  return result;
}, { staleSeconds: 86_400, persist: true });
