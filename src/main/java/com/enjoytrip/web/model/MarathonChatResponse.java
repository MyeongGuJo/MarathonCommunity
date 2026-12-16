package com.enjoytrip.web.model;

import java.util.List;

public record MarathonChatResponse(
    String answer,
    MarathonRecommendationCriteria appliedCriteria,
    List<MarathonRecommendationCandidate> recommendations,
    List<ReviewCard> reviewCards
) {
    public record ReviewCard(MarathonSummary marathon, MarathonReviewSummaryResponse reviews, String message) {}

    public MarathonChatResponse {
        recommendations = recommendations == null ? List.of() : List.copyOf(recommendations);
        reviewCards = reviewCards == null ? List.of() : List.copyOf(reviewCards);
    }
}
