package com.enjoytrip.web.tool;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import java.time.LocalDate;
import java.util.Arrays;
import java.util.List;
import java.util.Set;
import com.enjoytrip.web.model.ReviewTopic;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.ai.tool.ToolCallback;
import org.springframework.ai.tool.method.MethodToolCallbackProvider;

import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.model.MarathonReviewSummaryResponse;
import com.enjoytrip.web.model.MarathonSummary;
import com.enjoytrip.web.model.ReviewEdition;
import com.enjoytrip.web.model.MarathonCourse;
import com.enjoytrip.web.model.MarathonDetail;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;
import com.enjoytrip.web.service.MarathonReviewSummaryService;
import com.enjoytrip.web.service.MarathonService;

@ExtendWith(MockitoExtension.class)
class MarathonToolsTest {

    @Mock
    private MarathonService service;

    @Mock
    private MarathonReviewSummaryService reviewService;

    private MarathonTools tools;

    @BeforeEach
    void setUp() {
        tools = new MarathonTools(service, reviewService);
    }

    @Test
    void searchMarathonCandidatesBuildsNormalizedCriteriaAndReturnsResults() {
        LocalDate from = LocalDate.of(2026, 5, 1);
        LocalDate to = LocalDate.of(2026, 5, 31);
        MarathonRecommendationCriteria expected = new MarathonRecommendationCriteria(
            "부산", from, to, "HALF", 20000, 50000);
        List<MarathonRecommendationCandidate> candidates = List.of(sampleCandidate());
        when(service.findRecommendationCandidates(expected)).thenReturn(candidates);

        List<MarathonRecommendationCandidate> result = tools.searchMarathonCandidates(
            " 부산 ", from, to, " half ", 20000, 50000);

        assertThat(result).isSameAs(candidates);
        assertThat(tools.getLastCriteria()).isEqualTo(expected);
        assertThat(tools.getLastCandidates()).isSameAs(candidates);
        verify(service).findRecommendationCandidates(expected);
    }

    @Test
    void initialStateHasNullCriteriaAndEmptyCandidates() {
        assertThat(tools.getLastCriteria()).isNull();
        assertThat(tools.getLastCandidates()).isEmpty();
    }

    @Test
    void searchMarathonCandidatesAllowsOptionalNullParameters() {
        MarathonRecommendationCriteria expected = new MarathonRecommendationCriteria(
            "서울", null, null, null, null, null);
        List<MarathonRecommendationCandidate> candidates = List.of(sampleCandidate());
        when(service.findRecommendationCandidates(expected)).thenReturn(candidates);

        List<MarathonRecommendationCandidate> result = tools.searchMarathonCandidates(
            "서울", null, null, null, null, null);

        assertThat(result).isSameAs(candidates);
        assertThat(tools.getLastCriteria()).isEqualTo(expected);
        assertThat(tools.getLastCandidates()).isSameAs(candidates);
        verify(service).findRecommendationCandidates(expected);
    }

    @Test
    void searchMarathonCandidatesRejectsInvalidInputWithoutCallingService() {
        assertThatThrownBy(() -> tools.searchMarathonCandidates(null, null, null, null, null, null))
            .isInstanceOf(IllegalArgumentException.class)
            .hasMessageContaining("1개 이상의 조건");

        assertThatThrownBy(() -> tools.searchMarathonCandidates("부산", null, null, "20K", null, null))
            .isInstanceOf(IllegalArgumentException.class)
            .hasMessageContaining("올바르지 않은 마라톤 종목");

        assertThat(tools.getLastCriteria()).isNull();
        assertThat(tools.getLastCandidates()).isEmpty();
        verifyNoInteractions(service);
    }

    @Test
    void comparesResolvedRacesInQuestionOrderWithPartialData() {
        for (long id : List.of(248L, 249L, 250L)) {
            var race = new MarathonSummary();
            race.setMarathonId(id);
            race.setName("대회" + id);
            when(service.searchMarathonsByName(race.getName())).thenReturn(List.of(race));
            tools.searchMarathonsByName(race.getName());
            var detail = new MarathonDetail();
            var course = new MarathonCourse();
            course.setCourseType("10K");
            course.setPrice(0);
            detail.setCourses(List.of(course));
            when(service.findDetail(id)).thenReturn(detail);
        }
        when(reviewService.summarizeReviews(248L)).thenReturn(
            new MarathonReviewSummaryResponse("요약", 12, List.of("풍경", "급수"), List.of("주차", "급수")));
        when(reviewService.summarizeReviews(249L)).thenThrow(new ResponseStatusException(HttpStatus.BAD_GATEWAY));
        when(reviewService.summarizeReviews(250L)).thenReturn(
            new MarathonReviewSummaryResponse(null, 0, List.of(), List.of()));
        String result = callback("compareMarathons").call("{\"marathonIds\":[250,248,249]}");
        assertThat(result).contains("의견 혼재", "10K");
        var cards = tools.getReviewCards();
        assertThat(cards).extracting(c -> c.marathon().getMarathonId()).containsExactly(250L, 248L, 249L);
        assertThat(cards.getFirst().reviews().reviewCount()).isZero();
        assertThat(cards.get(1).topics()).containsEntry("급수", "의견 혼재")
            .containsEntry("풍경", "긍정").containsEntry("주차", "아쉬움");
        assertThat(cards.getLast().message()).isNotBlank();
        assertThat(cards.getLast().courses().getFirst().getPrice()).isZero();
    }

