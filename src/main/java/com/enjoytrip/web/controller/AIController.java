package com.enjoytrip.web.controller;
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
    private static final String CONVERSATIONS = AIController.class.getName() + ".conversations";
    private static final int MAX_CONVERSATIONS = 16;
    public record ChatResponse(String answer) {}
    private final MemberService members;
    private final TravelChatService travelChat;
    private final MarathonChatService marathonChat;
    private final MarathonReviewSummaryService reviewSummary;

    public AIController(TravelChatService travelChat, MarathonChatService marathonChat,
        MarathonReviewSummaryService reviewSummary, MemberService members) {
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
    public MarathonChatResponse marathonChat(@RequestBody MarathonChatRequest request, HttpSession session) {
        var conversations = conversations(session);
        MarathonChatContext previous;
        synchronized (conversations) {
            previous = conversations.get(request.conversationId());
        }
        String id = previous == null ? UUID.randomUUID().toString() : request.conversationId();
        RunningPreferences prefs = null;
        if (session.getAttribute("memberId") instanceof Long memberId) {
            var account = members.account(memberId);
            if (account != null && java.util.Objects.equals(session.getAttribute("version"), account.version())) {
                prefs = members.preferences(memberId);
            }
        }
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
        synchronized (conversations) {
            conversations.put(id, context);
            if (conversations.size() > MAX_CONVERSATIONS) conversations.pollFirstEntry();
        }
        return response.withConversationId(id);
    }

    @SuppressWarnings("unchecked")
    private LinkedHashMap<String, MarathonChatContext> conversations(HttpSession session) {
        synchronized (WebUtils.getSessionMutex(session)) {
            var saved = session.getAttribute(CONVERSATIONS);
            if (saved != null) return (LinkedHashMap<String, MarathonChatContext>) saved;
            var created = new LinkedHashMap<String, MarathonChatContext>(16, 0.75f, true);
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
        return ResponseEntity.status(error.getStatusCode()).body(Map.of("message", error.getReason()));
    }
}
