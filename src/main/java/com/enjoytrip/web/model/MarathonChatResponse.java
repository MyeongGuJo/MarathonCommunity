package com.enjoytrip.web.model;

import java.util.List;

public record MarathonChatResponse(String answer,
MarathonRecommendationCriteria appliedCriteria,
List<MarathonRecommendationCandidate> recommendations){
    public MarathonChatResponse {
        if(recommendations == null) {
            recommendations = List.of();
        }
        else {
            recommendations = List.copyOf(recommendations);
        }
    }
}