-- MatchUp DB 스키마 (온라인용 PostgreSQL). 내용은 schema.sql 과 같다. npm run db:init 이 실행한다

CREATE TABLE IF NOT EXISTS users (
  id            INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  email         VARCHAR(255) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  nickname      VARCHAR(50)  NOT NULL,
  created_at    TIMESTAMPTZ  NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS favorites (
  id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id     INTEGER      NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  target_type VARCHAR(10)  NOT NULL CHECK (target_type IN ('team', 'player')),
  target_id   INTEGER      NOT NULL,
  name        VARCHAR(100) NOT NULL,
  image_url   VARCHAR(500),
  created_at  TIMESTAMPTZ  NOT NULL DEFAULT now(),
  UNIQUE (user_id, target_type, target_id)
);
