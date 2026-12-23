package com.enjoytrip.web.model;

import java.util.Map;
import java.util.Set;

public record RunningPreferences(String experience, String courseType, String preferredRegion,
        String goal, boolean beginner, boolean personalBest, boolean scenery) {
    private static final Set<String> REGIONS = Set.of("수도권", "서울", "경기", "인천", "부산", "대구",
            "광주", "대전", "울산", "세종", "강원", "충북", "충남", "전북", "전남", "경북", "경남", "제주");

    public static RunningPreferences from(Map<String, String> values) {
        return new RunningPreferences(
                choice(values, "experience", Set.of("NEW", "UNDER_YEAR", "ONE_TO_THREE", "THREE_PLUS")),
                choice(values, "courseType", Set.of("5K", "10K", "HALF", "FULL", "ETC")),
                choice(values, "preferredRegion", REGIONS),
                choice(values, "goal", Set.of("FINISH", "RECORD", "TRAVEL")),
                flag(values, "beginner"), flag(values, "personalBest"), flag(values, "scenery"));
    }

    private static String choice(Map<String, String> values, String key, Set<String> allowed) {
        String value = values.get(key);
        if (value == null || value.isBlank()) return null;
        if (!allowed.contains(value)) throw new IllegalArgumentException("러닝 취향 선택지를 확인해 주세요.");
        return value;
    }

    private static boolean flag(Map<String, String> values, String key) {
        return switch (values.getOrDefault(key, "false")) {
            case "true" -> true;
            case "false" -> false;
            default -> throw new IllegalArgumentException("중요한 평가 항목을 확인해 주세요.");
        };
    }

    public boolean empty() {
        return experience == null && courseType == null && preferredRegion == null && goal == null
                && !beginner && !personalBest && !scenery;
    }
}
