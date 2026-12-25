import 'dotenv/config';

/** 온라인 DB 주소 한 줄(DB_URL, postgres:// 또는 mysql://사용자:비밀번호@호스트:포트/이름) → 연결 설정. 있으면 DB_HOST 등보다 먼저 쓴다 */
function dbFromUrl() {
  if (!process.env.DB_URL?.trim()) return {};
  try {
    const u = new URL(process.env.DB_URL.trim());
    const postgres = u.protocol === 'postgres:' || u.protocol === 'postgresql:';
    if (!(postgres || u.protocol === 'mysql:') || !u.hostname) throw new Error();
    return {
      ...(postgres && { type: 'postgres', database: u.pathname.slice(1) || 'postgres' }),
      host: u.hostname,
      port: Number(u.port || (postgres ? 5432 : 3306)),
      user: decodeURIComponent(u.username),
      password: decodeURIComponent(u.password),
    };
  } catch {
    // 주소가 틀려도 로그인만 안 되고 나머지는 돌아가게 한다
    console.warn('- DB_URL 형식이 틀렸습니다. postgres:// 또는 mysql:// 로 시작하는 주소 전체를 넣으세요.');
    return { host: 'none' };
  }
}

/** 인증서 내용. 붙여넣을 때 줄바꿈이 사라졌어도 원래 모양으로 되돌린다 */
function certificate(text = '') {
  const blocks = text.replaceAll('\\n', '\n').matchAll(/-----BEGIN CERTIFICATE-----([\s\S]*?)-----END CERTIFICATE-----/g);
  return [...blocks].map(([, body]) => `-----BEGIN CERTIFICATE-----\n${body.replace(/\s+/g, '').replace(/.{1,64}/g, '$&\n')}-----END CERTIFICATE-----\n`).join('');
}
const dbCertificate = certificate(process.env.DB_SSL_CA);

export const config = {
  port: Number(process.env.PORT ?? 3000),
  // auto: football-data 키가 있으면 football-data, 없으면 thesportsdb(키 없이 실제 데이터)
  provider: (() => {
    const p = process.env.FOOTBALL_PROVIDER || 'auto';
    if (p !== 'auto') return p;
    return process.env.FOOTBALL_API_KEY ? 'football-data' : 'thesportsdb';
  })(),
  apiKey: process.env.FOOTBALL_API_KEY ?? '',
  cacheTtlSeconds: Number(process.env.CACHE_TTL_SECONDS ?? 60),
  // 선수 사진/키/몸무게/소개 보강용 (football-data.org 에는 없는 정보)
  // PHOTOS=free 면 구단·리그 공식 사진 대신 무료 라이선스 사진과 팀 색 유니폼 그림만 쓴다 (기본은 꺼짐)
  freePhotosOnly: process.env.PHOTOS === 'free',
  playerProfileSource: process.env.PLAYER_PROFILE_SOURCE ?? 'thesportsdb', // thesportsdb | none
  theSportsDbKey: process.env.THESPORTSDB_API_KEY || '123', // 123 = 공개 무료 키
  // 로그인 토큰(JWT) 서명 키. 노출되면 누구나 토큰을 위조할 수 있으니 절대 커밋 금지.
  jwtSecret: process.env.JWT_SECRET ?? '',
  jwtExpiresIn: process.env.JWT_EXPIRES_IN ?? '7d',
  db: {
    host: process.env.DB_HOST ?? 'localhost',
    port: Number(process.env.DB_PORT ?? 3306),
    user: process.env.DB_USER ?? 'root',
    password: process.env.DB_PASSWORD ?? '',
    database: process.env.DB_NAME ?? 'matchup',
    // MySQL 8 기본 인증(caching_sha2_password)을 TLS 없이 쓰려면 필요. 로컬 개발에서만 true.
    allowPublicKeyRetrieval: process.env.DB_ALLOW_PUBLIC_KEY_RETRIEVAL === 'true',
    // 온라인 DB 는 암호화된 연결만 쓴다. DB_SSL_CA: DB 회사가 주는 인증서(ca.pem) 내용
    ...(dbCertificate && { ssl: { ca: dbCertificate } }),
    ...dbFromUrl(),
    // 온라인 주소를 쓰면서 인증서가 없으면, 공개된 인증 기관으로 확인하는 암호화 연결 (이 컴퓨터의 DB 는 암호화 없이)
    ...(process.env.DB_URL && !dbCertificate && !['localhost', '127.0.0.1'].includes(dbFromUrl().host) && { ssl: {} }),
  },
};

if (config.jwtSecret.length < 32) {
  throw new Error(
    'JWT_SECRET 이 없거나 너무 짧습니다(32자 이상). server/.env 에 설정하세요.\n' +
    "생성: node -e \"console.log(require('crypto').randomBytes(48).toString('hex'))\"",
  );
}

// 지원 리그 목록. 리그를 늘릴 때는 여기와 앱의 lib/core/league.dart 에 추가.
const ALL_LEAGUES = [
  { code: 'PL', name: 'Premier League', country: 'England' },
  { code: 'CL', name: 'UEFA Champions League', country: 'Europe' },
  { code: 'PD', name: 'La Liga', country: 'Spain' },
  { code: 'BL1', name: 'Bundesliga', country: 'Germany' },
  { code: 'SA', name: 'Serie A', country: 'Italy' },
];
// 키 없이 쓰는 데이터(thesportsdb, mock)는 프리미어리그만 지원
export const BASE_LEAGUES = config.provider === 'football-data'
  ? ALL_LEAGUES
  : ALL_LEAGUES.filter((l) => l.code === 'PL');
// K리그는 공식 사이트에서 따로 받는다 (providers/kLeague.js)
export const LEAGUES = [...BASE_LEAGUES, { code: 'KL1', name: 'K League 1', country: 'South Korea' }];
