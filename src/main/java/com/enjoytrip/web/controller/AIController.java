package com.enjoytrip.web.controller;
import java.util.Map;

import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.model.MarathonChatResponse;
import com.enjoytrip.web.model.MarathonReviewSummaryResponse;
import com.enjoytrip.web.service.MarathonChatService;
import com.enjoytrip.web.service.MarathonReviewSummaryService;
import com.enjoytrip.web.service.TravelChatService;

@RestController
@RequestMapping("/ai")
public class AIController {
    public record ChatRequest(String message) {}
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
    public MarathonChatResponse marathonChat(@RequestBody ChatRequest request) {
        return marathonChat.answer(request.message());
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
