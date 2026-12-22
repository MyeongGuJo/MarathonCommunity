package com.enjoytrip.web.service;

import com.enjoytrip.web.config.BoardSchemaMigration;
import com.enjoytrip.web.model.*;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfSystemProperty;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.jdbc.core.JdbcTemplate;
import static org.assertj.core.api.Assertions.assertThat;

@EnabledIfSystemProperty(named = "liveRecommendations", matches = "true")
@SpringBootTest(properties = {"spring.sql.init.mode=never", "spring.datasource.hikari.read-only=true",
    "spring.ai.retry.max-attempts=1", "logging.level.root=ERROR"})
class LiveRecommendationIT {
    @MockitoBean BoardSchemaMigration migration;
    @Autowired MarathonChatService chat;
    @Autowired JdbcTemplate db;

    private void check(long id, String name, MarathonStatus status) {
        var row = db.queryForMap("""
            SELECT name, start_date, reg_start_date, reg_end_date FROM marathons WHERE id=?
            AND start_date > ? AND status_override='NORMAL' AND (reg_end_date IS NULL OR reg_end_date >= ?)
            """, id, MarathonSchedule.today(), MarathonSchedule.today());
        System.out.println("LIVE " + id + " " + status + " " + row);
        assertThat(row.get("name")).isEqualTo(name);
    }

    private void verifyAnswer(MarathonChatResponse result) {
        System.out.println("LIVE AI " + result.answer());
        assertThat(result.answer()).isNotBlank().doesNotContain("AI 설명을 불러오지 못해");
        assertThat(result.recommendations()).isNotEmpty().allMatch(RunnerRecommendations::eligible);
        for (var race : result.recommendations()) {
            check(race.getMarathonId(), race.getName(), race.getStatus());
            System.out.println("LIVE " + race.getCourseType() + " " + race.getMatch());
        }
    }

    @Test void general() {
        var result = chat.answer("서울에서 열리는 하프 마라톤 추천해줘");
        verifyAnswer(result);
        assertThat(result.recommendations()).allMatch(r -> "서울".equals(r.getRegion()) && "HALF".equals(r.getCourseType()));
    }

    @Test void closedRace() {
        var result = chat.answer("2027년 3월 21일 서울에서 열리는 대회 추천해줘");
        System.out.println("LIVE AI " + result.answer());
        assertThat(result.appliedCriteria()).isNotNull();
        assertThat(result.recommendations()).isEmpty();
    }

    @Test void reviews() {
        var result = chat.answer("경주에서 풍경이 예쁘다는 후기가 있는 대회 추천해줘");
        System.out.println("LIVE AI " + result.answer());
        assertThat(result.reviewRecommendations()).isNotEmpty();
        for (var pick : result.reviewRecommendations()) {
            check(pick.marathonId(), pick.name(), pick.status());
            System.out.println("LIVE source " + pick.sourceId() + " " + pick.sourceYear() + " " + pick.reviewCount());
            assertThat(db.queryForObject("""
                SELECT COUNT(*) FROM marathon_editions t JOIN marathon_editions p ON t.series_id=p.series_id
                JOIN board_posts b ON b.marathon_id=p.marathon_id WHERE t.marathon_id=? AND p.marathon_id=?
                AND p.edition_year=? AND p.edition_year<t.edition_year AND b.content REGEXP '[^[:space:]]'
                """, Integer.class, pick.marathonId(), pick.sourceId(), pick.sourceYear())).isEqualTo(pick.reviewCount());
            assertThat(result.answer()).contains(pick.sourceYear().toString());
        }
    }

    @Test void personal() {
        var result = chat.personalized(new RunningPreferences("UNDER_YEAR", "10K", "서울", "TRAVEL", false, false, true));
        verifyAnswer(result);
        assertThat(result.recommendations()).allMatch(r -> r.getMatch() != null);
    }
}
