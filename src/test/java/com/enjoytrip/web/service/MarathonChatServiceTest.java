package com.enjoytrip.web.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import java.time.LocalDate;
import java.util.List;
import java.util.concurrent.atomic.AtomicReference;
import java.util.stream.IntStream;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.model.MarathonChatResponse;
import com.enjoytrip.web.model.MarathonChatContext;
import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonReviewSummaryResponse;
import com.enjoytrip.web.model.MarathonSummary;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.tool.MarathonTools;

@ExtendWith(MockitoExtension.class)
class MarathonChatServiceTest {

    @Mock
    private MarathonService marathonService;

    @Mock
    private MarathonReviewSummaryService reviewService;

    @Mock
    private ChatClient.Builder chatClientBuilder;

    @Mock
    private ChatClient chatClient;

    private MarathonChatService chatService;

    @BeforeEach
    void setUp() {
        when(chatClientBuilder.defaultSystem(any(Resource.class))).thenReturn(chatClientBuilder);
        when(chatClientBuilder.build()).thenReturn(chatClient);
        chatService = new MarathonChatService(
            marathonService,
            reviewService,
            chatClientBuilder,
            new ByteArrayResource("system prompt".getBytes())
        );
    }

    @Test
    void rejectsNullBlankOrTooLongQuestion() {
        assertThatThrownBy(() -> chatService.answer(null))
            .isInstanceOf(ResponseStatusException.class)
            .extracting(ex -> ((ResponseStatusException) ex).getStatusCode())
            .isEqualTo(HttpStatus.BAD_REQUEST);

        assertThatThrownBy(() -> chatService.answer("   "))
            .isInstanceOf(ResponseStatusException.class)
            .extracting(ex -> ((ResponseStatusException) ex).getStatusCode())
            .isEqualTo(HttpStatus.BAD_REQUEST);

        assertThatThrownBy(() -> chatService.answer("가".repeat(501)))
            .isInstanceOf(ResponseStatusException.class)
            .extracting(ex -> ((ResponseStatusException) ex).getStatusCode())
            .isEqualTo(HttpStatus.BAD_REQUEST);

        verifyNoInteractions(chatClient, marathonService);
    }

    @Test
    void returnsEmptyRecommendationsWhenToolIsNotCalled() {
        stubChatCall((tools) -> "어느 지역이나 코스를 원하시나요?");

        MarathonChatResponse response = chatService.answer("마라톤 추천해줘");

        assertThat(response.answer()).isEqualTo("어느 지역이나 코스를 원하시나요?");
        assertThat(response.appliedCriteria()).isNull();
        assertThat(response.recommendations()).isEmpty();
        verifyNoInteractions(marathonService);
    }

    @Test
    void keepsCourseLevelAndCapsAtTenWhenCourseTypeIsSpecified() {
        MarathonRecommendationCriteria expectedCriteria =
            new MarathonRecommendationCriteria("부산", null, null, "HALF", null, 50000);
        List<MarathonRecommendationCandidate> rawCandidates = IntStream.rangeClosed(1, 12)
            .mapToObj(i -> candidate(1L, 100L + i, "부산 하프 마라톤", "부산", "HALF", 40000))
            .toList();
        when(marathonService.findRecommendationCandidates(expectedCriteria)).thenReturn(rawCandidates);

        stubChatCall((tools) -> {
            tools.searchMarathonCandidates("부산", null, null, "HALF", null, 50000);
            return "부산 하프 추천입니다.";
        });

        MarathonChatResponse response = chatService.answer("부산 5만 원 이하 하프 추천");

        assertThat(response.answer()).isEqualTo("부산 하프 추천입니다.");
        assertThat(response.appliedCriteria()).isEqualTo(expectedCriteria);
        assertThat(response.recommendations()).hasSize(10);
        assertThat(response.recommendations())
            .extracting(MarathonRecommendationCandidate::getCourseId)
            .containsExactly(101L, 102L, 103L, 104L, 105L, 106L, 107L, 108L, 109L, 110L);
    }

    @Test
    void deduplicatesByMarathonIdPreservingOrderAndCapsAtTenWhenCourseTypeIsAbsent() {
        MarathonRecommendationCriteria expectedCriteria =
            new MarathonRecommendationCriteria("부산", null, null, null, null, null);
        List<MarathonRecommendationCandidate> rawCandidates = List.of(
            candidate(1L, 11L, "부산 바다 마라톤", "부산", "5K", 40000),
            candidate(1L, 12L, "부산 바다 마라톤", "부산", "10K", 50000),
            candidate(2L, 21L, "부산 국제 마라톤", "부산", "FULL", 70000),
            candidate(2L, 22L, "부산 국제 마라톤", "부산", "HALF", 50000),
            candidate(3L, 31L, "부산 브릿지 마라톤", "부산", "10K", 60000)
        );
        when(marathonService.findRecommendationCandidates(expectedCriteria)).thenReturn(rawCandidates);

        stubChatCall((tools) -> {
            tools.searchMarathonCandidates("부산", null, null, null, null, null);
            return "부산 마라톤 3곳을 찾았어요.";
        });

        MarathonChatResponse response = chatService.answer("부산에서 하는 마라톤");

        assertThat(response.appliedCriteria()).isEqualTo(expectedCriteria);
        assertThat(response.recommendations())
            .extracting(MarathonRecommendationCandidate::getMarathonId)
            .containsExactly(1L, 2L, 3L);
        assertThat(response.recommendations())
            .extracting(MarathonRecommendationCandidate::getCourseId)
            .containsExactly(11L, 21L, 31L);
    }

