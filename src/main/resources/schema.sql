-- 개발 DB 초기화 스크립트
-- 기존 회원 데이터 보호를 위해 DROP TABLE 구문을 사용하지 않는다.

CREATE DATABASE IF NOT EXISTS ssafy_gear
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE ssafy_gear;

CREATE TABLE IF NOT EXISTS members (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    email VARCHAR(254) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL,
    region VARCHAR(50) NOT NULL DEFAULT '아직 정하지 않았어요',
    password_hash VARCHAR(512) NOT NULL,
    auth_version BIGINT NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS running_preferences (
    member_id BIGINT PRIMARY KEY,
    experience VARCHAR(20),
    course_type VARCHAR(10),
    preferred_region VARCHAR(12),
    goal VARCHAR(20),
    beginner BOOLEAN NOT NULL DEFAULT FALSE,
    personal_best BOOLEAN NOT NULL DEFAULT FALSE,
    scenery BOOLEAN NOT NULL DEFAULT FALSE,
    FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS password_resets (
    token_hash CHAR(64) PRIMARY KEY,
    member_id BIGINT NOT NULL,
    expires_at TIMESTAMP NOT NULL,
    CONSTRAINT fk_password_resets_member
        FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS board_posts (
    post_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    member_id BIGINT NULL,
    -- 선택적 마라톤 참조 ID. 서버 서비스 계층에서 실제 대회 존재 여부를 검증한다.
    marathon_id BIGINT NULL,
    author_name VARCHAR(50) NOT NULL,
    region VARCHAR(20) NULL,
    title VARCHAR(100) NOT NULL,
    content MEDIUMTEXT NOT NULL,
    view_count INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_board_posts_region_created (region, created_at, post_id),
    INDEX idx_board_posts_member (member_id),
    INDEX idx_board_posts_marathon (marathon_id),
    CONSTRAINT fk_board_posts_member
        FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
USE ssafy_gear;

CREATE TABLE IF NOT EXISTS board_comments(
    comment_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    post_id BIGINT NOT NULL,
    parent_comment_id BIGINT NULL,
    member_id BIGINT NULL,
    author_name VARCHAR(50) NOT NULL,
    content VARCHAR(500) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL,
    
	UNIQUE KEY uk_board_comments_post_comment (post_id, comment_id),
    
    INDEX idx_board_comments_post_parent_created (post_id, parent_comment_id, created_at, comment_id),
    
    CONSTRAINT fk_board_comments_post
        FOREIGN KEY (post_id) REFERENCES board_posts(post_id) ON DELETE CASCADE,
    CONSTRAINT fk_board_comments_parent_comment
        FOREIGN KEY (post_id, parent_comment_id) REFERENCES board_comments(post_id, comment_id) ON DELETE CASCADE,
    CONSTRAINT fk_board_comments_member
		FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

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


CREATE TABLE IF NOT EXISTS marathons (
	id BIGINT AUTO_INCREMENT PRIMARY KEY,
    external_id VARCHAR(255) NOT NULL UNIQUE,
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
    extra_info JSON,
    status_override ENUM('NORMAL','SOLD_OUT','CANCELLED','POSTPONED') NOT NULL DEFAULT 'NORMAL'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Upgrade existing MySQL 8 databases without resetting manual overrides on restart.
SET @status_ddl = IF(EXISTS(
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = DATABASE() AND table_name = 'marathons' AND column_name = 'status_override'
), 'DO 0', 'ALTER TABLE marathons ADD COLUMN status_override ENUM(''NORMAL'',''SOLD_OUT'',''CANCELLED'',''POSTPONED'') NOT NULL DEFAULT ''NORMAL''');
PREPARE status_upgrade FROM @status_ddl;
EXECUTE status_upgrade;
DEALLOCATE PREPARE status_upgrade;

UPDATE marathons
SET status_override = CASE
        WHEN status_override <> 'NORMAL' THEN status_override
        WHEN JSON_UNQUOTE(JSON_EXTRACT(extra_info, '$.cancelled')) = 'true' THEN 'CANCELLED'
        WHEN JSON_UNQUOTE(JSON_EXTRACT(extra_info, '$.soldOut')) = 'true' THEN 'SOLD_OUT'
        ELSE 'NORMAL'
    END,
    extra_info = JSON_REMOVE(extra_info, '$.cancelled', '$.soldOut')
WHERE JSON_CONTAINS_PATH(extra_info, 'one', '$.cancelled', '$.soldOut');

CREATE TABLE IF NOT EXISTS marathon_review_summaries (
    marathon_id BIGINT PRIMARY KEY,
    review_hash CHAR(64) CHARACTER SET ascii NOT NULL,
    response_json JSON NOT NULL,
    generated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    FOREIGN KEY (marathon_id) REFERENCES marathons(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS marathon_courses (
id BIGINT AUTO_INCREMENT PRIMARY KEY,
marathon_id BIGINT,
raw_name VARCHAR(200),
course_type ENUM('FULL', 'HALF', '10K', '5K', 'ETC') NOT NULL DEFAULT 'ETC',
price INT,
FOREIGN KEY (marathon_id) REFERENCES marathons(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 시리즈에 연결하지 않은 대회는 기존 marathons 행만 유지한다.
CREATE TABLE IF NOT EXISTS marathon_series (
    series_id VARCHAR(100) PRIMARY KEY,
    name VARCHAR(200) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS marathon_editions (
    marathon_id BIGINT PRIMARY KEY,
    series_id VARCHAR(100) NOT NULL,
    edition_year SMALLINT NOT NULL,
    CONSTRAINT chk_edition_year CHECK (edition_year BETWEEN 1900 AND 9999),
    UNIQUE KEY uk_series_year (series_id, edition_year),
    FOREIGN KEY (series_id) REFERENCES marathon_series(series_id),
    FOREIGN KEY (marathon_id) REFERENCES marathons(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- 평점이 없는 기존 후기와 자유 글은 별도 행을 생성하지 않는다.
CREATE TABLE IF NOT EXISTS marathon_review_ratings (
    post_id BIGINT PRIMARY KEY,
    course_type ENUM('FULL','HALF','10K','5K','ETC'),
    beginner TINYINT NOT NULL CHECK (beginner BETWEEN 1 AND 5),
    personal_best TINYINT NOT NULL CHECK (personal_best BETWEEN 1 AND 5),
    scenery TINYINT NOT NULL CHECK (scenery BETWEEN 1 AND 5),
    tip VARCHAR(150),
    FOREIGN KEY (post_id) REFERENCES board_posts(post_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE IF NOT EXISTS ai_chat_room (
    id CHAR(36) PRIMARY KEY,
    member_id BIGINT NOT NULL,
    title VARCHAR(80) NOT NULL,
    context_json LONGTEXT NOT NULL,
    response_json LONGTEXT NOT NULL,
    updated_at TIMESTAMP(6) NOT NULL DEFAULT CURRENT_TIMESTAMP(6),
    INDEX (member_id, updated_at),
    FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS ai_chat_turn (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    room_id CHAR(36) NOT NULL,
    question TEXT NOT NULL,
    answer LONGTEXT NOT NULL,
    INDEX (room_id, id),
    FOREIGN KEY (room_id) REFERENCES ai_chat_room(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

CREATE TABLE IF NOT EXISTS marathon_verifications (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    member_id BIGINT NOT NULL,
    marathon_id BIGINT NOT NULL,
    course_type VARCHAR(20) NULL,
    finish_time VARCHAR(20) NULL,
    bib_number_hash CHAR(64) CHARACTER SET ascii NULL,
    image_hash CHAR(64) CHARACTER SET ascii NOT NULL,
    verified_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY uk_marathon_verifications_member_marathon (member_id, marathon_id),
    UNIQUE KEY uk_marathon_verifications_marathon_bib (marathon_id, bib_number_hash),
    UNIQUE KEY uk_marathon_verifications_image_hash (image_hash),
    INDEX idx_marathon_verifications_member (member_id, verified_at),
    CONSTRAINT fk_marathon_verifications_member
        FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE,
    CONSTRAINT fk_marathon_verifications_marathon
        FOREIGN KEY (marathon_id) REFERENCES marathons(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
