package com.enjoytrip.web.service;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import java.util.List;
import java.util.Set;
import org.junit.jupiter.api.Test;
import com.enjoytrip.web.model.*;
import com.enjoytrip.web.service.RunnerRecommendations.Priority;

class RunnerRecommendationsTest {
    private final LocalDate today = MarathonSchedule.today();
    private final RunningPreferences profile = new RunningPreferences("NEW", "10K", "수도권", "TRAVEL", false, false, true);
    private final MarathonRecommendationCriteria all = new MarathonRecommendationCriteria(null, today, null, null, null, null);

    private MarathonRecommendationCandidate race(long id, String region, String course) {
        var race = new MarathonRecommendationCandidate();
        race.setMarathonId(id);
        race.setCourseType(course);
        race.setRegion(region);
        race.setStartDate(today.plusMonths(1));
        return race;
    }

    @Test
    void excludesExpiredClosedAndExceptionalRaces() {
        var race = race(1, "서울", "10K");
        assertThat(RunnerRecommendations.eligible(race)).isTrue();
        race.setRegEndDate(today.minusDays(1));
        assertThat(RunnerRecommendations.eligible(race)).isFalse();
        race.setRegEndDate(today);
        race.setRegStartDate(today.minusDays(3));
        assertThat(RunnerRecommendations.eligible(race)).isTrue();
        for (var status : List.of(MarathonStatusOverride.SOLD_OUT, MarathonStatusOverride.CANCELLED,
                MarathonStatusOverride.POSTPONED)) {
            race.setStatusOverride(status);
            assertThat(RunnerRecommendations.eligible(race)).isFalse();
        }
        race.setStatusOverride(MarathonStatusOverride.NORMAL);
        race.setStartDate(today);
        assertThat(RunnerRecommendations.eligible(race)).isFalse();
        race.setStartDate(null);
        assertThat(RunnerRecommendations.eligible(race)).isFalse();
    }

    @Test
    void registrationPriorityAppliesBeforePreferenceAndLimit() {
        var open = race(1, "부산", "HALF");
        open.setRegStartDate(today);
        var scheduled = race(2, "서울", "10K");
        scheduled.setRegStartDate(today.plusDays(2));
        var unknown = race(3, "서울", "10K");
        assertThat(RunnerRecommendations.rank(List.of(unknown, scheduled, open), List.of(), profile,
            all, Set.of(), 2)).containsExactly(open, scheduled);
    }

    @Test
    void ranksCourseAndRegionMatchesAndKeepsOneCardPerRace() {
        var ten = race(1, "경기도", "10K");
        var half = race(1, "경기도", "HALF");
        var other = race(2, "제주", "10K");
        var history = List.of(new EditionRating(1, 11, 2025, "ALL", 9, 5, 5, 5),
                new EditionRating(1, 11, 2025, "10K", 3, 3, 4, 4));
        var result = RunnerRecommendations.rank(List.of(other, half, ten), history, profile, all, Set.of(), 3);
        assertThat(result).containsExactly(ten, other);
        assertThat(ten.getMatch().rating().ratingCount()).isEqualTo(3);
        assertThat(ten.getMatch().reasons()).contains("선호 지역 일치", "선호 거리 일치", "경관 평가 우선");
        assertThat(other.getMatch().rating()).isNull();
    }

    @Test
    void questionOverridesProfileAndFallbackIsLabelled() {
        var coastal = race(3, "부산", "HALF");
        var fast = race(4, "부산", "HALF");
        var races = List.of(coastal, fast);
        var history = List.of(new EditionRating(3, 13, 2026, "ALL", 5, 4, 2, 5),
                new EditionRating(4, 14, 2026, "HALF", 3, 4, 5, 2));
        var explicit = new MarathonRecommendationCriteria("부산", today, null, "HALF", null, null);
        assertThat(RunnerRecommendations.rank(races, history, profile, explicit, Set.of(), 1)).containsExactly(coastal);
        assertThat(coastal.getMatch().rating().courseType()).isEqualTo("ALL");
        assertThat(RunnerRecommendations.rank(races, history, profile, explicit, Set.of(Priority.PERSONAL_BEST), 1))
                .containsExactly(fast);
        assertThat(fast.getMatch().reasons()).containsExactly("기록 도전 평가 우선");
    }

    @Test
    void unknownCourseDoesNotInheritLastYearsDistance() {
        var pending = race(8, "서울", null);
        var history = List.of(new EditionRating(8, 6, 2026, "10K", 4, 4, 5, 4));
        RunnerRecommendations.rank(List.of(pending), history, profile, all, null, 3);
        assertThat(pending.getMatch().rating()).isNull();
        assertThat(pending.getMatch().reasons()).contains("종목 미정").doesNotContain("선호 거리 일치");
    }
}