    @Test
    void attachesVerifiedReviewDataOnlyToTheCurrentAnswer() {
        var race = new MarathonSummary();
        race.setMarathonId(248L);
        race.setName("경주 벚꽃 마라톤");
        var reviews = new MarathonReviewSummaryResponse("벚꽃길", 12, List.of("경관"), List.of("주차"));
        when(marathonService.searchMarathonsByName("경주 벚꽃")).thenReturn(List.of(race));
        when(reviewService.summarizeReviews(248L)).thenReturn(reviews);
        stubChatCall(tools -> {
            tools.searchMarathonsByName("경주 벚꽃");
            tools.getMarathonReviewSummary(248L);
            return "후기를 확인했어요.";
        });
        assertThat(chatService.answer("경주 벚꽃 후기").reviewCards())
            .containsExactly(new MarathonChatResponse.ReviewCard(race, reviews, null));
        stubChatCall(tools -> "대회명을 알려주세요.");
        assertThat(chatService.answer("후기 알려줘").reviewCards()).isEmpty();
    }

    @Test
    void singleReviewPreservesOriginalOrderForFollowingComparison() {
        var list = new MarathonChatResponse("추천", null, List.of(
            candidate(248L, 1L, "벚꽃", "경북", "10K", 30000),
            candidate(465L, 2L, "국제", "경북", "10K", 40000)), null, null);
        var context = MarathonChatContext.next(null, "경주 마라톤", list);
        var summary = new MarathonReviewSummaryResponse("후기", 3, List.of("풍경"), List.of());
        when(reviewService.summarizeReviews(248L)).thenReturn(summary);
        when(reviewService.summarizeReviews(465L)).thenReturn(summary);
        when(marathonService.findDetail(248L)).thenReturn(new MarathonDetail());
        when(marathonService.findDetail(465L)).thenReturn(new MarathonDetail());
        stubChatCall(tools -> {
            tools.getMarathonReviewSummary(248L);
            return "첫 대회 후기";
        });
        var first = chatService.answer("첫 번째 후기", context);
        var next = MarathonChatContext.next(context, "첫 번째 후기", first);
        assertThat(next.withQuestion("두 번째랑 비교")).contains("2번: 국제", "직전 후기·비교 대상 ID: [248]");
        stubChatCall(tools -> {
            tools.compareMarathons(List.of(248L, 465L));
            return "비교 결과";
        });
        assertThat(chatService.answer("두 번째랑 비교", next).reviewCards())
            .extracting(card -> card.marathon().getMarathonId()).containsExactly(248L, 465L);
        var reset = MarathonChatContext.next(next, "제주", new MarathonChatResponse("없음",
            new MarathonRecommendationCriteria("제주", null, null, null, null, null), List.of(), null, null));
        assertThat(reset.ordered()).isEmpty();
        assertThat(reset.focused()).isEmpty();
    }

    @Test
    void isolatesToolStateAcrossConsecutiveRequests() {
        MarathonRecommendationCriteria busanCriteria =
            new MarathonRecommendationCriteria("부산", null, null, null, null, null);
        when(marathonService.findRecommendationCandidates(busanCriteria)).thenReturn(List.of(
            candidate(1L, 11L, "부산 바다 마라톤", "부산", "10K", 50000)
        ));

        AtomicReference<MarathonTools> capturedTools = new AtomicReference<>();
        ChatClient.ChatClientRequestSpec requestSpec = mock(ChatClient.ChatClientRequestSpec.class);
        ChatClient.CallResponseSpec callSpec = mock(ChatClient.CallResponseSpec.class);
        when(chatClient.prompt()).thenReturn(requestSpec);
        when(requestSpec.user(anyString())).thenReturn(requestSpec);
        when(requestSpec.tools(any(Object[].class))).thenAnswer(invocation -> {
            capturedTools.set((MarathonTools) invocation.getArgument(0));
            return requestSpec;
        });
        when(requestSpec.call()).thenReturn(callSpec);
        when(callSpec.content())
            .thenAnswer(invocation -> {
                capturedTools.get().searchMarathonCandidates("부산", null, null, null, null, null);
                return "부산 추천";
            })
            .thenReturn("조건을 하나 알려주세요.");

        MarathonChatResponse first = chatService.answer("부산 마라톤");
        MarathonChatResponse second = chatService.answer("마라톤 추천해줘");

        assertThat(first.appliedCriteria()).isEqualTo(busanCriteria);
        assertThat(first.recommendations()).hasSize(1);
        assertThat(second.appliedCriteria()).isNull();
        assertThat(second.recommendations()).isEmpty();
    }

