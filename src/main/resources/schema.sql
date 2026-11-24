CREATE DATABASE IF NOT EXISTS ssafy_gear CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

USE ssafy_gear;

DROP TABLE IF EXISTS password_resets;
DROP TABLE IF EXISTS members;

CREATE TABLE members (
 id BIGINT AUTO_INCREMENT PRIMARY KEY,
 email VARCHAR(254) NOT NULL UNIQUE,
 name VARCHAR(50) NOT NULL,
 region VARCHAR(50) NOT NULL DEFAULT '아직 정하지 않았어요',
 password_hash VARCHAR(512) NOT NULL,
 auth_version BIGINT NOT NULL DEFAULT 0
);

CREATE TABLE password_resets (
 token_hash CHAR(64) PRIMARY KEY,
 member_id BIGINT NOT NULL,
 expires_at TIMESTAMP NOT NULL,
 FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE
);
