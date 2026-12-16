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
    void reviewToolAppliesFiltersAndDeduplicatesCourses() {
        var criteria = new MarathonRecommendationCriteria("경주", null, null, "10K", null, 50000);
        when(service.findRecommendationCandidates(criteria)).thenReturn(List.of(sampleCandidate(), sampleCandidate()));
        callback("recommendByReviews").call("""
            {"topics":["SCENERY","OPERATIONS"],"region":"경주","courseType":"10K","priceTo":50000}
            """);
        verify(reviewService).recommendFromCache(List.of(1L), Set.of(ReviewTopic.SCENERY, ReviewTopic.OPERATIONS), 3);
        assertThat(tools.getLastCriteria()).isEqualTo(criteria);
        assertThat(tools.getReviewRecommendations()).isEmpty();
    }

    @Test
    void reviewToolWorksWithoutLocationOrCourse() {
        callback("recommendByReviews").call("{\"topics\":[\"WATER\"]}");
        verify(reviewService).recommendFromCache(null, Set.of(ReviewTopic.WATER), 3);
        verifyNoInteractions(service);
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
