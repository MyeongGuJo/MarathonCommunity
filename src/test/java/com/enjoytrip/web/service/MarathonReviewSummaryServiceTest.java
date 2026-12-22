package com.enjoytrip.web.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import java.util.List;
import java.util.Set;
import java.util.HexFormat;
import java.security.MessageDigest;
import com.enjoytrip.web.model.ReviewRecommendation;
import com.enjoytrip.web.model.ReviewTopic;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.converter.BeanOutputConverter;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.repository.MarathonReviewSummaryRepository;
import tools.jackson.databind.ObjectMapper;
import com.enjoytrip.web.model.MarathonReviewSummaryResponse;

@ExtendWith(MockitoExtension.class)
class MarathonReviewSummaryServiceTest {

    @Mock
    private MarathonService marathonService;

    @Mock
    private MarathonReviewSummaryRepository summaries;

    @Mock
    private ChatClient.Builder chatClientBuilder;

    @Mock
    private ChatClient chatClient;

    private MarathonReviewSummaryService reviewService;

    @BeforeEach
    void setUp() {
        when(chatClientBuilder.build()).thenReturn(chatClient);
        reviewService = new MarathonReviewSummaryService(
            marathonService, summaries, new ObjectMapper(), chatClientBuilder);
    }

    @Test
    void ranksPositiveEvidenceAndSkipsNegativeOnlyAndStaleReviews() throws Exception {
        var json = new ObjectMapper();
        var hash = HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256")
            .digest(json.writeValueAsBytes(List.of("참가 후기"))));
        var partial = json.writeValueAsString(new MarathonReviewSummaryResponse("부분", 1,
            List.of("급수가 충분해요"), List.of("주차가 어려워요")));
        var full = json.writeValueAsString(new MarathonReviewSummaryResponse("전체", 1,
            List.of("급수대가 많아요", "풍경이 좋아요"), List.of()));
        var negative = json.writeValueAsString(new MarathonReviewSummaryResponse("아쉬움", 1,
            List.of("응원이 좋아요"), List.of("급수 부족")));
        var targets = java.util.stream.LongStream.rangeClosed(11, 15).mapToObj(id -> {
            var race = new com.enjoytrip.web.model.MarathonRecommendationCandidate();
            race.setMarathonId(id);
            race.setStartDate(com.enjoytrip.web.model.MarathonSchedule.today().plusDays(id == 15 ? -1 : 30));
            return race;
        }).toList();
        var candidates = new java.util.ArrayList<>(targets);
        candidates.add(targets.getFirst());
        when(summaries.findCached(List.of(11L, 12L, 13L, 14L))).thenReturn(List.of(
            new ReviewRecommendation.Cached(11, 1, 2025, hash, partial),
            new ReviewRecommendation.Cached(12, 2, 2025, hash, full),
            new ReviewRecommendation.Cached(13, 3, 2025, hash, negative),
            new ReviewRecommendation.Cached(14, 4, 2025, hash, full)));
        when(summaries.findReviewTexts(List.of(1L, 2L, 3L, 4L))).thenReturn(List.of(
            new ReviewRecommendation.Content(1, "참가 후기"),
            new ReviewRecommendation.Content(2, "참가 후기"),
            new ReviewRecommendation.Content(3, "참가 후기"),
            new ReviewRecommendation.Content(4, "수정 후기")));
        when(summaries.findContents(4L)).thenReturn(List.of("수정 후기"));
        when(chatClient.prompt()).thenThrow(new IllegalStateException("AI unavailable"));
        var result = reviewService.recommendFromCache(candidates, Set.of(ReviewTopic.WATER, ReviewTopic.SCENERY), 3);
        assertThat(result).extracting(ReviewRecommendation::marathonId).containsExactly(12L, 11L);
        assertThat(result.getFirst().sourceId()).isEqualTo(2L);
        assertThat(result.getFirst().sourceYear()).isEqualTo(2025);
        assertThat(result.getLast().unconfirmed()).containsExactly("풍경");
        assertThat(result.getLast().cautions()).containsExactly("주차가 어려워요");
        org.mockito.Mockito.verify(chatClient).prompt();
    }

    @Test
    void rejectsInvalidOrMissingMarathonsBeforeReadingReviews() {
        assertThatThrownBy(() -> reviewService.summarizeReviews(0))
            .isInstanceOfSatisfying(ResponseStatusException.class,
                error -> assertThat(error.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST));
        assertThatThrownBy(() -> reviewService.summarizeReviews(123))
            .isInstanceOfSatisfying(ResponseStatusException.class,
                error -> assertThat(error.getStatusCode()).isEqualTo(HttpStatus.NOT_FOUND));
        verifyNoInteractions(summaries, chatClient);
    }

    @Test
    void skipsAiForEmptyReviews() {
        when(marathonService.exists(1)).thenReturn(true);
        when(summaries.findContents(1)).thenReturn(List.of());
        assertThat(reviewService.summarizeReviews(1))
            .isEqualTo(new MarathonReviewSummaryResponse(null, 0, List.of(), List.of()));
        org.mockito.Mockito.verify(summaries).clearEmpty(1L);
        verifyNoInteractions(chatClient);
    }

    @Test
    void reusesSummaryUntilContentChangesAndNeverCachesFailures() {
        when(marathonService.exists(1)).thenReturn(true);
        when(summaries.findContents(1))
            .thenReturn(List.of("경치가 좋다", "  ", "급수가 부족하다"))
            .thenReturn(List.of("경치가 좋다", "급수가 부족하다"))
            .thenReturn(List.of("경치가 좋다", "급수가 충분하다"));
        var cache = new java.util.HashMap<String, String>();
        when(summaries.find(org.mockito.ArgumentMatchers.eq(1L), anyString()))
            .thenAnswer(invocation -> cache.get(invocation.getArgument(1)));
        org.mockito.Mockito.doAnswer(invocation -> {
            cache.put(invocation.getArgument(1), invocation.getArgument(2));
            return null;
        }).when(summaries).save(org.mockito.ArgumentMatchers.eq(1L), anyString(), anyString());
        var request = mock(ChatClient.ChatClientRequestSpec.class);
        var call = mock(ChatClient.CallResponseSpec.class);
        when(chatClient.prompt()).thenReturn(request);
        when(request.system(anyString())).thenReturn(request);
        when(request.user("경치가 좋다\n---\n급수가 부족하다")).thenReturn(request);
        when(request.call()).thenReturn(call);
        when(request.user("경치가 좋다\n---\n급수가 충분하다")).thenReturn(request);
        when(call.entity(org.mockito.ArgumentMatchers.<Class<Object>>any()))
            .thenAnswer(invocation -> {
                Class<Object> resultType = invocation.getArgument(0);
                return new BeanOutputConverter<>(resultType).convert("""
                    {"summary":"요약","positivePoints":["경치"],"negativePoints":["급수"]}
                    """);
            })
            .thenReturn(null)
            .thenThrow(new IllegalStateException());

        assertThat(reviewService.summarizeReviews(1))
            .isEqualTo(new MarathonReviewSummaryResponse("요약", 2, List.of("경치"), List.of("급수")));
        assertThat(reviewService.summarizeReviews(1).summary()).isEqualTo("요약");
        org.mockito.Mockito.verify(chatClient).prompt();
        for (int i = 0; i < 2; i++) {
            assertThatThrownBy(() -> reviewService.summarizeReviews(1))
                .isInstanceOfSatisfying(ResponseStatusException.class,
                    error -> assertThat(error.getStatusCode()).isEqualTo(HttpStatus.BAD_GATEWAY));
        }
        assertThat(cache).hasSize(1);
    }
}
