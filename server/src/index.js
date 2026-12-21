import express from 'express';
import cors from 'cors';
import { config } from './config.js';
import { footballRouter } from './routes/football.js';
import { favoritesRouter } from './routes/favorites.js';
import { authRouter } from './routes/auth.js';

const app = express();
app.use(cors());
app.use(express.json());

app.get('/api/health', (req, res) => res.json({ ok: true, provider: config.provider }));
app.use('/api', footballRouter);
app.use('/api/auth', authRouter);
app.use('/api/favorites', favoritesRouter);

app.use((req, res) => res.status(404).json({ error: 'Not Found' }));

// 공통 에러 처리
app.use((err, req, res, _next) => {
  console.error(err);
  if (err.type === 'entity.parse.failed') return res.status(400).json({ error: '잘못된 요청 형식입니다.' });
  const isDb = err.code?.startsWith?.('ER_') || err.code === 'ECONNREFUSED';
  const status = err.status ?? (isDb ? 503 : 500);
  // DB 에러 메시지에는 내부 정보가 들어 있을 수 있어서 그대로 내보내지 않는다
  res.status(status).json({ error: isDb ? '데이터베이스 오류입니다.' : (err.message ?? '서버 오류') });
});

app.listen(config.port, () => {
  console.log(`MatchUp server: http://localhost:${config.port} (provider: ${config.provider})`);
});
