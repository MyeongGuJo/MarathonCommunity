package com.enjoytrip.web.config;

import java.sql.Connection;
import java.sql.Statement;

import javax.sql.DataSource;

import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;

/**
 * 운영 환경(SPRING_SQL_INIT_MODE=never)에서도 재배포 시
 * marathon_verifications 테이블이 자동 생성되도록 보장한다.
 */
@Component
public class MarathonVerificationSchemaMigration implements ApplicationRunner {

    private static final String CREATE_TABLE_SQL = """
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
        ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
        """;

    private final DataSource dataSource;

    public MarathonVerificationSchemaMigration(DataSource dataSource) {
        this.dataSource = dataSource;
    }

    @Override
    public void run(ApplicationArguments args) throws Exception {
        try (Connection connection = dataSource.getConnection();
             Statement statement = connection.createStatement()) {
            statement.executeUpdate(CREATE_TABLE_SQL);
        }
    }
}
