// DB 연결. 이 컴퓨터에서는 MySQL, 온라인에서는 무료로 쓸 수 있는 PostgreSQL (DB_URL 이 postgres:// 면)
// 어느 쪽이든 pool.query('... ?', [값]) → [rows] 로 똑같이 쓴다
import mysql from 'mysql2/promise';
import pg from 'pg';
import { config } from './config.js';

const { type, ...options } = config.db;
export const isPostgres = type === 'postgres';

function postgresPool() {
  const pgPool = new pg.Pool({
    host: options.host,
    port: options.port,
    user: options.user,
    password: options.password,
    database: options.database,
    ssl: options.ssl,
    max: 5,
    connectionTimeoutMillis: 10_000,
  });
  // 쉬고 있던 연결이 끊겨도 서버가 꺼지지 않게
  pgPool.on('error', (e) => console.warn('[DB]', e.message));
  return {
    async query(sql, params) {
      let n = 0;
      const { rows } = await pgPool.query(sql.replace(/\?/g, () => `$${++n}`), params);
      return [rows];
    },
    end: () => pgPool.end(),
  };
}

const base = isPostgres
  ? postgresPool()
  : mysql.createPool({ ...options, waitForConnections: true, connectionLimit: 10 });

export const pool = {
  async query(sql, params) {
    try {
      return await base.query(sql, params);
    } catch (e) {
      e.isDb = true; // 자세한 내용을 앱에 내보내지 않기 위한 표시 (index.js)
      e.isDuplicate = e.code === 'ER_DUP_ENTRY' || e.code === '23505';
      throw e;
    }
  },
  /** INSERT 하고 새로 생긴 번호를 돌려준다 */
  async insert(sql, params) {
    const [result] = await this.query(isPostgres ? `${sql} RETURNING id` : sql, params);
    return isPostgres ? result[0].id : result.insertId;
  },
  end: () => base.end(),
};
