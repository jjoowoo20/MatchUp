// 같은 사람이 짧은 시간에 너무 많이 요청하면 막는다 (비밀번호 마구 넣어 보기 방지)
const isLocal = (ip) => ip === '127.0.0.1' || ip === '::1' || ip === '::ffff:127.0.0.1';

// 공유 링크(Cloudflare 터널)나 온라인 서버(Render)로 온 요청은 모두 중간 서버에서 온 것처럼 보인다.
// 그때만 중간 서버가 적어 준 주소를 믿는다
const behindProxy = (req) => Boolean(process.env.RENDER) || isLocal(req.socket.remoteAddress);
const addressOf = (req) => (behindProxy(req) && req.get('cf-connecting-ip')) || req.socket.remoteAddress;

export function throttle({ max, minutes }) {
  const seen = new Map(); // 주소 → { count, until }
  return (req, res, next) => {
    const now = Date.now();
    if (seen.size > 5000) for (const [k, v] of seen) if (v.until < now) seen.delete(k);
    const key = addressOf(req);
    let row = seen.get(key);
    if (!row || row.until < now) seen.set(key, row = { count: 0, until: now + minutes * 60_000 });
    if (++row.count > max) {
      res.set('Retry-After', String(Math.ceil((row.until - now) / 1000)));
      return res.status(429).json({ error: '잠시 후 다시 시도하세요.' });
    }
    next();
  };
}
