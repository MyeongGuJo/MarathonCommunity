package com.enjoytrip.web.config;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Statement;

import javax.sql.DataSource;

import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;

/** 기존에 생성된 board_posts에도 마라톤 참조 컬럼을 비파괴적으로 추가한다. */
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
