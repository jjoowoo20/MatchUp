import { Router } from 'express';
import { pool } from '../db.js';
import { requireUser } from '../middleware/auth.js';

export const favoritesRouter = Router();
favoritesRouter.use(requireUser);

const TYPES = ['team', 'player'];

// GET /api/favorites
favoritesRouter.get('/', async (req, res, next) => {
  try {
    const [rows] = await pool.query(
      `SELECT target_type AS type, target_id AS targetId, name, image_url AS imageUrl, created_at AS createdAt
         FROM favorites WHERE user_id = ? ORDER BY created_at DESC`,
      [req.userId],
    );
    res.json(rows);
  } catch (e) { next(e); }
});

// POST /api/favorites  { type: 'team' | 'player', targetId, name, imageUrl? }
favoritesRouter.post('/', async (req, res, next) => {
  try {
    const { type, targetId, name, imageUrl = null } = req.body ?? {};
    if (!TYPES.includes(type) || !targetId || !name) {
      return res.status(400).json({ error: 'type, targetId, name 이 필요합니다.' });
    }
    await pool.query(
      `INSERT INTO favorites (user_id, target_type, target_id, name, image_url)
       VALUES (?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE name = VALUES(name), image_url = VALUES(image_url)`,
      [req.userId, type, targetId, name, imageUrl],
    );
    res.status(201).json({ type, targetId, name, imageUrl });
  } catch (e) { next(e); }
});

// DELETE /api/favorites/team/57
favoritesRouter.delete('/:type/:targetId', async (req, res, next) => {
  try {
    await pool.query(
      'DELETE FROM favorites WHERE user_id = ? AND target_type = ? AND target_id = ?',
      [req.userId, req.params.type, req.params.targetId],
    );
    res.status(204).end();
  } catch (e) { next(e); }
});
