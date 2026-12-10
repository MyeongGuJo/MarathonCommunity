-- Marathoner initial schema for MySQL 8.0.16+.
-- Select an empty database before executing this script.

CREATE TABLE members (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    email VARCHAR(254) NOT NULL UNIQUE,
    name VARCHAR(50) NOT NULL,
    region VARCHAR(50) NOT NULL DEFAULT '아직 정하지 않았어요',
    password_hash VARCHAR(512) NOT NULL,
    auth_version BIGINT NOT NULL DEFAULT 0,
    role ENUM('MEMBER', 'ADMIN') NOT NULL DEFAULT 'MEMBER'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE password_resets (
    token_hash CHAR(64) PRIMARY KEY,
    member_id BIGINT NOT NULL,
    expires_at TIMESTAMP NOT NULL,
    CONSTRAINT fk_password_resets_member
        FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE marathons (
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
    last_synced_at TIMESTAMP NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE marathon_courses (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    marathon_id BIGINT NOT NULL,
    raw_name VARCHAR(200),
    course_type ENUM('FULL', 'HALF', '10K', '5K', 'ETC') NOT NULL DEFAULT 'ETC',
    price INT,
    CONSTRAINT fk_marathon_courses_marathon
        FOREIGN KEY (marathon_id) REFERENCES marathons(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE board_posts (
    post_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    member_id BIGINT NULL,
    marathon_id BIGINT NULL,
    marathon_course_id BIGINT NULL,
    author_name VARCHAR(50) NOT NULL,
    region VARCHAR(20) NOT NULL,
    title VARCHAR(100) NOT NULL,
    content MEDIUMTEXT NOT NULL,
    view_count INT NOT NULL DEFAULT 0,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    INDEX idx_board_posts_region_created (region, created_at, post_id),
    INDEX idx_board_posts_member (member_id),
    INDEX idx_board_posts_marathon (marathon_id),
    INDEX idx_board_posts_race_created (marathon_id, created_at, post_id),
    CONSTRAINT fk_board_posts_member
        FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE SET NULL,
    CONSTRAINT fk_board_posts_marathon
        FOREIGN KEY (marathon_id) REFERENCES marathons(id) ON DELETE SET NULL,
    CONSTRAINT fk_board_posts_course
        FOREIGN KEY (marathon_course_id) REFERENCES marathon_courses(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE qna_posts (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    author_id BIGINT NOT NULL,
    title VARCHAR(120) NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_qna_posts_author
        FOREIGN KEY (author_id) REFERENCES members(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE qna_replies (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    post_id BIGINT NOT NULL,
    author_id BIGINT NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_qna_replies_post (post_id, id),
    CONSTRAINT fk_qna_replies_post
        FOREIGN KEY (post_id) REFERENCES qna_posts(id) ON DELETE CASCADE,
    CONSTRAINT fk_qna_replies_author
        FOREIGN KEY (author_id) REFERENCES members(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE marathon_course_routes (
    course_id BIGINT PRIMARY KEY,
    distance_meters INT UNSIGNED NULL,
    elevation_gain_meters INT UNSIGNED NULL,
    cutoff_minutes SMALLINT UNSIGNED NULL,
    route_geojson JSON NULL,
    route_points JSON NULL,
    source_url VARCHAR(500) NULL,
    source_note VARCHAR(500) NULL,
    course_data_status ENUM('VERIFIED', 'UNAVAILABLE') NOT NULL DEFAULT 'UNAVAILABLE',
    CONSTRAINT fk_course_routes_course
        FOREIGN KEY (course_id) REFERENCES marathon_courses(id) ON DELETE CASCADE,
    CONSTRAINT chk_course_route_availability
        CHECK ((course_data_status = 'VERIFIED' AND route_geojson IS NOT NULL)
            OR (course_data_status = 'UNAVAILABLE' AND route_geojson IS NULL))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE marathon_participation_verifications (
    verification_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    member_id BIGINT NOT NULL,
    marathon_id BIGINT NOT NULL,
    proof_object_key VARCHAR(512) NOT NULL,
    status ENUM('PENDING', 'VERIFIED', 'REJECTED') NOT NULL DEFAULT 'PENDING',
    submitted_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    decided_at TIMESTAMP NULL DEFAULT NULL,
    UNIQUE KEY uq_participation_member_race (member_id, marathon_id),
    INDEX idx_participation_race_status (marathon_id, status),
    CONSTRAINT fk_participation_member
        FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE,
    CONSTRAINT fk_participation_marathon
        FOREIGN KEY (marathon_id) REFERENCES marathons(id) ON DELETE CASCADE,
    CONSTRAINT chk_participation_decision
        CHECK ((status = 'PENDING' AND decided_at IS NULL)
            OR (status <> 'PENDING' AND decided_at IS NOT NULL))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE board_comments (
    comment_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    post_id BIGINT NOT NULL,
    parent_comment_id BIGINT NULL,
    member_id BIGINT NULL,
    author_name VARCHAR(50) NOT NULL,
    content VARCHAR(2000) NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL DEFAULT NULL,
    UNIQUE KEY uq_board_comment_post (post_id, comment_id),
    INDEX idx_board_comment_tree (post_id, parent_comment_id, created_at, comment_id),
    CONSTRAINT fk_board_comment_post
        FOREIGN KEY (post_id) REFERENCES board_posts(post_id) ON DELETE CASCADE,
    CONSTRAINT fk_board_comment_parent
        FOREIGN KEY (post_id, parent_comment_id) REFERENCES board_comments(post_id, comment_id)
        ON DELETE CASCADE,
    CONSTRAINT fk_board_comment_member
        FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE marathon_favorites (
    member_id BIGINT NOT NULL,
    marathon_id BIGINT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (member_id, marathon_id),
    INDEX idx_favorite_member_created (member_id, created_at, marathon_id),
    CONSTRAINT fk_favorite_member
        FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE,
    CONSTRAINT fk_favorite_marathon
        FOREIGN KEY (marathon_id) REFERENCES marathons(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE marathon_ai_conversations (
    conversation_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    member_id BIGINT NOT NULL,
    client_import_id CHAR(36) CHARACTER SET ascii COLLATE ascii_bin NULL,
    import_payload_hash CHAR(64) CHARACTER SET ascii COLLATE ascii_bin NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
    deleted_at TIMESTAMP NULL DEFAULT NULL,
    UNIQUE KEY uq_ai_conversation_import (member_id, client_import_id),
    INDEX idx_ai_conversation_member_updated (member_id, deleted_at, updated_at, conversation_id),
    CONSTRAINT fk_ai_conversation_member
        FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE,
    CONSTRAINT chk_ai_import_metadata
        CHECK ((client_import_id IS NULL AND import_payload_hash IS NULL)
            OR (client_import_id IS NOT NULL AND import_payload_hash IS NOT NULL))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE marathon_ai_messages (
    message_id BIGINT AUTO_INCREMENT PRIMARY KEY,
    conversation_id BIGINT NOT NULL,
    message_role ENUM('USER', 'ASSISTANT') NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    INDEX idx_ai_message_conversation (conversation_id, message_id),
    CONSTRAINT fk_ai_message_conversation
        FOREIGN KEY (conversation_id) REFERENCES marathon_ai_conversations(conversation_id)
        ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