    private void stubChatCall(java.util.function.Function<MarathonTools, String> behavior) {
        AtomicReference<MarathonTools> capturedTools = new AtomicReference<>();
        ChatClient.ChatClientRequestSpec requestSpec = mock(ChatClient.ChatClientRequestSpec.class);
        ChatClient.CallResponseSpec callSpec = mock(ChatClient.CallResponseSpec.class);

        when(chatClient.prompt()).thenReturn(requestSpec);
        when(requestSpec.user(anyString())).thenReturn(requestSpec);
        when(requestSpec.tools(any(Object[].class))).thenAnswer(invocation -> {
            capturedTools.set((MarathonTools) invocation.getArgument(0));
            return requestSpec;
        });
        when(requestSpec.call()).thenReturn(callSpec);
        when(callSpec.content()).thenAnswer(invocation -> behavior.apply(capturedTools.get()));
    }

    private MarathonRecommendationCandidate candidate(
        Long marathonId,
        Long courseId,
        String name,
        String region,
        String courseType,
        Integer price
    ) {
        MarathonRecommendationCandidate candidate = new MarathonRecommendationCandidate();
        candidate.setMarathonId(marathonId);
        candidate.setCourseId(courseId);
        candidate.setName(name);
        candidate.setRegion(region);
        candidate.setStartDate(LocalDate.of(2026, 10, 25));
        candidate.setCourseName(courseType);
        candidate.setCourseType(courseType);
        candidate.setPrice(price);
        return candidate;
    }

    @Test
    void keepsRankedCardsWhenAiIsUnavailable() {
        var prefs = com.enjoytrip.web.model.RunningPreferences.from(java.util.Map.of("goal", "FINISH"));
        var race = candidate(123L, 32L, "봄 대회", "경기", "10K", 20000);
        when(marathonService.personalized(any(), org.mockito.ArgumentMatchers.eq(prefs),
                org.mockito.ArgumentMatchers.eq(java.util.Set.of()), org.mockito.ArgumentMatchers.eq(3)))
                .thenReturn(List.of(race));
        when(chatClient.prompt()).thenThrow(new IllegalStateException("offline"));
        var response = chatService.personalized(prefs);
        assertThat(response.recommendations()).containsExactly(race);
        assertThat(response.answer()).contains("AI 설명을 불러오지 못해");
    }

    @Test
    void personalizedChatPassesExplicitConditionsToTheRankingService() {
        var prefs = com.enjoytrip.web.model.RunningPreferences.from(java.util.Map.of("courseType", "5K"));
        var criteria = new MarathonRecommendationCriteria("부산", com.enjoytrip.web.model.MarathonSchedule.today(),
                null, "HALF", null, 50000);
        var race = candidate(1L, 2L, "부산 대회", "부산", "HALF", 30000);
        var focus = java.util.Set.of(RunnerRecommendations.Priority.PERSONAL_BEST);
        when(marathonService.personalized(criteria, prefs, focus, 3)).thenReturn(List.of(race));
        stubChatCall(tools -> {
            tools.recommendForRunner("부산", null, null, "HALF", null, 50000, focus, null);
            return "부산 하프";
        });
        var result = chatService.answer("부산 하프 5만원 이하 기록 도전", null, prefs);
        assertThat(result.recommendations()).containsExactly(race);
        assertThat(result.appliedCriteria()).isEqualTo(criteria);
    }

    @Test
    void comparesSelectedEditionsInOrderWithPreviousReviews() {
        for (long id : List.of(7L, 2L, 4L)) {
            var race = new com.enjoytrip.web.model.MarathonDetail();
            race.setMarathonId(id);
            race.setName("서울 마라톤");
            race.setPreviousFinishedEdition(new com.enjoytrip.web.model.MarathonEdition(
                    id + 10, "서울 마라톤", 2026, null, null, null));
            when(marathonService.findDetail(id)).thenReturn(race);
            when(reviewService.summarizeReviews(id + 10)).thenReturn(
                    new com.enjoytrip.web.model.MarathonReviewSummaryResponse("지난 평가", 5, List.of(), List.of()));
        }
        when(chatClient.prompt()).thenThrow(new IllegalStateException("offline"));
        var response = chatService.comparePicks("대회 비교", List.of(7L, 2L, 4L));
        assertThat(response.reviewCards()).extracting(c -> c.marathon().getMarathonId()).containsExactly(7L, 2L, 4L);
        assertThat(response.reviewCards()).extracting(c -> c.reviewSource().marathonId()).containsExactly(17L, 12L, 14L);
        assertThat(response.reviewCards()).allMatch(c -> c.reviews().reviewCount() == 5);
        assertThatThrownBy(() -> chatService.comparePicks("비교", List.of(7L, 7L)))
                .isInstanceOf(ResponseStatusException.class);
    }
}
