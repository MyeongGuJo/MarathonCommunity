package com.enjoytrip.web.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import java.time.LocalDate;
import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.enjoytrip.web.model.MarathonSchedule;
import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.model.MarathonSummary;
import com.enjoytrip.web.repository.MarathonRepository;

@ExtendWith(MockitoExtension.class)
class MarathonServiceTest {

    @Mock
    private MarathonRepository repository;

    private MarathonService service;

    @BeforeEach
    void setUp() {
        service = new MarathonService(repository);
    }

    @Test
    void calendarRequiresAnExplicitFreeCancellationDeadline() {
        var race = new MarathonSummary();
        race.setCancellationNotice("26. 6. 12.(금) 23:59까지 : 전액 환불");
        assertThat(race.getFreeCancellationDate()).isEqualTo(LocalDate.of(2026, 6, 12));
        race.setCancellationNotice("2027-01-03");
        assertThat(race.getFreeCancellationDate()).isEqualTo(LocalDate.of(2027, 1, 3));
        for (String notice : List.of("2026년 7월 1일까지 환불 가능", "2026-02-30", "2026년 5월 1일까지 전액 환불 불가")) {
            race.setCancellationNotice(notice);
            assertThat(race.getFreeCancellationDate()).isNull();
        }
    }

    @Test
    void findOptionsReturnsRepositoryResults() {
        List<MarathonSummary> options = List.of(new MarathonSummary());
        when(repository.findOptions()).thenReturn(options);

        assertThat(service.findOptions()).isSameAs(options);
        verify(repository).findOptions();
    }

    private MarathonRecommendationCandidate upcoming(int days) {
        var race = new MarathonRecommendationCandidate();
        race.setStartDate(MarathonSchedule.today().plusDays(days));
        return race;
    }

    @Test
    void recommendsOnlyFutureRacesInRegistrationOrder() {
        var criteria = new MarathonRecommendationCriteria("서울", null, null, null, null, null);
        var open = upcoming(30);
        open.setRegStartDate(MarathonSchedule.today());
        var scheduled = upcoming(20);
        scheduled.setRegStartDate(MarathonSchedule.today().plusDays(2));
        var unknown = upcoming(10);
        var closed = upcoming(15);
        closed.setRegEndDate(MarathonSchedule.today().minusDays(1));
        var past = upcoming(-1);
        when(repository.findRecommendationCandidates(criteria)).thenReturn(List.of(
            past, upcoming(0), closed, unknown, scheduled, open, new MarathonRecommendationCandidate()));
        assertThat(service.findRecommendationCandidates(criteria)).containsExactly(open, scheduled, unknown);
        assertThat(service.findRaceRecords(criteria, true)).containsExactly(past);
        assertThat(service.findRaceRecords(criteria, false)).containsExactly(closed);
    }

    @Test
    void findRecommendationCandidatesNormalizesAndReturnsRepositoryResults() {
        LocalDate from = MarathonSchedule.today().plusDays(1);
        LocalDate to = from.plusMonths(1);
        MarathonRecommendationCriteria expected = new MarathonRecommendationCriteria(
            "서울", from, to, "HALF", 30000, 50000);
        var candidates = List.of(upcoming(1));
        when(repository.findRecommendationCandidates(expected)).thenReturn(candidates);

        MarathonRecommendationCriteria criteria = new MarathonRecommendationCriteria(
            " 서울 ", from, to, " half ", 30000, 50000);
        List<MarathonRecommendationCandidate> result = service.findRecommendationCandidates(criteria);

        assertThat(result).containsExactlyElementsOf(candidates);
        verify(repository).findRecommendationCandidates(expected);
    }

    @Test
    void findRecommendationCandidatesAllowsPartialConditions() {
        MarathonRecommendationCriteria expected = new MarathonRecommendationCriteria(
            null, null, null, null, 30000, null);
        var candidates = List.of(upcoming(1));
        when(repository.findRecommendationCandidates(expected)).thenReturn(candidates);

        MarathonRecommendationCriteria criteria = new MarathonRecommendationCriteria(
            "   ", null, null, "", 30000, null);
        List<MarathonRecommendationCandidate> result = service.findRecommendationCandidates(criteria);

        assertThat(result).containsExactlyElementsOf(candidates);
        verify(repository).findRecommendationCandidates(expected);
    }

    @Test
    void findRecommendationCandidatesRejectsNullCriteria() {
        assertThatThrownBy(() -> service.findRecommendationCandidates(null))
            .isInstanceOf(IllegalArgumentException.class)
            .hasMessageContaining("조회 조건");

        verifyNoInteractions(repository);
    }

