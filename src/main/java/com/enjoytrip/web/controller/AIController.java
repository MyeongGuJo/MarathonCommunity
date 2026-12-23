package com.enjoytrip.web.controller;
import com.enjoytrip.web.service.ChatHistory;
import com.enjoytrip.web.service.ChatHistory.Guest;
import com.enjoytrip.web.service.ChatHistory.Turn;
import java.util.List;
import java.util.Map;
import java.util.LinkedHashMap;
import java.util.UUID;
import jakarta.servlet.http.HttpSession;
import org.springframework.web.util.WebUtils;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.model.MarathonChatResponse;
import com.enjoytrip.web.model.MarathonChatContext;
import com.enjoytrip.web.model.MarathonReviewSummaryResponse;
import com.enjoytrip.web.service.MarathonChatService;
import com.enjoytrip.web.service.MemberService;
import com.enjoytrip.web.model.RunningPreferences;
import org.springframework.http.HttpStatus;
import com.enjoytrip.web.service.MarathonReviewSummaryService;
import com.enjoytrip.web.service.TravelChatService;

@RestController
@RequestMapping("/ai")
public class AIController {
    public record ChatRequest(String message) {}
    public record MarathonChatRequest(String message, String conversationId, Boolean personalized, java.util.List<Long> comparisonIds) {}
    static final String CONVERSATIONS = AIController.class.getName() + ".conversations";
    private static final int MAX_CONVERSATIONS = 8;
    public record ChatResponse(String answer) {}
    private final MemberService members;
    private final ChatHistory history;
    private final TravelChatService travelChat;
    private final MarathonChatService marathonChat;
    private final MarathonReviewSummaryService reviewSummary;

    public AIController(TravelChatService travelChat, MarathonChatService marathonChat,
        MarathonReviewSummaryService reviewSummary, MemberService members, ChatHistory history) {
        this.history = history;
        this.members = members;
        this.travelChat = travelChat;
        this.marathonChat = marathonChat;
        this.reviewSummary = reviewSummary;
    }

    @PostMapping("/chat")
    public ChatResponse chat(@RequestBody ChatRequest request) {
        return new ChatResponse(travelChat.answer(request.message()));
    }
    
    @PostMapping("/marathons/chat")
    public MarathonChatResponse marathonChat(@RequestBody MarathonChatRequest request, HttpSession session,
            @org.springframework.web.bind.annotation.RequestHeader(value="X-CSRF-Token", required=false) String token) {
        if ((session.getAttribute("memberId") != null || token != null)
                && (token == null || !token.equals(session.getAttribute("csrf")))) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "로그인 상태가 변경됐어요. 새로고침해 주세요.");
        }
        Long owner = null;
        RunningPreferences prefs = null;
        if (session.getAttribute("memberId") instanceof Long memberId) {
            var account = members.account(memberId);
            if (account == null || !java.util.Objects.equals(session.getAttribute("version"), account.version()))
                throw new ResponseStatusException(HttpStatus.UNAUTHORIZED);
            owner = memberId;
            prefs = members.preferences(memberId);
        }
        String id = request.conversationId();
        var conversations = owner == null ? conversations(session) : null;
        Guest guest = null;
        MarathonChatContext previous = null;
        if (owner == null) {
            synchronized (conversations) {
                guest = conversations.get(id);
            }
            if (guest != null) previous = guest.context();
        } else if (id != null) {
            previous = history.context(owner, id);
        }
        if (previous == null) id = UUID.randomUUID().toString();
        MarathonChatResponse response;
        if (request.comparisonIds() != null) {
            response = marathonChat.comparePicks(request.message(), request.comparisonIds());
        } else if (Boolean.TRUE.equals(request.personalized())) {
            if (prefs == null) throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "로그인 후 러닝 취향을 먼저 설정해 주세요.");
            response = marathonChat.personalized(prefs);
        } else if (prefs != null) {
            response = marathonChat.answer(request.message(), previous, prefs);
        } else {
            response = previous == null ? marathonChat.answer(request.message())
                    : marathonChat.answer(request.message(), previous);
        }
        var context = MarathonChatContext.next(previous, Boolean.TRUE.equals(request.personalized()) ? "내 취향으로 추천해줘" : request.message(), response);
        var result = response.withConversationId(id);
        var turn = new Turn(request.message(), result.answer());
        if (owner != null) {
            history.save(owner, context, result, List.of(turn), previous == null);
        } else {
            synchronized (conversations) {
                var turns = guest == null ? new java.util.ArrayList<Turn>() : guest.turns();
                turns.add(turn);
                conversations.put(id, new Guest(context, result, turns));
                if (conversations.size() > MAX_CONVERSATIONS) conversations.pollFirstEntry();
            }
        }
        return result;
    }
    @SuppressWarnings("unchecked")
    private LinkedHashMap<String, Guest> conversations(HttpSession session) {
        synchronized (WebUtils.getSessionMutex(session)) {
            var saved = session.getAttribute(CONVERSATIONS);
            if (saved != null) return (LinkedHashMap<String, Guest>) saved;
            var created = new LinkedHashMap<String, Guest>(16, 0.75f, true);
            session.setAttribute(CONVERSATIONS, created);
            return created;
        }
    }

    @PostMapping("/marathons/{id}/reviews/summary")
    public MarathonReviewSummaryResponse summarizeReviews(@PathVariable("id") long id) {
        return reviewSummary.summarizeReviews(id);
    }

    @ExceptionHandler(ResponseStatusException.class)
    public ResponseEntity<Map<String, String>> handleChatError(ResponseStatusException error) {
        return ResponseEntity.status(error.getStatusCode()).body(Map.of("message", error.getReason() != null ? error.getReason() : ""));
    }
}
