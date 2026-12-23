package com.enjoytrip.web.model;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.util.List;

import org.junit.jupiter.api.Test;

class MarathonChatContextTest {

    @Test
    void allowedFollowUpUpdatesPreviousQuestionButPreservesRaceContextWhenNoNewCards() {
        MarathonSummary race = new MarathonSummary();
        race.setMarathonId(9L);
        race.setName("부산 바다 마라톤");
        var previous = new MarathonChatContext(List.of(race), List.of(), null, "부산 마라톤 추천");

        var next = MarathonChatContext.next(previous, "그중 가장 저렴한 대회는?",
                new MarathonChatResponse("부산 대회가 저렴해요.", null, List.of(), List.of(), null));

        assertEquals("그중 가장 저렴한 대회는?", next.previousQuestion());
        assertEquals(9L, next.ordered().getFirst().getMarathonId());
    }

    @Test
    void pendingClarificationIsIncludedInTheNextPromptAndClearedAfterAnAllowedTurn() {
        var context = MarathonChatContext.empty().withPendingClarification("어떤 지역의 대회를 찾으시나요?");
        org.junit.jupiter.api.Assertions.assertTrue(context.withQuestion("서울").contains("어떤 지역의 대회를 찾으시나요?"));

        var next = MarathonChatContext.next(context, "서울",
                new MarathonChatResponse("서울 대회 검색 결과", null, List.of(), List.of(), null));
        assertEquals(null, next.pendingClarification());
        assertEquals("서울", next.previousQuestion());
    }

    @Test
    void oldContextJsonWithoutPendingClarificationRemainsReadable() {
        var restored = new tools.jackson.databind.ObjectMapper().readValue("""
                {"ordered":[],"focused":[],"criteria":null,"previousQuestion":"서울 마라톤 추천"}
                """, MarathonChatContext.class);
        assertEquals("서울 마라톤 추천", restored.previousQuestion());
        assertEquals(null, restored.pendingClarification());
    }

    @Test
    void emptyContextCanBePersistedForAnInitialRejectedConversation() {
        var empty = MarathonChatContext.empty();
        assertEquals(List.of(), empty.ordered());
        assertEquals(List.of(), empty.focused());
        assertEquals(null, empty.previousQuestion());
    }
}
