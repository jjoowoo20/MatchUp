// DB 와 테이블 생성: npm run db:init
// .env 의 DB 설정을 사용하고, db/schema.sql (PostgreSQL 이면 schema.pg.sql) 을 실행한다. 여러 번 실행해도 안전(IF NOT EXISTS).
import { readFile } from 'node:fs/promises';
import mysql from 'mysql2/promise';
import { config } from '../src/config.js';

const read = (name) => readFile(new URL(`../db/${name}`, import.meta.url), 'utf8');
const { type, database, ...server } = config.db;

if (type === 'postgres') {
  const { pool } = await import('../src/db.js');
  try {
    await pool.query(await read('schema.pg.sql'));
    const [tables] = await pool.query("SELECT table_name FROM information_schema.tables WHERE table_schema = 'public' ORDER BY 1");
    console.log('DB 준비 완료 (PostgreSQL):', tables.map((t) => t.table_name).join(', '));
  } finally {
    await pool.end();
  }
} else {
  // DB 는 schema.sql 이 만든다
  const conn = await mysql.createConnection({ ...server, multipleStatements: true });
  try {
    await conn.query(await read('schema.sql'));
    const [tables] = await conn.query('SHOW TABLES FROM matchup');
    console.log('DB 준비 완료:', tables.map((t) => Object.values(t)[0]).join(', '));
  } finally {
    await conn.end();
  }
}
