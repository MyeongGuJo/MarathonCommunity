package com.enjoytrip.web.model;

import java.util.Set;

public record ReviewRating(String courseType, Integer beginner, Integer personalBest, Integer scenery, String tip) {
    public void validate(Long marathonId) {
        if (marathonId == null) throw new IllegalArgumentException("대회 리뷰에만 평가를 남길 수 있습니다.");
        if (courseType != null && !Set.of("FULL", "HALF", "10K", "5K", "ETC").contains(courseType)) {
            throw new IllegalArgumentException("참가 코스를 확인해 주세요.");
        }
        for (Integer score : new Integer[]{beginner, personalBest, scenery}) {
            if (score == null || score < 1 || score > 5) {
                throw new IllegalArgumentException("세 항목 모두 1~5점으로 평가해 주세요.");
            }
        }
        if (tip != null && tip.length() > 150) throw new IllegalArgumentException("참가 팁은 150자 이내로 작성해 주세요.");
    }
}