    @Test
    void comparesLatestReviewedOrRequestedEditionsAndRejectsAmbiguity() {
        var today = com.enjoytrip.web.model.MarathonSchedule.today();
        var races = java.util.stream.IntStream.rangeClosed(1, 4).mapToObj(i -> {
            var r = new ReviewEdition();
            r.setMarathonId((long) i);
            r.setName("대회" + i);
            r.setSeriesId(i == 4 ? "B" : "A");
            r.setEventDate(today.minusYears(i == 4 ? 1 : 3 - i).minusDays(1));
            r.setHasReviews(i == 1 || i == 4);
            return r;
        }).toList();
        when(service.searchReviewEditions("A")).thenReturn(races.subList(0, 3));
        when(service.searchReviewEditions("B")).thenReturn(List.of(races.getLast()));
        when(service.searchReviewEditions("모호")).thenReturn(races);
        var names = List.of("A", "B");
        assertThat(tools.compareByName(names, null, true).races())
            .extracting(c -> c.marathon().getMarathonId()).containsExactly(1L, 4L);
        assertThat(tools.compareByName(names, races.get(1).getEventDate().getYear(), false).races())
            .extracting(c -> c.marathon().getMarathonId()).containsExactly(2L, 4L);
        assertThat(tools.compareByName(List.of("모호", "B"), null, false).races()).isEmpty();
        assertThat(tools.compareByName(names, 1900, false).races()).isEmpty();
    }

    @Test
    void rejectsInvalidComparisonBeforeAnalysis() {
        var race = new MarathonSummary();
        race.setMarathonId(248L);
        when(service.searchMarathonsByName("경주 벚꽃")).thenReturn(List.of(race));
        tools.searchMarathonsByName("경주 벚꽃");
        assertThat(tools.compareMarathons(List.of(248L, 248L)).races()).isEmpty();
        assertThat(tools.compareMarathons(List.of(248L, 999L)).races()).isEmpty();
        assertThat(tools.getReviewCards()).isEmpty();
        verifyNoInteractions(reviewService);
    }

    @Test
    void reviewToolPassesFilteredCourses() {
        var criteria = new MarathonRecommendationCriteria("경주", null, null, "10K", null, 50000);
        var candidates = List.of(sampleCandidate(), sampleCandidate());
        when(service.findRecommendationCandidates(criteria)).thenReturn(candidates);
        callback("recommendByReviews").call("""
            {"topics":["SCENERY","OPERATIONS"],"region":"경주","courseType":"10K","priceTo":50000}
            """);
        verify(reviewService).recommendFromCache(candidates, Set.of(ReviewTopic.SCENERY, ReviewTopic.OPERATIONS), 3);
        assertThat(tools.getLastCriteria()).isEqualTo(criteria);
        assertThat(tools.getReviewRecommendations()).isEmpty();
    }

    @Test
    void reviewToolWorksWithoutLocationOrCourse() {
        callback("recommendByReviews").call("{\"topics\":[\"WATER\"]}");
        verify(reviewService).recommendFromCache(List.of(), Set.of(ReviewTopic.WATER), 3);
        verify(service).findRecommendationCandidates(new MarathonRecommendationCriteria(null,
            com.enjoytrip.web.model.MarathonSchedule.today(), null, null, null, null));
    }

    @Test
    void springAiToolCallbackParsesJsonArgumentsAndInvokesService() {
        LocalDate from = LocalDate.of(2026, 5, 1);
        MarathonRecommendationCriteria expected = new MarathonRecommendationCriteria(
            "부산", from, null, "HALF", null, 50000);
        when(service.findRecommendationCandidates(expected)).thenReturn(List.of(sampleCandidate()));

        ToolCallback callback = callback("searchMarathonCandidates");

        String jsonResponse = callback.call(
            "{\"region\":\"부산\",\"startDateFrom\":\"2026-05-01\",\"courseType\":\"half\",\"priceTo\":50000}");

        assertThat(jsonResponse).contains("2026 부산 바다 마라톤");
        assertThat(jsonResponse).contains("HALF");
        verify(service).findRecommendationCandidates(expected);
    }

    private ToolCallback callback(String name) {
        return Arrays.stream(MethodToolCallbackProvider.builder().toolObjects(tools).build().getToolCallbacks())
            .filter(tool -> name.equals(tool.getToolDefinition().name()))
            .findFirst().orElseThrow();
    }

