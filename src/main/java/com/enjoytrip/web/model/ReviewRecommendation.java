package com.enjoytrip.web.model;

import java.time.LocalDate;
import java.util.List;

public record ReviewRecommendation(long marathonId, String name, String region, LocalDate startDate,
    int reviewCount, List<String> reasons, List<String> cautions, List<String> unconfirmed) {

    public record Cached(long marathonId, String name, String region, LocalDate startDate,
                         String reviewHash, String responseJson) {}
    public record Content(long marathonId, String content) {}
}
