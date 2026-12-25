import { fileURLToPath } from 'node:url';
import express from 'express';
import cors from 'cors';
import { config, LEAGUES } from './config.js';
import { footballRouter } from './routes/football.js';
import { favoritesRouter } from './routes/favorites.js';
import { authRouter } from './routes/auth.js';
import { mediaRouter } from './routes/media.js';
import { pool } from './db.js';
import { compressJson, compressStatic } from './middleware/compress.js';
import { lineupsAreOld, refreshLineups } from './enrichers/lineups.js';
import { warmSeasonStats } from './enrichers/seasonStats.js';
import { provider } from './providers/index.js';

const app = express();
app.use(cors());
app.use(express.json());
app.use(compressJson);

app.get('/api/health', (req, res) => res.json({ ok: true, provider: config.provider }));
app.use('/api', footballRouter);
app.use('/api', mediaRouter);
app.use('/api/auth', authRouter);
app.use('/api/favorites', favoritesRouter);

// 웹 앱도 같은 주소에서 열리게 한다 (공유 링크 하나로 앱과 API 를 함께). flutter 로 빌드한 것이 있을 때만
// 이 컴퓨터에서는 방금 빌드한 것(build/web), 온라인에서는 저장소에 넣어 둔 것(server/web)
for (const dir of ['../../build/web', '../web'].map((d) => fileURLToPath(new URL(d, import.meta.url)))) app.use(compressStatic(dir), express.static(dir));

app.use((req, res) => res.status(404).json({ error: 'Not Found' }));

// 공통 에러 처리
app.use((err, req, res, _next) => {
  console.error(err);
  if (err.type === 'entity.parse.failed') return res.status(400).json({ error: '잘못된 요청 형식입니다.' });
  const isDb = err.isDb || err.code?.startsWith?.('ER_') || err.code === 'ECONNREFUSED';
  const status = err.status ?? (isDb ? 503 : 500);
  // DB 에러 메시지에는 내부 정보가 들어 있을 수 있어서 그대로 내보내지 않는다
  res.status(status).json({ error: isDb ? '데이터베이스 오류입니다.' : (err.message ?? '서버 오류') });
});

/** 순위, 득점 순위, 구단 화면(평점 포함)을 미리 한 번씩 열어 둔다. 사용자가 쓸 호출 횟수를 남기도록 천천히 */
async function warmScreens() {
  await warmSeasonStats();
  const open = (path) => fetch(`http://localhost:${config.port}/api${path}`, { signal: AbortSignal.timeout(60_000) })
    .then((r) => (r.ok ? r.json() : null)).catch(() => null);
  const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const teams = new Set();
  for (const { code } of LEAGUES) {
    for (const t of await open(`/leagues/${code}/standings`) ?? []) teams.add(t.team.id);
    await wait(8000);
    await open(`/leagues/${code}/scorers`);
    await wait(8000);
  }
  for (const id of teams) {
    await open(`/teams/${id}`);
    await wait(500);
  }
}

app.listen(config.port, async () => {
  console.log(`MatchUp server: http://localhost:${config.port}`);
  console.log(
    config.provider === 'mock'
      ? '- 축구 데이터: 샘플(mock)'
      : `- 축구 데이터: ${config.provider} (실제 데이터)`,
  );
  // 이번 시즌 경기를 미리 받아 둔다 (기다리지 않음)
  provider.warmUp?.().then(async () => {
    await warmScreens();
    // 라인업이 3일 이상 지났으면 새로 받는다 (2~3분, 그동안은 전 자료로 보인다)
    if (provider.lineupSources && lineupsAreOld()) await refreshLineups(await provider.lineupSources());
  }).catch((e) => console.warn('- 미리 받기 실패:', e.message));
  try {
    await pool.query('SELECT 1 FROM users LIMIT 1');
    console.log('- DB: 연결 OK (로그인/즐겨찾기 사용 가능)');
  } catch (e) {
    console.warn(`- DB: 연결 실패 (${e.code ?? e.message}) - 로그인/즐겨찾기 안 됨. .env 의 DB 설정 확인 후 npm run db:init`);
  }
});
