package com.enjoytrip.web.service;

import java.util.HashSet;
import java.util.List;
import java.util.Set;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.model.MarathonChatResponse;
import com.enjoytrip.web.model.MarathonChatContext;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.tool.MarathonTools;

@Service
public class MarathonChatService {

    private final ChatClient chat;
    private final MarathonService marathonService;
    private final MarathonReviewSummaryService reviewService;
    private static final int MAX_RECOMMENDATIONS = 10;

    public MarathonChatService(
        MarathonService marathonService,
        MarathonReviewSummaryService reviewService,
        ChatClient.Builder builder, @Value("classpath:prompts/marathon-recommendation.txt") Resource prompt){
        this.marathonService = marathonService;
        this.reviewService = reviewService;
        this.chat = builder.defaultSystem(prompt).build();
    }

    public MarathonChatResponse answer(String question) {
        return answer(question, null);
    }

    public MarathonChatResponse answer(String question, MarathonChatContext previous) {
        if(question == null || question.isBlank() || question.length() > 500) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                "질문을 1~500자로 입력해 주세요.");
        }

        MarathonTools tools = new MarathonTools(marathonService, reviewService);
        if (previous != null) tools.usePreviousResults(previous.ordered());
        String input = previous == null ? question : previous.withQuestion(question);
        String answer = chat.prompt().user(input).tools(tools).call().content();

        MarathonRecommendationCriteria criteria = tools.getLastCriteria();
        List<MarathonRecommendationCandidate> recommendations = filterRecommendations(criteria, tools.getLastCandidates());
        
        return new MarathonChatResponse(answer, criteria, recommendations, tools.getReviewCards(),
            tools.getReviewRecommendations());
    }

    private List<MarathonRecommendationCandidate> filterRecommendations(MarathonRecommendationCriteria criteria,
        List<MarathonRecommendationCandidate> candidates){
        if(criteria == null || candidates == null || candidates.isEmpty()) {
            return List.of();
        }
        
        if(criteria.courseType() != null) {
            return candidates.stream().limit(MAX_RECOMMENDATIONS).toList();
        }

        Set<Long> seenMarathonIds = new HashSet<>();
        return candidates.stream()
        .filter(candidate -> seenMarathonIds.add(candidate.getMarathonId()))
        .limit(MAX_RECOMMENDATIONS)
        .toList();
    }
}
