import { Router } from 'express';
import { config, LEAGUES } from '../config.js';
import { lateTracker, within } from '../rateLimit.js';
import { cached } from '../cache.js';
import { provider } from '../providers/index.js';
import { flagOf } from '../enrichers/flags.js';
import { findPlayerProfile } from '../enrichers/theSportsDb.js';
import { lineupOf } from '../enrichers/lineups.js';
import { latestRatings, ratingLeague } from '../enrichers/ratings.js';
import { seasonStats } from '../enrichers/seasonStats.js';
import { playerBio, playerStory } from '../enrichers/wikidata.js';
import { clubHistory, clubInfo, kitPhoto, knownPlayer, playerMoment } from '../playerIndex.js';
import { codeOf, crestOf, isKLeaguePlayer, isKLeagueTeam } from '../kleagueClubs.js';

export const footballRouter = Router();
const ttl = config.cacheTtlSeconds;

// 화면마다 필요한 인원이 달라도 API 는 한 번만 부르도록 항상 50명을 받아 둔다
const topScorers = (league) => cached(`scorers:${league}`, ttl * 5, () => provider.getScorers(league, { limit: 50 }), { staleSeconds: 6 * 3600, persist: true });

// 지원하지 않는 리그 코드는 막기
footballRouter.param('league', (req, res, next, code) => {
  const league = LEAGUES.find((l) => l.code === code.toUpperCase());
  if (!league) return res.status(404).json({ error: `지원하지 않는 리그: ${code}` });
  req.league = league.code;
  next();
});

// GET /api/leagues
footballRouter.get('/leagues', (req, res) => res.json(LEAGUES));

// GET /api/leagues/PL/standings
footballRouter.get('/leagues/:league/standings', async (req, res, next) => {
  try {
    res.json(await cached(`standings:${req.league}`, ttl, () => provider.getStandings(req.league), { staleSeconds: 3600, persist: true }));
  } catch (e) { next(e); }
});

// GET /api/leagues/PL/matches?from=2026-12-20&to=2026-12-27
footballRouter.get('/leagues/:league/matches', async (req, res, next) => {
  try {
    const { from, to } = req.query;
    res.json(await cached(`matches:${req.league}:${from}:${to}`, ttl, () =>
      provider.getMatches(req.league, { from, to })));
  } catch (e) { next(e); }
});

// GET /api/leagues/PL/scorers?limit=20  (득점/도움 랭킹)
footballRouter.get('/leagues/:league/scorers', async (req, res, next) => {
  try {
    const limit = Math.min(Number(req.query.limit) || 20, 50);
    res.json((await topScorers(req.league)).slice(0, limit));
  } catch (e) { next(e); }
});

const teamOf = (id) => cached(`team:${id}`, ttl * 10, () => provider.getTeam(id), { staleSeconds: 86_400, persist: true });

// GET /api/teams/57  (구단 정보 + 선수 명단)
footballRouter.get('/teams/:id', async (req, res, next) => {
  try {
    const team = await teamOf(req.params.id);
    const info = clubInfo[team.id];
    const lineup = lineupOf(team.id);
    const history = clubHistory(team.id);
    // 가장 최근 경기의 평점 (라인업의 이름 옆). 늦으면 이번에는 없이 보여준다
    const ratings = lineup && await within((async () => {
      const league = ratingLeague(team.id);
      const played = league && (await provider.getMatches(league, {}))
        .filter((m) => m.status === 'FINISHED' && (m.homeTeam.id === team.id || m.awayTeam.id === team.id));
      return latestRatings(team, played, lineup);
    })(), 4000);
    res.json(info ? {
      ...team,
      lineup,
      ratings,
      history,
      venue: info.venue[0],
      venueKo: info.venue[1],
      coach: info.coach?.name[0] ?? null,
      coachKo: info.coach?.name[1] ?? null,
      coachPhoto: Boolean(kitPhoto({ kit: info.coach?.photo })),
    } : { ...team, lineup, ratings, history });
  } catch (e) { next(e); }
});

// GET /api/teams/57/matches?limit=5  (최근 경기 결과)
footballRouter.get('/teams/:id/matches', async (req, res, next) => {
  try {
    const limit = Math.min(Number(req.query.limit) || 5, 20);
    res.json(await cached(`teamMatches:${req.params.id}:${limit}`, ttl, () =>
      provider.getTeamMatches(req.params.id, { limit }), { staleSeconds: 3600, persist: true }));
  } catch (e) { next(e); }
});

/** 대회별 이번 시즌 기록. 공식 기록에, 랭킹(50명)에 있는 선수는 랭킹 화면과 같은 골·도움과 순위를 쓴다 */
async function seasonByLeague(player) {
  const playerId = player.id;
  const official = player.team && !isKLeaguePlayer(playerId)
    ? await within(teamOf(player.team.id).then((team) => seasonStats(player, team)), 6000).catch(() => null) ?? [] : [];
  const leagues = LEAGUES.filter((l) => (l.code === 'KL1') === isKLeaguePlayer(playerId));
  const rows = await Promise.all(leagues.map(async ({ code }) => {
    const list = await topScorers(code).catch(() => []);
    const s = list.find((x) => x.player.id === playerId);
    const o = official.find((x) => x.league === code);
    if (!s) return o;
    return {
      ...o,
      league: code,
      appearances: o?.appearances || s.playedMatches,
      goals: s.goals,
      assists: s.assists,
      goalRank: 1 + list.filter((x) => x.goals > s.goals).length, // 같은 골 수는 공동 순위
    };
  }));
  return rows.filter(Boolean);
}

