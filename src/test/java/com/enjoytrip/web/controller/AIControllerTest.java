package com.enjoytrip.web.controller;

import static org.mockito.Mockito.when;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.lenient;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.anyBoolean;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.nullable;
import static org.mockito.ArgumentMatchers.argThat;
import static org.mockito.ArgumentMatchers.eq;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

import com.enjoytrip.web.model.MarathonChatResponse;
import com.enjoytrip.web.model.MarathonChatContext;
import com.enjoytrip.web.model.MarathonIntentDecision;
import com.enjoytrip.web.model.MarathonIntentDecision.Category;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.service.MarathonChatService;
import com.enjoytrip.web.service.MarathonIntentClassifier;
import com.enjoytrip.web.service.MarathonReviewSummaryService;
import com.enjoytrip.web.model.MarathonReviewSummaryResponse;
import com.enjoytrip.web.service.TravelChatService;

@ExtendWith(MockitoExtension.class)
class AIControllerTest {

    @Mock
    private TravelChatService travelChatService;

    @Mock
    private MarathonChatService marathonChatService;

    @Mock
    private MarathonReviewSummaryService reviewSummary;

    @Mock
    private com.enjoytrip.web.service.MemberService members;

    @Mock
    private com.enjoytrip.web.service.ChatHistory history;

    @Mock
    private MarathonIntentClassifier intentClassifier;

    private MockMvc mockMvc;

    @BeforeEach
    void setUp() {
        lenient().when(intentClassifier.classify(anyString(), nullable(MarathonChatContext.class),
                anyBoolean(), anyInt())).thenReturn(MarathonIntentDecision.allow(Category.MARATHON_SEARCH));
        mockMvc = MockMvcBuilders.standaloneSetup(
            new AIController(travelChatService, marathonChatService, reviewSummary, members, history,
                    intentClassifier)).build();
    }

