package com.enjoytrip.web.model;

import java.util.List;
import java.util.Map;
import java.util.LinkedHashMap;

public record MarathonChatResponse(
    String answer,
    MarathonRecommendationCriteria appliedCriteria,
    List<MarathonRecommendationCandidate> recommendations,
    List<ReviewCard> reviewCards,
    List<ReviewRecommendation> reviewRecommendations,
    String conversationId
) {
    public MarathonChatResponse(String answer, MarathonRecommendationCriteria appliedCriteria,
        List<MarathonRecommendationCandidate> recommendations, List<ReviewCard> reviewCards,
        List<ReviewRecommendation> reviewRecommendations) {
        this(answer, appliedCriteria, recommendations, reviewCards, reviewRecommendations, null);
    }

    public MarathonChatResponse withConversationId(String id) {
        return new MarathonChatResponse(answer, appliedCriteria, recommendations, reviewCards, reviewRecommendations, id);
    }

    public MarathonChatResponse withAnswer(String newAnswer) {
        return new MarathonChatResponse(newAnswer, appliedCriteria, recommendations, reviewCards, reviewRecommendations,
                conversationId);
    }

    public record ReviewCard(MarathonSummary marathon, MarathonReviewSummaryResponse reviews, String message,
        List<MarathonCourse> courses, Map<String, String> topics, MarathonEdition reviewSource) {
        public ReviewCard(MarathonSummary marathon, MarathonReviewSummaryResponse reviews, String message) {
            this(marathon, reviews, message, List.of(), Map.of(), null);
        }

        public ReviewCard forComparison(List<MarathonCourse> courses) {
            return forComparison(courses, null);
        }

        public ReviewCard forComparison(List<MarathonCourse> courses, MarathonEdition source) {
            Map<String, String> ratings = new LinkedHashMap<>();
            if (reviews != null && reviews.reviewCount() > 0) {
                for (ReviewTopic topic : ReviewTopic.values()) {
                    boolean positive = reviews.positivePoints().stream().anyMatch(topic::matches);
                    boolean negative = reviews.negativePoints().stream().anyMatch(topic::matches);
                    if (positive || negative) {
                        ratings.put(topic.label(), positive && negative ? "의견 혼재" : positive ? "긍정" : "아쉬움");
                    }
                }
            }
            return new ReviewCard(marathon, reviews, message, courses == null ? List.of() : courses, ratings, source);
        }
    }

    public MarathonChatResponse {
        recommendations = recommendations == null ? List.of() : List.copyOf(recommendations);
        reviewCards = reviewCards == null ? List.of() : List.copyOf(reviewCards);
        // null은 일반 질문, 빈 목록은 후기 기반 추천에 맞는 근거가 없는 경우다.
        if (reviewRecommendations != null) reviewRecommendations = List.copyOf(reviewRecommendations);
    }
}