    @Test
    void springAiCanResolveNameAndFetchReviewsWithoutChangingRecommendations() {
        MarathonSummary race = new MarathonSummary();
        race.setMarathonId(248L);
        race.setName("제33회 경주 벚꽃 마라톤대회");
        when(service.searchMarathonsByName("경주 벚꽃")).thenReturn(List.of(race));
        when(reviewService.summarizeReviews(248L)).thenReturn(
            new MarathonReviewSummaryResponse("벚꽃길이 인기예요", 12, List.of("풍경"), List.of("주차")));

        assertThat(callback("searchMarathonsByName").call("{\"name\":\"경주 벚꽃\"}"))
            .contains("248", race.getName());
        assertThat(callback("getMarathonReviewSummary").call("{\"marathonId\":248}"))
            .contains("벚꽃길이 인기예요", "12", "풍경", "주차");
        assertThat(tools.getLastCriteria()).isNull();
        assertThat(tools.getLastCandidates()).isEmpty();
        assertThat(new MarathonTools(service, reviewService).getMarathonReviewSummary(248L).reviews()).isNull();
        verify(reviewService).summarizeReviews(248L);
    }

    @Test
    void reviewSearchSkipsUpcomingEditionsWithoutChangingGeneralSearch() {
        var today = com.enjoytrip.web.model.MarathonSchedule.today();
        var past = new ReviewEdition();
        past.setMarathonId(33L);
        past.setEventDate(today.minusDays(1));
        var future = new ReviewEdition();
        future.setMarathonId(34L);
        future.setEventDate(today.plusDays(1));
        when(service.searchMarathonsByName("경주 벚꽃")).thenReturn(List.of(future, past));
        assertThat(tools.searchMarathonsByName("경주 벚꽃")).containsExactly(future, past);
        when(service.searchReviewEditions("경주 벚꽃")).thenReturn(List.of(future, past));
        assertThat(tools.searchReviewEditions("경주 벚꽃", null, null).candidates()).containsExactly(past);
        tools.getMarathonReviewSummary(33L);
        verify(reviewService).summarizeReviews(33L);
        when(service.searchReviewEditions("제34회")).thenReturn(List.of(future));
        assertThat(tools.searchReviewEditions("제34회", null, null).futureOnly()).isTrue();
        tools.usePreviousResults(List.of(future));
        assertThat(tools.getMarathonReviewSummary(34L).message()).contains("아직 열리지 않은");
        org.mockito.Mockito.verifyNoMoreInteractions(reviewService);
    }

    @Test
    void defaultsToLatestReviewedEditionButHonorsExplicitRequests() {
        var races = java.util.stream.IntStream.rangeClosed(31, 33).mapToObj(i -> {
            var race = new ReviewEdition();
            race.setMarathonId((long) i);
            race.setSeriesId("cherry");
            race.setName("제" + i + "회 경주 벚꽃");
            race.setEditionYear(1990 + i);
            race.setEventDate(LocalDate.of(1990 + i, 4, 1));
            race.setHasReviews(i < 33);
            return race;
        }).toList();
        when(service.searchReviewEditions("경주 벚꽃")).thenReturn(races);
        assertThat(callback("searchReviewEditions").call("{\"name\":\"경주 벚꽃\"}"))
            .contains("제32회").doesNotContain("제31회", "제33회");
        assertThat(tools.searchReviewEditions("경주 벚꽃", 2023, null).candidates()).containsExactly(races.get(2));
        assertThat(tools.searchReviewEditions("경주 벚꽃", null, 31).candidates()).containsExactly(races.get(0));
        races.get(0).setSeriesId("other");
        assertThat(tools.searchReviewEditions("경주 벚꽃", null, null).candidates()).hasSize(2);
        verifyNoInteractions(reviewService);
    }

    @Test
    void ambiguousOrMissingRacesDoNotTriggerAnalysis() {
        MarathonSummary race = new MarathonSummary();
        race.setMarathonId(248L);
        when(service.searchMarathonsByName("경주")).thenReturn(List.of(race, new MarathonSummary()));
        tools.searchMarathonsByName("경주");
        assertThat(tools.getMarathonReviewSummary(248L).reviews()).isNull();
        assertThat(tools.searchMarathonsByName("미등록")).isEmpty();
        assertThat(tools.getMarathonReviewSummary(999L).reviews()).isNull();
        verifyNoInteractions(reviewService);
    }

    private MarathonRecommendationCandidate sampleCandidate() {
        MarathonRecommendationCandidate candidate = new MarathonRecommendationCandidate();
        candidate.setMarathonId(1L);
        candidate.setName("2026 부산 바다 마라톤");
        candidate.setRegion("부산");
        candidate.setStartDate(LocalDate.of(2026, 5, 10));
        candidate.setCourseId(10L);
        candidate.setCourseName("하프 코스");
        candidate.setCourseType("HALF");
        candidate.setPrice(40000);
        return candidate;
    }
}
