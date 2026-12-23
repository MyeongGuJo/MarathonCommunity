package com.enjoytrip.web.controller;

import static org.mockito.Mockito.*;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

import java.util.Map;
import com.enjoytrip.web.dao.MarathonBookmarkDao;
import java.util.List;
import com.enjoytrip.web.service.ChatHistory;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockHttpSession;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import com.enjoytrip.web.model.MemberAccount;
import com.enjoytrip.web.model.RunningPreferences;
import com.enjoytrip.web.service.MemberService;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

class MemberPreferencesTest {
    private final MarathonBookmarkDao bookmarks = mock(MarathonBookmarkDao.class);
    private final MemberService service = mock(MemberService.class);
    private final MemberAccount user = new MemberAccount(7L, "test@example.com", "러너", "서울", "unused", 1L);
    private final MockHttpSession session = new MockHttpSession();
    private MockMvc mvc;
    private final ChatHistory history = mock(ChatHistory.class);

    @BeforeEach
    void setup() {
        mvc = MockMvcBuilders.standaloneSetup(new MemberController(service, null, history, bookmarks)).build();
        session.setAttribute("csrf", "token");
        session.setAttribute("memberId", 7L);
        session.setAttribute("version", 1L);
        when(service.account(7L)).thenReturn(user);
    }

    @Test
    void calendarUsesSessionOwnerAndCsrf() throws Exception {
        String path = "/api/members/me/bookmarks";
        mvc.perform(get(path)).andExpect(status().isUnauthorized());
        mvc.perform(put(path + "/3").session(session)).andExpect(status().isForbidden());
        verifyNoInteractions(bookmarks);
        when(bookmarks.list(7L)).thenReturn(List.of(3L), List.of(3L), List.of());
        mvc.perform(put(path + "/3").session(session).header("X-CSRF-Token", "token"))
            .andExpect(status().isOk());
        verify(bookmarks).save(7L, 3L);
        mvc.perform(get(path).session(session)).andExpect(jsonPath("$[0]").value(3));
        mvc.perform(delete(path + "/3").session(session).header("X-CSRF-Token", "token"))
            .andExpect(jsonPath("$").isEmpty());
        verify(bookmarks).remove(7L, 3L);
    }

    @Test
    void legacySignupCanSkipTheSurvey() throws Exception {
        when(service.register(user.email(), user.name(), "password123", RunningPreferences.from(Map.of())))
                .thenReturn(user);
        mvc.perform(post("/api/members/signup").session(session).header("X-CSRF-Token", "token")
                .param("email", user.email()).param("name", user.name()).param("password", "password123"))
                .andExpect(status().isOk()).andExpect(jsonPath("$.id").value(7));
    }

    @Test
    void signupAcceptsOptionalSelections() throws Exception {
        var expected = new RunningPreferences("NEW", "10K", "수도권", "FINISH", true, false, true);
        when(service.register(user.email(), user.name(), "password123", expected)).thenReturn(user);
        mvc.perform(post("/api/members/signup").session(session).header("X-CSRF-Token", "token")
                .param("email", user.email()).param("name", user.name()).param("password", "password123")
                .param("experience", "NEW").param("courseType", "10K").param("goal", "FINISH")
                .param("preferredRegion", "수도권").param("beginner", "true").param("scenery", "true"))
                .andExpect(status().isOk()).andExpect(jsonPath("$.id").value(7));
    }

    @Test
    void requiresSessionAndCsrfAndRejectsUnsupportedValues() throws Exception {
        mvc.perform(get("/api/members/preferences")).andExpect(status().isUnauthorized());
        mvc.perform(post("/api/members/preferences").session(session)).andExpect(status().isForbidden());
        mvc.perform(post("/api/members/preferences").session(session).header("X-CSRF-Token", "token")
                .param("courseType", "invalid")).andExpect(status().isBadRequest());
        verify(service, never()).savePreferences(anyLong(), any());
    }

    @Test
    void preferencesAreScopedToAuthenticatedMember() throws Exception {
        var prefs = RunningPreferences.from(Map.of("goal", "TRAVEL", "scenery", "true"));
        mvc.perform(get("/api/members/preferences").session(session))
                .andExpect(status().isOk()).andExpect(content().json("{}"));
        mvc.perform(post("/api/members/preferences").session(session).header("X-CSRF-Token", "token")
                .param("memberId", "42").param("goal", "TRAVEL").param("scenery", "true"))
                .andExpect(status().isOk());
        verify(service).savePreferences(7L, prefs);
        when(service.preferences(7L)).thenReturn(prefs);
        mvc.perform(get("/api/members/preferences").session(session).param("memberId", "42"))
                .andExpect(jsonPath("$.goal").value("TRAVEL")).andExpect(jsonPath("$.scenery").value(true));
    }

    @Test
    void loginTransfersGuestChatsOnce() throws Exception {
        session.removeAttribute("memberId");
        var guest = new ChatHistory.Guest(null, null, List.of(new ChatHistory.Turn("질문", "답변")));
        session.setAttribute(AIController.CONVERSATIONS, Map.of("room", guest));
        when(service.login(user.email(), "password123")).thenReturn(user);
        var result = mvc.perform(post("/api/members/login").session(session).header("X-CSRF-Token", "token")
            .param("email", user.email()).param("password", "password123")).andExpect(status().isOk()).andReturn();
        var signedIn = (MockHttpSession) result.getRequest().getSession(false);
        mvc.perform(get("/api/members/chats").session(signedIn)).andExpect(status().isOk());
        verify(history).migrate(7L, List.of(guest));
    }

    @Test
    void chatHistoryPreservesResponseStatusCodesAndHandlesValidRequests() throws Exception {
        var detail = new ChatHistory.Detail(List.of(new ChatHistory.Turn("질문", "답변")), null);
        when(history.detail(7L, "room-1")).thenReturn(detail);
        when(history.detail(7L, "missing")).thenThrow(new ResponseStatusException(HttpStatus.NOT_FOUND));
        doThrow(new ResponseStatusException(HttpStatus.BAD_REQUEST))
            .when(history).rename(7L, "room-1", " ");
        doThrow(new ResponseStatusException(HttpStatus.NOT_FOUND, "대화를 찾을 수 없습니다."))
            .when(history).delete(7L, "missing");

        mvc.perform(get("/api/members/chats/room-1").session(session))
            .andExpect(status().isOk())
            .andExpect(jsonPath("$.turns[0].question").value("질문"));

        mvc.perform(get("/api/members/chats/missing").session(session))
            .andExpect(status().isNotFound())
            .andExpect(jsonPath("$.message").value(""));

        mvc.perform(post("/api/members/chats/room-1").session(session).header("X-CSRF-Token", "token")
                .param("title", " "))
            .andExpect(status().isBadRequest())
            .andExpect(jsonPath("$.message").value(""));

        mvc.perform(post("/api/members/chats/room-1").session(session).header("X-CSRF-Token", "token")
                .param("title", "새 제목"))
            .andExpect(status().isOk());
        verify(history).rename(7L, "room-1", "새 제목");

        mvc.perform(delete("/api/members/chats/room-1").session(session).header("X-CSRF-Token", "token"))
            .andExpect(status().isOk());
        verify(history).delete(7L, "room-1");

        mvc.perform(delete("/api/members/chats/missing").session(session).header("X-CSRF-Token", "token"))
            .andExpect(status().isNotFound())
            .andExpect(jsonPath("$.message").value("대화를 찾을 수 없습니다."));
    }
}
