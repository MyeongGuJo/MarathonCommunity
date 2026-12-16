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
import org.springframework.ai.converter.BeanOutputConverter;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.model.BoardPage;
import com.enjoytrip.web.model.BoardPost;
import com.enjoytrip.web.model.MarathonChatResponse;
import com.enjoytrip.web.model.MarathonReviewSummaryResponse;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.tool.MarathonTools;

@ExtendWith(MockitoExtension.class)
class MarathonChatServiceTest {

    @Mock
    private MarathonService marathonService;

    @Mock
    private BoardService boardService;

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
            boardService,
            chatClientBuilder,
            new ByteArrayResource("system prompt".getBytes())
        );
    }

    @Test
    void skipsAiForEmptyReviews() {
        when(marathonService.exists(1)).thenReturn(true);
        when(boardService.findMarathonReviews(1, 1)).thenReturn(new BoardPage(List.of(), 1, 10, 0, 0, "", ""));
        assertThat(chatService.summarizeReviews(1))
            .isEqualTo(new MarathonReviewSummaryResponse(null, 0, List.of(), List.of()));
        verifyNoInteractions(chatClient);
    }

    @Test
    void summarizesNonBlankReviewsAcrossPages() {
        when(marathonService.exists(1)).thenReturn(true);
        BoardPost first = new BoardPost();
        first.setContent("경치가 좋다");
        BoardPost last = new BoardPost();
        last.setContent("급수가 부족하다");
        when(boardService.findMarathonReviews(1, 1))
            .thenReturn(new BoardPage(List.of(first, new BoardPost()), 1, 2, 3, 2, "", ""));
        when(boardService.findMarathonReviews(1, 2))
            .thenReturn(new BoardPage(List.of(last), 2, 2, 3, 2, "", ""));
        var request = mock(ChatClient.ChatClientRequestSpec.class);
        var call = mock(ChatClient.CallResponseSpec.class);
        when(chatClient.prompt()).thenReturn(request);
        when(request.system(anyString())).thenReturn(request);
        when(request.user("경치가 좋다\n---\n급수가 부족하다")).thenReturn(request);
        when(request.call()).thenReturn(call);
        when(call.entity(org.mockito.ArgumentMatchers.<Class<Object>>any()))
            .thenAnswer(invocation -> {
                Class<Object> resultType = invocation.getArgument(0);
                return new BeanOutputConverter<>(resultType).convert("""
                    {"summary":"요약","positivePoints":["경치"],"negativePoints":["급수"]}
                    """);
            })
            .thenReturn(null)
            .thenThrow(new IllegalStateException());

        assertThat(chatService.summarizeReviews(1))
            .isEqualTo(new MarathonReviewSummaryResponse("요약", 2, List.of("경치"), List.of("급수")));
        for (int i = 0; i < 2; i++) {
            assertThatThrownBy(() -> chatService.summarizeReviews(1))
                .isInstanceOfSatisfying(ResponseStatusException.class,
                    error -> assertThat(error.getStatusCode()).isEqualTo(HttpStatus.BAD_GATEWAY));
        }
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
}
