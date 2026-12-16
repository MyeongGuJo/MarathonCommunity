package com.enjoytrip.web.model;

import java.util.List;

public record MarathonChatResponse(
    String answer,
    MarathonRecommendationCriteria appliedCriteria,
    List<MarathonRecommendationCandidate> recommendations,
    List<ReviewCard> reviewCards,
    List<ReviewRecommendation> reviewRecommendations
) {
    public record ReviewCard(MarathonSummary marathon, MarathonReviewSummaryResponse reviews, String message) {}

    public MarathonChatResponse {
        recommendations = recommendations == null ? List.of() : List.copyOf(recommendations);
        reviewCards = reviewCards == null ? List.of() : List.copyOf(reviewCards);
        // null은 일반 질문, 빈 목록은 후기 기반 추천에 맞는 근거가 없는 경우다.
        if (reviewRecommendations != null) reviewRecommendations = List.copyOf(reviewRecommendations);
    }
}
