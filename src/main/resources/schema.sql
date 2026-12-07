CREATE DATABASE IF NOT EXISTS ssafy_gear CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

USE ssafy_gear;

CREATE TABLE IF NOT EXISTS members (
 id BIGINT AUTO_INCREMENT PRIMARY KEY,
 email VARCHAR(254) NOT NULL UNIQUE,
 name VARCHAR(50) NOT NULL,
 region VARCHAR(50) NOT NULL DEFAULT '아직 정하지 않았어요',
 password_hash VARCHAR(512) NOT NULL,
 auth_version BIGINT NOT NULL DEFAULT 0
);

CREATE TABLE IF NOT EXISTS password_resets (
 token_hash CHAR(64) PRIMARY KEY,
 member_id BIGINT NOT NULL,
 expires_at TIMESTAMP NOT NULL,
 FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS qna_posts (
 id BIGINT AUTO_INCREMENT PRIMARY KEY,
 author_id BIGINT NOT NULL,
 title VARCHAR(120) NOT NULL,
 content TEXT NOT NULL,
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 FOREIGN KEY (author_id) REFERENCES members(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS qna_replies (
 id BIGINT AUTO_INCREMENT PRIMARY KEY,
 post_id BIGINT NOT NULL,
 author_id BIGINT NOT NULL,
 content TEXT NOT NULL,
 created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
 INDEX (post_id, id),
 FOREIGN KEY (post_id) REFERENCES qna_posts(id) ON DELETE CASCADE,
 FOREIGN KEY (author_id) REFERENCES members(id) ON DELETE CASCADE
);


CREATE TABLE marathons (
	id BIGINT AUTO_iNCREMENT PRIMARY KEY,
    external_id VARCHAR(50) NOT NULL UNIQUE,
	slug VARCHAR(255) NOT NULL UNIQUE,
    name VARCHAR(200) NOT NULL,
    description TEXT,
    type VARCHAR(50) NOT NULL DEFAULT 'ETC',
    scale INT,
    official_site VARCHAR(500),
    start_date DATE,
    end_date DATE,
    start_time TIME,
    end_time TIME,
    reg_start_date DATE,
    reg_end_date DATE,
    region VARCHAR(100),
    venue VARCHAR(150),
    address VARCHAR(255),
    latitude DECIMAL(10, 7),
    longitude DECIMAL(11, 7),
    extra_info JSON
);

CREATE TABLE marathon_courses (
id BIGINT AUTO_iNCREMENT PRIMARY KEY,
marathon_id BIGINT,
raw_name VARCHAR(200),
course_type ENUM("FULL", "HALF", "10K", "5K", "ETC") NOT NULL DEFAULT 'ETC',
price INT,
FOREIGN KEY (marathon_id) REFERENCES marathons(id) ON DELETE CASCADE
);