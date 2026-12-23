package com.enjoytrip.web.controller;

import static org.mockito.Mockito.when;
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
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.model.MarathonChatResponse;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.service.MarathonChatService;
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

    private MockMvc mockMvc;

    @BeforeEach
    void setUp() {
        mockMvc = MockMvcBuilders.standaloneSetup(
            new AIController(travelChatService, marathonChatService, reviewSummary, members, history)).build();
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
    void marathonChatReturnsErrorMessageOnResponseStatusException() throws Exception {
        when(marathonChatService.answer("   "))
            .thenThrow(new ResponseStatusException(HttpStatus.BAD_REQUEST, "질문을 1~500자로 입력해 주세요."));

        mockMvc.perform(post("/ai/marathons/chat")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"message\":\"   \"}"))
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.message").value("질문을 1~500자로 입력해 주세요."));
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
