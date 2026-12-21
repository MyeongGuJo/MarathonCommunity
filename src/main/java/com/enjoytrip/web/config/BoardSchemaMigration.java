package com.enjoytrip.web.config;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Statement;

import javax.sql.DataSource;

import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;

/** 기존 게시글과 댓글 테이블을 현재 스키마에 맞춘다. */
@Component
public class BoardSchemaMigration implements ApplicationRunner {

    private final DataSource dataSource;

    public BoardSchemaMigration(DataSource dataSource) {
        this.dataSource = dataSource;
    }

    @Override
    public void run(ApplicationArguments args) throws Exception {
        try (Connection connection = dataSource.getConnection()) {
            if (!columnExists(connection)) {
                try (Statement statement = connection.createStatement()) {
                    statement.executeUpdate(
                        "ALTER TABLE board_posts ADD COLUMN marathon_id BIGINT NULL AFTER member_id"
                    );
                }
            }

            if (!indexExists(connection)) {
                try (Statement statement = connection.createStatement()) {
                    statement.executeUpdate(
                        "CREATE INDEX idx_board_posts_marathon ON board_posts (marathon_id)"
                    );
                }
            }
            migrateCommentLength(connection);
        }
    }

    private void migrateCommentLength(Connection connection) throws java.sql.SQLException {
        String oldColumn = """
            SELECT 1 FROM information_schema.COLUMNS
            WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'board_comments'
              AND COLUMN_NAME = 'content' AND DATA_TYPE = 'varchar'
              AND CHARACTER_MAXIMUM_LENGTH = 2000
            """;
        try (Statement statement = connection.createStatement()) {
            try (ResultSet column = statement.executeQuery(oldColumn)) {
                if (!column.next()) return;
            }
            try (ResultSet oversized = statement.executeQuery(
                    "SELECT 1 FROM board_comments WHERE CHAR_LENGTH(content) > 500 LIMIT 1")) {
                if (oversized.next()) {
                    System.getLogger(BoardSchemaMigration.class.getName()).log(System.Logger.Level.WARNING,
                            "500자를 초과하는 댓글이 있어 board_comments.content 길이 변경을 건너뜁니다.");
                    return;
                }
            }
            statement.executeUpdate("ALTER TABLE board_comments MODIFY COLUMN content VARCHAR(500) NOT NULL");
        }
    }

    private boolean columnExists(Connection connection) throws Exception {
        String sql = """
            SELECT COUNT(*)
            FROM information_schema.COLUMNS
            WHERE TABLE_SCHEMA = DATABASE()
              AND TABLE_NAME = 'board_posts'
              AND COLUMN_NAME = 'marathon_id'
            """;
        try (PreparedStatement statement = connection.prepareStatement(sql);
             ResultSet result = statement.executeQuery()) {
            result.next();
            return result.getInt(1) > 0;
        }
    }

    private boolean indexExists(Connection connection) throws Exception {
        String sql = """
            SELECT COUNT(*)
            FROM information_schema.STATISTICS
            WHERE TABLE_SCHEMA = DATABASE()
              AND TABLE_NAME = 'board_posts'
              AND INDEX_NAME = 'idx_board_posts_marathon'
            """;
        try (PreparedStatement statement = connection.prepareStatement(sql);
             ResultSet result = statement.executeQuery()) {
            result.next();
            return result.getInt(1) > 0;
        }
    }
}
