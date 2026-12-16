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
import com.enjoytrip.web.service.MarathonReviewSummaryService;
import com.enjoytrip.web.service.TravelChatService;

@RestController
@RequestMapping("/ai")
public class AIController {
    public record ChatRequest(String message) {}
    public record MarathonChatRequest(String message, String conversationId) {}
    private static final String CONVERSATIONS = AIController.class.getName() + ".conversations";
    private static final int MAX_CONVERSATIONS = 16;
    public record ChatResponse(String answer) {}
    private final TravelChatService travelChat;
    private final MarathonChatService marathonChat;
    private final MarathonReviewSummaryService reviewSummary;

    public AIController(TravelChatService travelChat, MarathonChatService marathonChat,
        MarathonReviewSummaryService reviewSummary) {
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
        var response = previous == null ? marathonChat.answer(request.message())
            : marathonChat.answer(request.message(), previous);
        var context = MarathonChatContext.next(previous, request.message(), response);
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
