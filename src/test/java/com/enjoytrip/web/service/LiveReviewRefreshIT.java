package com.enjoytrip.web.service;

import com.enjoytrip.web.config.BoardSchemaMigration;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfSystemProperty;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import static org.assertj.core.api.Assertions.assertThat;

@EnabledIfSystemProperty(named = "liveReviewWrites", matches = "true")
@SpringBootTest(properties = {"spring.sql.init.mode=never", "reviews.backfill=off",
    "spring.ai.retry.max-attempts=1", "logging.level.root=WARN"})
class LiveReviewRefreshIT {
    @MockitoBean BoardSchemaMigration migration;
    @Autowired MarathonChatService chat;
    @Autowired MarathonReviewSummaryService summaries;
    @Autowired ReviewSummaryRefresh refresh;
    @Autowired JdbcTemplate db;

    @Test void compare() throws java.io.IOException {
        var result = chat.answer("경주 벚꽃 마라톤과 대한경제 마라톤 비교해줘");
        java.nio.file.Files.writeString(java.nio.file.Path.of("target/live-comparison.json"),
            new tools.jackson.databind.ObjectMapper().writeValueAsString(result));
        assertThat(result.reviewCards()).extracting(c -> c.marathon().getMarathonId()).containsExactly(568L, 249L);
        assertThat(result.reviewCards().getFirst().reviewSource().marathonId()).isEqualTo(248L);
        assertThat(result.reviewCards()).extracting(c -> c.reviews().reviewCount()).containsExactly(16, 9);
        assertThat(result.answer()).contains("2026", "2027");
    }

    @Test void instant() {
        var result = chat.answer("서울에서 하프 코스가 있고 참가 후기가 좋은 대회를 추천해줘");
        System.out.println("LIVE AI " + result.answer());
        assertThat(result.reviewRecommendations()).anyMatch(p -> p.marathonId() == 530
            && p.sourceId() == 560 && p.sourceYear() == 2026 && p.reviewCount() == 6);
        var query = "SELECT generated_at FROM marathon_review_summaries WHERE marathon_id=560";
        var timestamp = db.queryForObject(query, java.sql.Timestamp.class);
        assertThat(summaries.summarizeReviews(560).reviewCount()).isEqualTo(6);
        assertThat(db.queryForObject(query, java.sql.Timestamp.class)).isEqualTo(timestamp);
    }

    @Test void upcoming() {
        int ready = refresh.backfill(false);
        System.out.println("LIVE ready " + ready);
        assertThat(ready).isPositive();
    }
}
