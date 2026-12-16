package com.enjoytrip.web.controller;

import static org.mockito.Mockito.when;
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
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.model.MarathonChatResponse;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.service.MarathonChatService;
import com.enjoytrip.web.service.TravelChatService;

@ExtendWith(MockitoExtension.class)
class AIControllerTest {

    @Mock
    private TravelChatService travelChatService;

    @Mock
    private MarathonChatService marathonChatService;

    private MockMvc mockMvc;

    @BeforeEach
    void setUp() {
        mockMvc = MockMvcBuilders.standaloneSetup(new AIController(travelChatService, marathonChatService)).build();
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
            .thenReturn(new MarathonChatResponse("추천 결과입니다.", criteria, List.of(candidate)));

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
            .thenReturn(new MarathonChatResponse("조건 하나를 알려주세요.", null, null));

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
    void travelChatRemainsCompatible() throws Exception {
        when(travelChatService.answer("부산 여행지")).thenReturn("해운대를 추천해요.");

        mockMvc.perform(post("/ai/chat")
                .contentType(MediaType.APPLICATION_JSON)
                .content("{\"message\":\"부산 여행지\"}"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.answer").value("해운대를 추천해요."));
    }
}
