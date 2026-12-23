package com.enjoytrip.web.model;

import java.math.BigDecimal;

public record ReviewStats(String courseType, long reviewCount, long ratingCount,
        BigDecimal beginner, BigDecimal personalBest, BigDecimal scenery,
        Long quotePostId, String excerpt, String tip) {}