/** 이적이 위키데이터에 아직 없으면 지금 구단을 경력 끝에 붙인다 */
function withCurrentClub(clubs, team) {
  if (!team) return clubs.map((c) => ({ ...c, current: false }));
  // 끝난 날짜가 앞으로의 계약 만료일로 적힌 경우도 지금 구단이다
  const year = String(new Date().getFullYear());
  const at = clubs.findLastIndex((c) => c.teamId === team.id && !c.youth && (!c.to || c.to >= year));
  const list = clubs.map((c, i) => (i === at ? { ...c, to: null, ended: false, current: true } : { ...c, current: false }));
  if (at < 0) {
    list.push({ name: { en: team.name, ko: null }, teamId: team.id, from: null, to: null, ended: false, appearances: null, goals: null, loan: false, youth: false, current: true });
  }
  // 우리 구단은 앱이 번호로 엠블럼을 찾는다. K리그 구단만 공식 엠블럼 주소를 준다
  return list.map((c) => (c.teamId ? { ...c, crest: isKLeagueTeam(c.teamId) ? crestOf(codeOf(c.teamId)) : null } : c));
}

// GET /api/players  (검색용 전체 선수 명단. 한글 이름은 앱에 있어서 찾는 일은 앱이 한다)
footballRouter.get('/players', async (req, res, next) => {
  try {
    res.json(await cached('rosters', 3600, () => provider.getRosters(), { staleSeconds: 86_400 }));
  } catch (e) { next(e); }
});

// fast=1: 바로 되는 정보만 먼저 준다. 빠진 것이 있으면 partial: true 이고, 앱이 fast 없이 한 번 더 부른다
// GET /api/players/44?league=PL&fast=1  (선수 상세: 기본 정보 + 시즌 기록 + 클럽 경력 + 대표팀 + 최근/다음 경기 + 프로필)
footballRouter.get('/players/:id', async (req, res, next) => {
  try {
    const asked = String(req.query.league ?? '').toUpperCase();
    const league = (LEAGUES.find((l) => l.code === asked) ?? LEAGUES[0]).code;
    const fast = req.query.fast === '1';
    const tracker = lateTracker();
    const wait = (promise, ms) => tracker.within(promise, fast ? Math.min(ms, 250) : ms);
    const { partial, ...player } = await provider.getPlayer(req.params.id, { league, ...(fast && { wait: 250 }) });

    const known = knownPlayer(player.name, player.dateOfBirth);
    const q = known?.q;
    const story = q ? playerStory(q) : null;
    const [competitions, bio, found, schedule] = await Promise.all([
      wait(seasonByLeague(player), 7000).then((r) => r ?? []),
      q ? wait(playerBio(q), 3000) : null,
      // provider 가 프로필을 직접 주면(thesportsdb) 그대로 사용
      player.profile ?? (config.playerProfileSource === 'thesportsdb'
        ? wait(cached(`profile:${player.id}`, 60 * 60 * 24, () => findPlayerProfile(player)), 2500)
        : null),
      player.team && provider.getTeamSchedule ? wait(provider.getTeamSchedule(player.team.id), 2500) : null,
    ]);

    // football-data 무료 플랜은 선수 기록을 전부 0 으로 주기도 한다 → 출전 0 이면 득점 랭킹의 기록을 쓴다
    const stats = player.stats?.appearances ? player.stats : competitions.find((c) => c.league === league) ?? competitions.find((c) => c.league !== 'CL') ?? competitions[0] ?? player.stats ?? null;

    if (config.freePhotosOnly && found?.photo) found.photo = null;

    const profile = found || story || player.height ? {
      ...found,
      height: (player.height && `${player.height} cm`) ?? story?.height ?? found?.height ?? null,
      weight: (player.weight && `${player.weight} kg`) ?? story?.weight ?? found?.weight ?? null,
      birthPlace: story?.birthPlace?.en ?? found?.birthPlace ?? null,
      birthPlaceKo: story?.birthPlace?.ko ?? null,
      description: bio?.en ?? found?.description ?? null,
      descriptionKo: bio?.ko ?? null,
      source: [player.clubs && 'K LEAGUE', story && 'Wikidata · Wikipedia', found && 'TheSportsDB'].filter(Boolean).join(' · '),
    } : null;

    res.json({
      ...player,
      partial: Boolean(partial || tracker.late),
      moment: playerMoment(known),
      flag: player.nationality ? flagOf(player.nationality) : null,
      stats,
      profile,
      competitions,
      career: withCurrentClub(story?.clubs.some((c) => !c.youth) || !player.clubs ? story?.clubs ?? [] : [...story?.clubs ?? [], ...player.clubs], player.team),
      national: story?.national ?? [],
      awards: story?.awards ?? [],
      recentMatches: player.recentMatches?.length ? player.recentMatches : schedule?.recent ?? [],
      upcomingMatches: schedule?.upcoming ?? [],
    });
  } catch (e) { next(e); }
});