    @Test
    void reviewSummaryKeepsExistingResponseFormat() throws Exception {
        when(reviewSummary.summarizeReviews(248L)).thenReturn(
            new MarathonReviewSummaryResponse("요약", 12, List.of("풍경"), List.of("주차")));

        mockMvc.perform(post("/ai/marathons/248/reviews/summary"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.summary").value("요약"))
            .andExpect(jsonPath("$.reviewCount").value(12))
            .andExpect(jsonPath("$.positivePoints[0]").value("풍경"))
            .andExpect(jsonPath("$.negativePoints[0]").value("주차"));
    }

    @Test
    void marathonChatReturnsAnswerCriteriaAndRecommendations() throws Exception {
        MarathonRecommendationCriteria criteria =
            new MarathonRecommendationCriteria("부산", null, null, "HALF", null, 50000);
        MarathonRecommendationCandidate candidate = new MarathonRecommendationCandidate();
        candidate.setMarathonId(12L);
        candidate.setName("2026 부산 바다 마라톤");
        candidate.setRegion("부산");
        candidate.setStartDate(LocalDate.of(2026, 10, 25));
        candidate.setCourseId(101L);
        candidate.setCourseName("하프");
        candidate.setCourseType("HALF");
        candidate.setPrice(50000);

        when(marathonChatService.answer("부산 5만 원 이하 하프"))
            .thenReturn(new MarathonChatResponse("추천 결과입니다.", criteria, List.of(candidate), List.of(), null));

        mockMvc.perform(post("/ai/marathons/chat")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"message\":\"부산 5만 원 이하 하프\"}"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.answer").value("추천 결과입니다."))
            .andExpect(jsonPath("$.appliedCriteria.region").value("부산"))
            .andExpect(jsonPath("$.appliedCriteria.courseType").value("HALF"))
            .andExpect(jsonPath("$.appliedCriteria.priceTo").value(50000))
            .andExpect(jsonPath("$.recommendations.length()").value(1))
            .andExpect(jsonPath("$.recommendations[0].marathonId").value(12))
            .andExpect(jsonPath("$.recommendations[0].name").value("2026 부산 바다 마라톤"));
    }

    @Test
    void marathonChatSerializesEmptyArrayWhenRecommendationsIsNull() throws Exception {
        when(marathonChatService.answer("마라톤 추천해줘"))
            .thenReturn(new MarathonChatResponse("조건 하나를 알려주세요.", null, null, null, null));

        mockMvc.perform(post("/ai/marathons/chat")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"message\":\"마라톤 추천해줘\"}"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.answer").value("조건 하나를 알려주세요."))
            .andExpect(jsonPath("$.appliedCriteria").doesNotExist())
            .andExpect(jsonPath("$.recommendations").isArray())
            .andExpect(jsonPath("$.recommendations.length()").value(0));
    }

    @Test
    void emptyQuestionIsRejectedBeforeIntentOrAnswerGeneration() throws Exception {
        mockMvc.perform(post("/ai/marathons/chat")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"message\":\"   \"}"))
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.message").value("질문을 1~500자로 입력해 주세요."));

        verify(intentClassifier, never()).classify(anyString(), nullable(MarathonChatContext.class),
                anyBoolean(), anyInt());
        verify(marathonChatService, never()).answer(anyString());
    }

    @Test
    void overLimitQuestionIsRejectedBeforeIntentClassification() throws Exception {
        String oversized = "가".repeat(501);
        String body = new tools.jackson.databind.ObjectMapper().writeValueAsString(java.util.Map.of("message", oversized));

        mockMvc.perform(post("/ai/marathons/chat").contentType(MediaType.APPLICATION_JSON).content(body))
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.message").value("질문을 1~500자로 입력해 주세요."));

        verify(intentClassifier, never()).classify(anyString(), nullable(MarathonChatContext.class),
                anyBoolean(), anyInt());
        verify(marathonChatService, never()).answer(anyString());
    }

    @Test
    void conversationIdWorksOnlyInItsOriginalSession() throws Exception {
        var session = new MockHttpSession();
        var race = new MarathonRecommendationCandidate();
        race.setMarathonId(248L);
        race.setName("경주 벚꽃");
        when(marathonChatService.answer("추천")).thenReturn(
            new MarathonChatResponse("목록", null, List.of(race), null, null));
        when(marathonChatService.answer(eq("첫 번째"), argThat(context ->
            context.ordered().getFirst().getMarathonId() == 248L))).thenReturn(
            new MarathonChatResponse("경주 벚꽃", null, null, null, null));
        when(marathonChatService.answer("첫 번째")).thenReturn(
            new MarathonChatResponse("대회명을 알려주세요", null, null, null, null));
        var initial = mockMvc.perform(post("/ai/marathons/chat").session(session)
                .contentType(MediaType.APPLICATION_JSON).content("{\"message\":\"추천\"}"))
            .andExpect(status().isOk()).andReturn().getResponse();
        String id = new tools.jackson.databind.ObjectMapper().readTree(initial.getContentAsByteArray())
            .get("conversationId").asString();
        String followUp = "{\"message\":\"첫 번째\",\"conversationId\":\"" + id + "\"}";
        mockMvc.perform(post("/ai/marathons/chat").session(session)
                .contentType(MediaType.APPLICATION_JSON).content(followUp))
            .andExpect(jsonPath("$.answer").value("경주 벚꽃"))
            .andExpect(jsonPath("$.conversationId").value(id));
        mockMvc.perform(post("/ai/marathons/chat").session(new MockHttpSession())
                .contentType(MediaType.APPLICATION_JSON).content(followUp))
            .andExpect(jsonPath("$.answer").value("대회명을 알려주세요"));
    }

    @Test
    void allowedSelectedComparisonStillCallsExistingComparisonPath() throws Exception {
        when(intentClassifier.classify(eq("두 대회 참가비와 코스 비교해 줘"), nullable(MarathonChatContext.class),
                eq(true), eq(2))).thenReturn(MarathonIntentDecision.allow(Category.MARATHON_COMPARISON));
        when(marathonChatService.comparePicks("두 대회 참가비와 코스 비교해 줘", List.of(10L, 20L)))
                .thenReturn(new MarathonChatResponse("비교 결과", null, List.of(), List.of(), null));

        mockMvc.perform(post("/ai/marathons/chat")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"message\":\"두 대회 참가비와 코스 비교해 줘\",\"comparisonIds\":[10,20]}"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.answer").value("비교 결과"));

        verify(marathonChatService).comparePicks("두 대회 참가비와 코스 비교해 줘", List.of(10L, 20L));
        verify(marathonChatService, never()).answer(anyString());
    }

    @Test
    void clarifyDoesNotCallAnswerAndPreservesConversationId() throws Exception {
        when(intentClassifier.classify(eq("추천해 줘"), nullable(MarathonChatContext.class), eq(false), eq(0)))
                .thenReturn(MarathonIntentDecision.clarify());

        mockMvc.perform(post("/ai/marathons/chat")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"message\":\"추천해 줘\"}"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.answer").value(org.hamcrest.Matchers.containsString("어떤 지역")))
            .andExpect(jsonPath("$.conversationId").isNotEmpty());

        verify(marathonChatService, never()).answer(anyString());
        verify(marathonChatService, never()).comparePicks(anyString(), org.mockito.ArgumentMatchers.anyList());
    }

    @Test
    void shortReplyToClarificationIsClassifiedWithPendingContextAndThenClearsIt() throws Exception {
        var session = new MockHttpSession();
        when(intentClassifier.classify(eq("추천해 줘"), nullable(MarathonChatContext.class), eq(false), eq(0)))
                .thenReturn(MarathonIntentDecision.clarify());

        var first = mockMvc.perform(post("/ai/marathons/chat").session(session)
                .contentType(MediaType.APPLICATION_JSON).content("{\"message\":\"추천해 줘\"}"))
            .andExpect(status().isOk()).andReturn().getResponse();
        String id = new tools.jackson.databind.ObjectMapper().readTree(first.getContentAsByteArray())
                .get("conversationId").asString();

        @SuppressWarnings("unchecked")
        var conversations = (java.util.LinkedHashMap<String, com.enjoytrip.web.service.ChatHistory.Guest>)
                session.getAttribute(AIController.CONVERSATIONS);
        var pending = conversations.get(id).context();
        org.junit.jupiter.api.Assertions.assertEquals(
                "어떤 지역, 개최 시기 또는 참가 종목의 마라톤 대회를 찾으시나요? 예: 서울에서 열리는 10km 대회를 추천해 줘.",
                pending.pendingClarification());

        when(intentClassifier.classify(eq("서울"), argThat(context -> context != null
                && context.pendingClarification() != null), eq(false), eq(0)))
                .thenReturn(MarathonIntentDecision.allow(Category.MARATHON_SEARCH));
        when(marathonChatService.answer(eq("서울"), argThat(context -> context != null
                && context.pendingClarification() != null)))
                .thenReturn(new MarathonChatResponse("서울 대회 검색 결과", null, List.of(), List.of(), null));

        mockMvc.perform(post("/ai/marathons/chat").session(session)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"message\":\"서울\",\"conversationId\":\"" + id + "\"}"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.answer").value("서울 대회 검색 결과"));

        org.junit.jupiter.api.Assertions.assertNull(conversations.get(id).context().pendingClarification());
    }

    @Test
    void rejectedGeneralQuestionDoesNotCallAnswerAndPreservesConversationId() throws Exception {
        when(intentClassifier.classify(eq("CPU 스케줄링 설명"), nullable(MarathonChatContext.class),
                eq(false), eq(0))).thenReturn(MarathonIntentDecision.reject(Category.GENERAL_OFF_TOPIC));
        var session = new MockHttpSession();

        var result = mockMvc.perform(post("/ai/marathons/chat").session(session)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"message\":\"CPU 스케줄링 설명\"}"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.answer").value("런슐랭 가이드는 마라톤 대회 추천 및 참가 정보 안내를 위한 서비스입니다. 대회 일정, 참가비, 코스, 후기 및 대회 비교와 관련된 질문을 입력해 주세요."))
            .andExpect(jsonPath("$.conversationId").isNotEmpty())
            .andReturn();

        String id = new tools.jackson.databind.ObjectMapper().readTree(result.getResponse().getContentAsByteArray())
                .get("conversationId").asString();
        verify(marathonChatService, never()).answer(anyString());
        verify(marathonChatService, never()).comparePicks(anyString(), org.mockito.ArgumentMatchers.anyList());
        verify(intentClassifier).classify(eq("CPU 스케줄링 설명"), nullable(MarathonChatContext.class), eq(false), eq(0));
        @SuppressWarnings("unchecked")
        var conversations = (java.util.LinkedHashMap<String, com.enjoytrip.web.service.ChatHistory.Guest>)
                session.getAttribute(AIController.CONVERSATIONS);
        org.junit.jupiter.api.Assertions.assertEquals(id, conversations.keySet().iterator().next());
        org.junit.jupiter.api.Assertions.assertEquals(1, conversations.get(id).turns().size());
        org.junit.jupiter.api.Assertions.assertNull(conversations.get(id).context().previousQuestion());
    }

    @Test
    void rejectedComparisonDoesNotCallComparePicks() throws Exception {
        when(intentClassifier.classify(eq("비교해서 Java 코드를 작성해 줘"), nullable(MarathonChatContext.class),
                eq(true), eq(2))).thenReturn(MarathonIntentDecision.reject(Category.GENERAL_OFF_TOPIC));

        mockMvc.perform(post("/ai/marathons/chat")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"message\":\"비교해서 Java 코드를 작성해 줘\",\"comparisonIds\":[10,20]}"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.answer").value(org.hamcrest.Matchers.containsString("마라톤 대회 추천")));

        verify(marathonChatService, never()).comparePicks(anyString(), org.mockito.ArgumentMatchers.anyList());
        verify(marathonChatService, never()).answer(anyString());
    }

    @Test
    void classifierFailureFailsClosedWithoutCallingAnswerOrTools() throws Exception {
        when(intentClassifier.classify(eq("부산 마라톤 추천"), nullable(MarathonChatContext.class),
                eq(false), eq(0))).thenThrow(new MarathonIntentClassifier.IntentClassificationException("timeout"));

        mockMvc.perform(post("/ai/marathons/chat")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"message\":\"부산 마라톤 추천\"}"))
            .andExpect(status().isServiceUnavailable())
            .andExpect(jsonPath("$.message").value(org.hamcrest.Matchers.containsString("의도를 확인")));

        verify(marathonChatService, never()).answer(anyString());
        verify(marathonChatService, never()).comparePicks(anyString(), org.mockito.ArgumentMatchers.anyList());
    }

    @Test
    void rejectionInExistingGuestConversationPreservesPreviousRecommendationsAndContext() throws Exception {
        var session = new MockHttpSession();
        var candidate = new MarathonRecommendationCandidate();
        candidate.setMarathonId(77L);
        candidate.setName("부산 바다 마라톤");
        when(marathonChatService.answer("부산 마라톤 추천")).thenReturn(
                new MarathonChatResponse("추천 결과", null, List.of(candidate), List.of(), null));
        when(intentClassifier.classify(eq("일반 수학 문제 풀어줘"), org.mockito.ArgumentMatchers.any(MarathonChatContext.class),
                eq(false), eq(0))).thenReturn(MarathonIntentDecision.reject(Category.GENERAL_OFF_TOPIC));

        var initial = mockMvc.perform(post("/ai/marathons/chat").session(session)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"message\":\"부산 마라톤 추천\"}"))
            .andExpect(status().isOk()).andReturn().getResponse();
        String id = new tools.jackson.databind.ObjectMapper().readTree(initial.getContentAsByteArray())
                .get("conversationId").asString();

        mockMvc.perform(post("/ai/marathons/chat").session(session)
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"message\":\"일반 수학 문제 풀어줘\",\"conversationId\":\"" + id + "\"}"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.answer").value(org.hamcrest.Matchers.containsString("런슐랭 가이드")))
            .andExpect(jsonPath("$.recommendations[0].name").value("부산 바다 마라톤"));

        @SuppressWarnings("unchecked")
        var conversations = (java.util.LinkedHashMap<String, com.enjoytrip.web.service.ChatHistory.Guest>)
                session.getAttribute(AIController.CONVERSATIONS);
        var saved = conversations.get(id);
        org.junit.jupiter.api.Assertions.assertEquals(2, saved.turns().size());
        org.junit.jupiter.api.Assertions.assertEquals("부산 마라톤 추천", saved.context().previousQuestion());
        org.junit.jupiter.api.Assertions.assertEquals("부산 바다 마라톤",
                saved.response().recommendations().getFirst().getName());
        verify(marathonChatService, never()).answer("일반 수학 문제 풀어줘");
    }

    @Test
    void rejectedMemberTurnPreservesContextAndRecommendationData() throws Exception {
        var session = new MockHttpSession();
        session.setAttribute("memberId", 7L);
        session.setAttribute("csrf", "test");
        session.setAttribute("version", 2L);
        when(members.account(7L)).thenReturn(new com.enjoytrip.web.model.MemberAccount(
                7L, "runner@example.org", "runner", "서울", "unused", 2L));
        when(members.preferences(7L)).thenReturn(null);
        var context = new MarathonChatContext(List.of(), List.of(), null, "서울 마라톤 추천");
        var oldRace = new MarathonRecommendationCandidate();
        oldRace.setMarathonId(301L);
        oldRace.setName("서울 마라톤");
        var storedResponse = new MarathonChatResponse("기존 추천", null, List.of(oldRace), List.of(), null, "room-1");
        when(history.context(7L, "room-1")).thenReturn(context);
        when(history.response(7L, "room-1")).thenReturn(storedResponse);
        when(intentClassifier.classify(eq("CPU 스케줄링 설명"), eq(context), eq(false), eq(0)))
                .thenReturn(MarathonIntentDecision.reject(Category.GENERAL_OFF_TOPIC));

        mockMvc.perform(post("/ai/marathons/chat").session(session).header("X-CSRF-Token", "test")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"message\":\"CPU 스케줄링 설명\",\"conversationId\":\"room-1\"}"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.answer").value(org.hamcrest.Matchers.containsString("런슐랭 가이드")))
            .andExpect(jsonPath("$.recommendations[0].name").value("서울 마라톤"));

        verify(history).appendTurn(eq(7L), eq("room-1"), org.mockito.ArgumentMatchers.any(),
                eq(context), org.mockito.ArgumentMatchers.argThat(response -> response.answer().contains("런슐랭 가이드")
                        && response.recommendations().getFirst().getName().equals("서울 마라톤")));
        verify(history).response(7L, "room-1");
        verify(history, never()).save(org.mockito.ArgumentMatchers.anyLong(),
                org.mockito.ArgumentMatchers.any(), org.mockito.ArgumentMatchers.any(),
                org.mockito.ArgumentMatchers.anyList(), org.mockito.ArgumentMatchers.anyBoolean());
        verify(marathonChatService, never()).answer(anyString());
    }

    @Test
    void travelChatRemainsCompatible() throws Exception {
        when(travelChatService.answer("부산 여행지")).thenReturn("해운대를 추천해요.");

        mockMvc.perform(post("/ai/chat")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"message\":\"부산 여행지\"}"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.answer").value("해운대를 추천해요."));
    }

    @Test
    void personalizedRequestsUseOnlyTheCurrentSession() throws Exception {
        var session = new MockHttpSession();
        var body = "{\"message\":\"추천\",\"personalized\":true}";
        mockMvc.perform(post("/ai/marathons/chat").session(session)
                .contentType(MediaType.APPLICATION_JSON).content(body)).andExpect(status().isBadRequest());
        session.setAttribute("memberId", 7L);
        session.setAttribute("csrf", "test");
        session.setAttribute("version", 1L);
        when(members.account(7L)).thenReturn(new com.enjoytrip.web.model.MemberAccount(
                7L, "runner@example.org", "runner", "서울", "unused", 2L));
        mockMvc.perform(post("/ai/marathons/chat").session(session).header("X-CSRF-Token","test")
                .contentType(MediaType.APPLICATION_JSON).content(body)).andExpect(status().isUnauthorized());
        org.mockito.Mockito.verifyNoInteractions(marathonChatService);
        session.setAttribute("version", 2L);
        var prefs = com.enjoytrip.web.model.RunningPreferences.from(java.util.Map.of("goal", "FINISH"));
        when(members.preferences(7L)).thenReturn(prefs);
        when(marathonChatService.personalized(prefs)).thenReturn(
                new MarathonChatResponse("맞춤 결과", null, List.of(), null, null));
        mockMvc.perform(post("/ai/marathons/chat").session(session).header("X-CSRF-Token","test")
                .contentType(MediaType.APPLICATION_JSON).content(body))
                .andExpect(status().isOk()).andExpect(jsonPath("$.answer").value("맞춤 결과"));
        verify(intentClassifier, never()).classify(anyString(), nullable(MarathonChatContext.class),
                anyBoolean(), anyInt());
    }

    @Test
    void savedRecommendationsAndContextRoundTrip() {
        var json = new tools.jackson.databind.ObjectMapper();
        var race = new MarathonRecommendationCandidate();
        race.setMarathonId(1L);
        race.setName("서울");
        race.setStartDate(LocalDate.of(2027, 3, 1));
        var response = new MarathonChatResponse("추천", null, List.of(race), null, null, "room");
        var context = com.enjoytrip.web.model.MarathonChatContext.next(null, "질문", response);
        var restored = json.readValue(json.writeValueAsString(response), MarathonChatResponse.class);
        var state = json.readValue(json.writeValueAsString(context), com.enjoytrip.web.model.MarathonChatContext.class);
        org.junit.jupiter.api.Assertions.assertEquals("서울", restored.recommendations().getFirst().getName());
        org.junit.jupiter.api.Assertions.assertEquals(1L, state.ordered().getFirst().getMarathonId());
    }
}
