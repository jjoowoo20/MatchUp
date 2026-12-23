import { Router } from 'express';
import bcrypt from 'bcryptjs';
import { pool } from '../db.js';
import { requireUser, signToken } from '../middleware/auth.js';
import { throttle } from '../middleware/throttle.js';

export const authRouter = Router();

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const toUser = (row) => ({ id: row.id, email: row.email, nickname: row.nickname });

// 실패 시 이메일/비밀번호 중 무엇이 틀렸는지 알려주지 않는다 (가입 여부 노출 방지)
const LOGIN_FAILED = '이메일 또는 비밀번호가 올바르지 않습니다.';

// POST /api/auth/register  { email, password, nickname }
authRouter.post('/register', throttle({ max: 10, minutes: 60 }), async (req, res, next) => {
  try {
    const email = String(req.body?.email ?? '').trim().toLowerCase();
    const password = String(req.body?.password ?? '');
    const nickname = String(req.body?.nickname ?? '').trim();

    if (!EMAIL_RE.test(email) || email.length > 255) return res.status(400).json({ error: '이메일 형식이 올바르지 않습니다.' });
    if (password.length < 8 || password.length > 72) return res.status(400).json({ error: '비밀번호는 8~72자로 입력하세요.' });
    if (nickname.length < 2 || nickname.length > 20) return res.status(400).json({ error: '닉네임은 2~20자로 입력하세요.' });

    const hash = await bcrypt.hash(password, 10);
    try {
      const [result] = await pool.query(
        'INSERT INTO users (email, password_hash, nickname) VALUES (?, ?, ?)',
        [email, hash, nickname],
      );
      const user = { id: result.insertId, email, nickname };
      res.status(201).json({ token: signToken(user.id), user });
    } catch (e) {
      if (e.code === 'ER_DUP_ENTRY') return res.status(409).json({ error: '이미 가입된 이메일입니다.' });
      throw e;
    }
  } catch (e) { next(e); }
});

// POST /api/auth/login  { email, password }
authRouter.post('/login', throttle({ max: 20, minutes: 10 }), async (req, res, next) => {
  try {
    const email = String(req.body?.email ?? '').trim().toLowerCase();
    const password = String(req.body?.password ?? '');
    const [rows] = await pool.query('SELECT id, email, nickname, password_hash FROM users WHERE email = ?', [email]);
    const row = rows[0];
    if (!row || !(await bcrypt.compare(password, row.password_hash))) {
      return res.status(401).json({ error: LOGIN_FAILED });
    }
    res.json({ token: signToken(row.id), user: toUser(row) });
  } catch (e) { next(e); }
});

// GET /api/auth/me  (앱 시작 시 저장된 토큰이 아직 유효한지 확인)
authRouter.get('/me', requireUser, async (req, res, next) => {
  try {
    const [rows] = await pool.query('SELECT id, email, nickname FROM users WHERE id = ?', [req.userId]);
    if (!rows[0]) return res.status(401).json({ error: '사용자를 찾을 수 없습니다.' });
    res.json(toUser(rows[0]));
  } catch (e) { next(e); }
});
