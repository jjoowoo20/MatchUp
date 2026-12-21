-- MatchUp DB 스키마
-- 실행: mysql -u root -p < db/schema.sql
-- 경기/순위 같은 축구 데이터는 API에서 받아오므로 DB에는 "사용자 데이터"만 저장한다.

CREATE DATABASE IF NOT EXISTS matchup DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE matchup;

CREATE TABLE IF NOT EXISTS users (
  id            INT AUTO_INCREMENT PRIMARY KEY,
  email         VARCHAR(255) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  nickname      VARCHAR(50)  NOT NULL,
  created_at    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 구단/선수 즐겨찾기를 한 테이블에서 관리 (target_type 으로 구분)
-- name, image_url 은 목록 화면에서 API 재호출 없이 바로 보여주기 위한 사본
CREATE TABLE IF NOT EXISTS favorites (
  id          INT AUTO_INCREMENT PRIMARY KEY,
  user_id     INT          NOT NULL,
  target_type ENUM('team', 'player') NOT NULL,
  target_id   INT          NOT NULL,
  name        VARCHAR(100) NOT NULL,
  image_url   VARCHAR(500) NULL,
  created_at  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_user_target (user_id, target_type, target_id),
  CONSTRAINT fk_fav_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
