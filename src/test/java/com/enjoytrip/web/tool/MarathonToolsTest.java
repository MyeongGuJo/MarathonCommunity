package com.enjoytrip.web.tool;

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
import org.springframework.ai.tool.ToolCallback;
import org.springframework.ai.tool.method.MethodToolCallbackProvider;

import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.service.MarathonService;

@ExtendWith(MockitoExtension.class)
class MarathonToolsTest {

    @Mock
    private MarathonService service;

    private MarathonTools tools;

    @BeforeEach
    void setUp() {
        tools = new MarathonTools(service);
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
    void springAiToolCallbackParsesJsonArgumentsAndInvokesService() {
        LocalDate from = LocalDate.of(2026, 5, 1);
        MarathonRecommendationCriteria expected = new MarathonRecommendationCriteria(
            "부산", from, null, "HALF", null, 50000);
        when(service.findRecommendationCandidates(expected)).thenReturn(List.of(sampleCandidate()));

        ToolCallback[] callbacks = MethodToolCallbackProvider.builder()
            .toolObjects(tools)
            .build()
            .getToolCallbacks();

        assertThat(callbacks).hasSize(1);
        ToolCallback callback = callbacks[0];
        assertThat(callback.getToolDefinition().name()).isEqualTo("searchMarathonCandidates");

        String jsonResponse = callback.call(
            "{\"region\":\"부산\",\"startDateFrom\":\"2026-05-01\",\"courseType\":\"half\",\"priceTo\":50000}");

        assertThat(jsonResponse).contains("2026 부산 바다 마라톤");
        assertThat(jsonResponse).contains("HALF");
        verify(service).findRecommendationCandidates(expected);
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
