package com.enjoytrip.web.repository;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Properties;

import org.apache.ibatis.builder.xml.XMLMapperBuilder;
import org.apache.ibatis.datasource.unpooled.UnpooledDataSource;
import org.apache.ibatis.mapping.Environment;
import org.apache.ibatis.session.Configuration;
import org.apache.ibatis.session.SqlSessionFactoryBuilder;
import org.apache.ibatis.transaction.jdbc.JdbcTransactionFactory;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;

import com.enjoytrip.web.dao.BoardDao;
import com.enjoytrip.web.dao.MarathonDao;
import com.enjoytrip.web.model.BoardPost;
import com.enjoytrip.web.model.ReviewRating;

import static org.assertj.core.api.Assertions.assertThat;

// Only run on a disposable, fixture-loaded MySQL instance bound to loopback.
@EnabledIfEnvironmentVariable(named = "REVIEW_TEST_PORT", matches = "[0-9]{4,5}")
class ReviewMapperIntegrationTest {
    @Test
    void savesRatingsAndAggregatesOnlyTheLinkedEdition() throws Exception {
        Properties props = new Properties();
        props.setProperty("user", "root");
        props.setProperty("password", System.getenv("MYSQL_PWD"));
        var data = new UnpooledDataSource("com.mysql.cj.jdbc.Driver",
                "jdbc:mysql://127.0.0.1:" + System.getenv("REVIEW_TEST_PORT") + "/ssafy_gear", props);
        var config = new Configuration(new Environment("test", new JdbcTransactionFactory(), data));
        config.setMapUnderscoreToCamelCase(true);
        for (String name : new String[]{"BoardMapper", "MarathonMapper"}) {
            Path path = Path.of("src/main/resources/mappers/" + name + ".xml");
            try (var input = Files.newInputStream(path)) {
                new XMLMapperBuilder(input, config, name, config.getSqlFragments()).parse();
            }
        }
        try (var session = new SqlSessionFactoryBuilder().build(config).openSession(false)) {
            BoardDao board = session.getMapper(BoardDao.class);
            MarathonDao races = session.getMapper(MarathonDao.class);
            BoardPost post = new BoardPost();
            post.setMarathonId(257L);
            post.setRegion("충북");
            post.setAuthorName("tester");
            post.setTitle("review");
            post.setContent("course");
            board.insert(post);
            assertThat(board.findById(post.getPostId()).getRating()).isNull();
            board.insert(post);
            var rating = new ReviewRating("10K", 5, 4, 3, "water");
            board.saveRating(post.getPostId(), rating);
            assertThat(board.findById(post.getPostId()).getRating()).isEqualTo(rating);
            var detail = new MarathonRepositoryImpl(races).findDetailById(535);
            assertThat(detail.getReviewStats()).isEmpty();
            assertThat(detail.getPreviousReviewStats()).hasSize(2);
            var all = detail.getPreviousReviewStats().stream().filter(r -> "ALL".equals(r.courseType())).findFirst().orElseThrow();
            assertThat(all.reviewCount()).isEqualTo(2);
            assertThat(all.ratingCount()).isOne();
            assertThat(all.beginner()).isEqualByComparingTo("5");
            assertThat(all.tip()).isEqualTo("water");
            assertThat(races.findOptions().stream().filter(r -> r.getMarathonId() == 535L)
                    .findFirst().orElseThrow().getPreviousYearRating()).isEqualTo(4.0);
            board.saveRating(post.getPostId(), new ReviewRating(null, 1, 2, 3, null));
            assertThat(races.findReviewStats(257)).hasSize(1);
            board.deleteRating(post.getPostId());
            assertThat(races.findReviewStats(257).getFirst().ratingCount()).isZero();
            session.rollback();
        }
    }
}
