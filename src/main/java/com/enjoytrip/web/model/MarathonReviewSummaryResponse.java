package com.enjoytrip.web.model;

import java.util.List;

public record MarathonReviewSummaryResponse(
    String summary,
    int reviewCount,
    List<String> positivePoints,
    List<String> negativePoints
) {}
