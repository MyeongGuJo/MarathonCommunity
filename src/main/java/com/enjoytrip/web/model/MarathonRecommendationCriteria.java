package com.enjoytrip.web.model;

import java.time.LocalDate;
import java.util.Locale;
import java.util.Set;

public record MarathonRecommendationCriteria(
    String region, LocalDate startDateFrom, LocalDate startDateTo, String courseType, Integer priceFrom, Integer priceTo ) {
    
        private static final Set<String> ALLOWED_COURSE_TYPES = Set.of("FULL", "HALF", "10K", "5K", "ETC");

        public MarathonRecommendationCriteria {
        region = (region == null || region.isBlank()) ? null : region.trim();
        courseType = (courseType == null || courseType.isBlank()) ? null : courseType.trim().toUpperCase(Locale.ROOT);

        if (region == null && startDateFrom == null && startDateTo == null
            && courseType == null && priceFrom == null && priceTo == null) {
            throw new IllegalArgumentException("1개 이상의 조건을 입력해주세요.");
        }
        if (startDateFrom != null && startDateTo != null && startDateFrom.isAfter(startDateTo)) {
            throw new IllegalArgumentException("마라톤 날짜 조건이 잘못되었습니다.");
        }

        if ((priceFrom != null && priceFrom < 0)
            || (priceTo != null && priceTo < 0)
            || (priceFrom != null && priceTo != null && priceFrom > priceTo)) {
            throw new IllegalArgumentException("마라톤 가격 조건이 잘못되었습니다.");
        }

        if (courseType != null
            && !ALLOWED_COURSE_TYPES.contains(courseType)) {
            throw new IllegalArgumentException("올바르지 않은 마라톤 종목입니다.");
        }
        
    }

}
