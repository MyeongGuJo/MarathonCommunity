package com.enjoytrip.web.controller;

import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.LocalDate;
import java.util.List;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.model.MarathonSchedule;
import com.enjoytrip.web.model.RunningPreferences;
import com.enjoytrip.web.service.RunnerRecommendations.Priority;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;

import com.enjoytrip.web.model.BoardPage;
import com.enjoytrip.web.model.BoardPost;
import com.enjoytrip.web.model.MarathonCourse;
import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonEdition;
import com.enjoytrip.web.model.MarathonSummary;
import com.enjoytrip.web.model.MarathonStatusOverride;
import com.enjoytrip.web.service.BoardService;
import com.enjoytrip.web.service.MarathonService;

@ExtendWith(MockitoExtension.class)
class MarathonControllerTest {

    @Mock
    private MarathonService marathonService;

    @Mock
    private BoardService boardService;

    private MockMvc mockMvc;

    @BeforeEach
    void setUp() {
        mockMvc = MockMvcBuilders.standaloneSetup(new MarathonController(marathonService, boardService)).build();
    }

    @Test
    void nameSearchReturnsAllMatchingCandidates() throws Exception {
        MarathonSummary first = new MarathonSummary();
        first.setStatusOverride(MarathonStatusOverride.POSTPONED);
        first.setMarathonId(465L);
        first.setName("2026 경주 국제 마라톤");
        MarathonSummary second = new MarathonSummary();
        second.setMarathonId(248L);
        second.setName("제33회 경주 벚꽃 마라톤대회");
        when(marathonService.searchMarathonsByName("경주")).thenReturn(List.of(first, second));

        mockMvc.perform(get("/api/marathons/search").param("name", "경주"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.length()").value(2))
            .andExpect(jsonPath("$[0].status").value("POSTPONED"))
            .andExpect(jsonPath("$[0].marathonId").value(465))
            .andExpect(jsonPath("$[1].name").value(second.getName()));
    }

    @Test
    void optionsEndpointRemainsAvailable() throws Exception {
        MarathonSummary summary = new MarathonSummary();
        summary.setMarathonId(1L);
        summary.setName("2026 서울 라이프 마라톤");
        summary.setEventDate(LocalDate.of(2026, 5, 2));
        summary.setCourseTypes(List.of("FULL", "HALF", "10K"));

        MarathonSummary noCourseSummary = new MarathonSummary();
        noCourseSummary.setMarathonId(2L);
        noCourseSummary.setName("2026 코스 미정 마라톤");
        when(marathonService.findOptions()).thenReturn(List.of(summary, noCourseSummary));

        mockMvc.perform(get("/api/marathons/options"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$[0].marathonId").value(1))
            .andExpect(jsonPath("$[0].name").value("2026 서울 라이프 마라톤"))
            .andExpect(jsonPath("$[0].courseTypes.length()").value(3))
            .andExpect(jsonPath("$[0].courseTypes[0]").value("FULL"))
            .andExpect(jsonPath("$[0].courseTypes[1]").value("HALF"))
            .andExpect(jsonPath("$[0].courseTypes[2]").value("10K"))
            .andExpect(jsonPath("$[1].marathonId").value(2))
            .andExpect(jsonPath("$[1].courseTypes.length()").value(0));
    }

    @Test
    void detailEndpointReturnsMarathonAndCourses() throws Exception {
        MarathonCourse half = new MarathonCourse();
        half.setCourseId(10L);
        half.setRawName("HALF");
        half.setCourseType("HALF");
        half.setPrice(40000);

        MarathonCourse unpriced = new MarathonCourse();
        unpriced.setCourseId(11L);
        unpriced.setRawName("5km 가족런(2인)");
        unpriced.setCourseType("5K");
        unpriced.setPrice(null);

        MarathonDetail detail = new MarathonDetail();
        detail.setMarathonId(3L);
        detail.setSeriesId("hwaseong");
        detail.setEditionYear(2026);
        detail.setNextEdition(new MarathonEdition(15L, "2027 화성", 2027, null, null, null));
        detail.setName("2026 화성 효 마라톤 대회");
        detail.setStartDate(LocalDate.of(2026, 5, 5));
        detail.setRegion("경기");
        detail.setVenue("화성종합경기타운");
        detail.setOfficialSite("https://hscity-marathon.com");
        detail.setCourses(List.of(half, unpriced));

        when(marathonService.findDetail(3L)).thenReturn(detail);

        mockMvc.perform(get("/api/marathons/3"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.marathonId").value(3))
            .andExpect(jsonPath("$.seriesId").value("hwaseong"))
            .andExpect(jsonPath("$.editionYear").value(2026))
            .andExpect(jsonPath("$.nextEdition.marathonId").value(15))
            .andExpect(jsonPath("$.nextEdition.year").value(2027))
            .andExpect(jsonPath("$.previousEdition").doesNotExist())
            .andExpect(jsonPath("$.name").value("2026 화성 효 마라톤 대회"))
            .andExpect(jsonPath("$.region").value("경기"))
            .andExpect(jsonPath("$.venue").value("화성종합경기타운"))
            .andExpect(jsonPath("$.regStartDate").doesNotExist())
            .andExpect(jsonPath("$.courses.length()").value(2))
            .andExpect(jsonPath("$.courses[0].courseId").value(10))
            .andExpect(jsonPath("$.courses[0].rawName").value("HALF"))
            .andExpect(jsonPath("$.courses[0].courseType").value("HALF"))
            .andExpect(jsonPath("$.courses[0].price").value(40000))
            .andExpect(jsonPath("$.courses[1].courseId").value(11))
            .andExpect(jsonPath("$.courses[1].rawName").value("5km 가족런(2인)"))
            .andExpect(jsonPath("$.courses[1].price").doesNotExist());
    }

    @Test
    void detailEndpointReturns404WhenMarathonNotFound() throws Exception {
        when(marathonService.findDetail(999999L)).thenReturn(null);

        mockMvc.perform(get("/api/marathons/999999"))
            .andExpect(status().isNotFound());
    }

    @Test
    void reviewsEndpointReturnsPostsLinkedToMarathon() throws Exception {
        BoardPost post = new BoardPost();
        post.setPostId(1L);
        post.setMarathonId(3L);
        post.setAuthorName("러너A");
        post.setRegion("경기");
        post.setTitle("화성 효 하프 완주 후기");
        post.setContent("초반엔 평탄하고 후반에 바람이 조금 불었습니다.");

        BoardPage page = new BoardPage(List.of(post), 1, 10, 1, 1, "", "");
        when(marathonService.exists(3L)).thenReturn(true);
        when(boardService.findMarathonReviews(3L, 1)).thenReturn(page);

        mockMvc.perform(get("/api/marathons/3/reviews"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.totalCount").value(1))
            .andExpect(jsonPath("$.posts[0].postId").value(1))
            .andExpect(jsonPath("$.posts[0].marathonId").value(3))
            .andExpect(jsonPath("$.posts[0].title").value("화성 효 하프 완주 후기"));
    }

    @Test
    void reviewsEndpointReturnsEmptyPageWhenNoReviews() throws Exception {
        BoardPage emptyPage = new BoardPage(List.of(), 1, 10, 0, 0, "", "");
        when(marathonService.exists(527L)).thenReturn(true);
        when(boardService.findMarathonReviews(527L, 1)).thenReturn(emptyPage);

        mockMvc.perform(get("/api/marathons/527/reviews"))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.totalCount").value(0))
            .andExpect(jsonPath("$.posts.length()").value(0));
    }

    @Test
    void reviewsEndpointReturns404WhenMarathonDoesNotExist() throws Exception {
        when(marathonService.exists(999999L)).thenReturn(false);

        mockMvc.perform(get("/api/marathons/999999/reviews"))
            .andExpect(status().isNotFound());

        verifyNoInteractions(boardService);
    }

    @Test
    void historyIncludesEarlierEditionsAndAnUndatedFutureRace() throws Exception {
        when(marathonService.findEditions(3L)).thenReturn(List.of(
                new MarathonEdition(1L, "2024 대회", 2024, LocalDate.of(2024, 3, 17), null, null),
                new MarathonEdition(3L, "2027 대회", 2027, null, null, null)));
        mockMvc.perform(get("/api/marathons/3/editions"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].year").value(2024))
                .andExpect(jsonPath("$[1].marathonId").value(3))
                .andExpect(jsonPath("$[1].year").value(2027))
                .andExpect(jsonPath("$[1].startDate").doesNotExist());
    }

    @Test
    void picksUseExplicitFiltersAndThreeDistinctCandidates() throws Exception {
        mockMvc.perform(get("/api/marathons/picks").param("priority", "SCENERY")
                .param("course", "10K").param("region", "수도권")).andExpect(status().isOk());
        org.mockito.Mockito.verify(marathonService).personalized(
                new MarathonRecommendationCriteria("수도권", MarathonSchedule.today().plusDays(1), null, "10K", null, null),
                RunningPreferences.from(java.util.Map.of()), java.util.Set.of(Priority.SCENERY), 3);
    }

    @Test
    void rejectInvalidPickOptions() throws Exception {
        mockMvc.perform(get("/api/marathons/picks").param("priority", "INVALID")).andExpect(status().isBadRequest());
        mockMvc.perform(get("/api/marathons/picks").param("priority", "BEGINNER").param("course", "INVALID"))
                .andExpect(status().isBadRequest());
        verifyNoInteractions(marathonService);
    }
}