    @Test
    void findRecommendationCandidatesRejectsWhenNoConditionProvided() {
        assertThatThrownBy(() -> service.findRecommendationCandidates(
            new MarathonRecommendationCriteria(null, null, null, null, null, null)))
            .isInstanceOf(IllegalArgumentException.class)
            .hasMessageContaining("1개 이상의 조건");

        assertThatThrownBy(() -> service.findRecommendationCandidates(
            new MarathonRecommendationCriteria("   ", null, null, "", null, null)))
            .isInstanceOf(IllegalArgumentException.class)
            .hasMessageContaining("1개 이상의 조건");

        verifyNoInteractions(repository);
    }

    @Test
    void findRecommendationCandidatesRejectsInvalidDateRange() {
        LocalDate from = LocalDate.of(2026, 6, 1);
        LocalDate to = LocalDate.of(2026, 5, 1);

        assertThatThrownBy(() -> service.findRecommendationCandidates(
            new MarathonRecommendationCriteria(null, from, to, null, null, null)))
            .isInstanceOf(IllegalArgumentException.class)
            .hasMessageContaining("날짜 조건");

        verifyNoInteractions(repository);
    }

    @Test
    void findRecommendationCandidatesRejectsInvalidPriceRange() {
        assertThatThrownBy(() -> service.findRecommendationCandidates(
            new MarathonRecommendationCriteria(null, null, null, null, 50000, 30000)))
            .isInstanceOf(IllegalArgumentException.class)
            .hasMessageContaining("가격 조건");

        verifyNoInteractions(repository);
    }

    @Test
    void findRecommendationCandidatesRejectsUnsupportedCourseType() {
        assertThatThrownBy(() -> service.findRecommendationCandidates(
            new MarathonRecommendationCriteria(null, null, null, "20K", null, null)))
            .isInstanceOf(IllegalArgumentException.class)
            .hasMessageContaining("올바르지 않은 마라톤 종목");

        verifyNoInteractions(repository);
    }
    
    @Test
    void nullMarathonIdIsAllowed() {
        service.validateOptionalMarathon(null);

        verifyNoInteractions(repository);
    }

    @Test
    void finishedMarathonIdIsAllowed() {
        var race = new MarathonDetail();
        race.setStartDate(LocalDate.of(2000, 1, 1));
        when(repository.findScheduleById(10L)).thenReturn(race);

        service.validateOptionalMarathon(10L);

        verify(repository).findScheduleById(10L);
    }

    @Test
    void unknownMarathonIdIsRejected() {
        assertThatThrownBy(() -> service.validateOptionalMarathon(999L))
            .isInstanceOf(IllegalArgumentException.class)
            .hasMessageContaining("마라톤 대회를 찾을 수 없습니다");
    }

    @Test
    void nonPositiveMarathonIdIsRejectedWithoutDatabaseLookup() {
        assertThatThrownBy(() -> service.validateOptionalMarathon(0L))
            .isInstanceOf(IllegalArgumentException.class);

        verifyNoInteractions(repository);
    }

    @Test
    void findDetailReturnsRepositoryResultForPositiveId() {
        MarathonDetail detail = new MarathonDetail();
        detail.setMarathonId(3L);
        detail.setName("2026 화성 효 마라톤 대회");
        when(repository.findDetailById(3L)).thenReturn(detail);

        assertThat(service.findDetail(3L)).isSameAs(detail);
        verify(repository).findDetailById(3L);
    }

    @Test
    void findDetailReturnsNullForNonPositiveIdWithoutDatabaseLookup() {
        assertThat(service.findDetail(0L)).isNull();
        assertThat(service.findDetail(-5L)).isNull();

        verifyNoInteractions(repository);
    }

    @Test
    void findDetailReturnsNullWhenNotFound() {
        when(repository.findDetailById(999L)).thenReturn(null);

        assertThat(service.findDetail(999L)).isNull();
        verify(repository).findDetailById(999L);
    }

    @Test
    void rejectsUnknownDateFutureRaceDayOngoingAndCancelledReviews() {
        var race = new MarathonDetail();
        var today = com.enjoytrip.web.model.MarathonSchedule.today();
        when(repository.findScheduleById(10L)).thenReturn(race);
        for (int offset : new int[]{1, 0, -1}) {
            assertReviewBlocked();
            race.setStartDate(today.plusDays(offset));
        }
        race.setEndDate(today);
        assertReviewBlocked();
        race.setEndDate(today.minusDays(1));
        race.setStatusOverride(com.enjoytrip.web.model.MarathonStatusOverride.CANCELLED);
        assertReviewBlocked();
        race.setStatusOverride(com.enjoytrip.web.model.MarathonStatusOverride.POSTPONED);
        assertReviewBlocked();
    }

    private void assertReviewBlocked() {
        assertThatThrownBy(() -> service.validateOptionalMarathon(10L))
                .isInstanceOf(IllegalArgumentException.class).hasMessageContaining("종료된 대회");
    }
}
