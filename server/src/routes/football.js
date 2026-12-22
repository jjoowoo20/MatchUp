import { Router } from 'express';
import { config, LEAGUES } from '../config.js';
import { cached } from '../cache.js';
import { provider } from '../providers/index.js';
import { findPlayerProfile } from '../enrichers/theSportsDb.js';

export const footballRouter = Router();
const ttl = config.cacheTtlSeconds;

// 화면마다 필요한 인원이 달라도 API 는 한 번만 부르도록 항상 50명을 받아 둔다
const topScorers = (league) => cached(`scorers:${league}`, ttl * 5, () => provider.getScorers(league, { limit: 50 }), { staleSeconds: 3600 });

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
    res.json(await cached(`standings:${req.league}`, ttl, () => provider.getStandings(req.league), { staleSeconds: 600 }));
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

// GET /api/teams/57  (구단 정보 + 선수 명단)
footballRouter.get('/teams/:id', async (req, res, next) => {
  try {
    res.json(await cached(`team:${req.params.id}`, ttl * 10, () => provider.getTeam(req.params.id)));
  } catch (e) { next(e); }
});

// GET /api/teams/57/matches?limit=5  (최근 경기 결과)
footballRouter.get('/teams/:id/matches', async (req, res, next) => {
  try {
    const limit = Math.min(Number(req.query.limit) || 5, 20);
    res.json(await cached(`teamMatches:${req.params.id}:${limit}`, ttl, () =>
      provider.getTeamMatches(req.params.id, { limit })));
  } catch (e) { next(e); }
});

// GET /api/players/44?league=PL  (선수 상세: 기본 정보 + 시즌 기록 + 최근 경기 + 프로필)
footballRouter.get('/players/:id', async (req, res, next) => {
  try {
    const asked = String(req.query.league ?? '').toUpperCase();
    const league = (LEAGUES.find((l) => l.code === asked) ?? LEAGUES[0]).code;
    const player = await cached(`player:${req.params.id}:${league}`, ttl * 10, () =>
      provider.getPlayer(req.params.id, { league }));

    // football-data 무료 플랜은 선수 기록을 전부 0 으로 준다 → 출전 0 이면 기록 없음으로 보고 득점 랭킹에서 찾는다
    let stats = player.stats?.appearances ? player.stats : null;
    if (!stats) {
      const scorers = await topScorers(league);
      const s = scorers.find((x) => x.player.id === player.id);
      if (s) stats = { appearances: s.playedMatches, goals: s.goals, assists: s.assists };
    }

    // 사진/키/몸무게/소개 보강 (하루 캐시)
    // provider 가 프로필을 직접 주면(thesportsdb) 그대로 사용
    const profile = player.profile ?? (config.playerProfileSource === 'thesportsdb'
      ? await cached(`profile:${player.id}`, 60 * 60 * 24, () => findPlayerProfile(player)).catch(() => null) // 오류는 캐시하지 않고 다음에 다시 시도
      : null);

    res.json({ ...player, stats, profile });
  } catch (e) { next(e); }
});
