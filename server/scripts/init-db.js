// DB 와 테이블 생성: npm run db:init
// .env 의 DB 설정을 사용하고, db/schema.sql 을 실행한다. 여러 번 실행해도 안전(IF NOT EXISTS).
import { readFile } from 'node:fs/promises';
import mysql from 'mysql2/promise';
import { config } from '../src/config.js';

const sql = await readFile(new URL('../db/schema.sql', import.meta.url), 'utf8');
const { database, ...server } = config.db; // DB 는 아래 schema.sql 이 만든다
const conn = await mysql.createConnection({ ...server, multipleStatements: true });
try {
  await conn.query(sql);
  const [tables] = await conn.query('SHOW TABLES FROM matchup');
  console.log('DB 준비 완료:', tables.map((t) => Object.values(t)[0]).join(', '));
} finally {
  await conn.end();
}
