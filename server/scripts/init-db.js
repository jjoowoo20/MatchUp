// DB 와 테이블 생성: npm run db:init
// .env 의 DB 설정을 사용하고, db/schema.sql 을 실행한다. 여러 번 실행해도 안전(IF NOT EXISTS).
import { readFile } from 'node:fs/promises';
import mysql from 'mysql2/promise';
import 'dotenv/config';

const sql = await readFile(new URL('../db/schema.sql', import.meta.url), 'utf8');
const conn = await mysql.createConnection({
  host: process.env.DB_HOST ?? 'localhost',
  port: Number(process.env.DB_PORT ?? 3306),
  user: process.env.DB_USER ?? 'root',
  password: process.env.DB_PASSWORD ?? '',
  allowPublicKeyRetrieval: process.env.DB_ALLOW_PUBLIC_KEY_RETRIEVAL === 'true',
  multipleStatements: true,
});
try {
  await conn.query(sql);
  const [tables] = await conn.query('SHOW TABLES FROM matchup');
  console.log('DB 준비 완료:', tables.map((t) => Object.values(t)[0]).join(', '));
} finally {
  await conn.end();
}
