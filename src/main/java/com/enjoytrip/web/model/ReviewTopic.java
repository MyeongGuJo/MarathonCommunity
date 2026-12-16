package com.enjoytrip.web.model;

import java.util.List;

public enum ReviewTopic {
    SCENERY("풍경", "풍경", "경관", "경치", "벚꽃", "전망", "바다뷰"),
    OPERATIONS("운영", "운영", "진행", "안내", "봉사", "표지", "출발 그룹", "물품"),
    WATER("급수", "급수", "음료", "생수", "물 보급", "물과", "마실 물"),
    PARKING("주차", "주차"),
    BEGINNER("초보자 적합성", "초보", "입문", "첫 참가", "첫 도전"),
    FLAT("평탄한 코스", "평탄", "평지", "완만", "고저차가 적", "오르막이 없"),
    TRANSPORT("대중교통", "대중교통", "셔틀", "버스", "지하철"),
    STORAGE("물품 보관", "보관", "짐 찾", "물품 수령"),
    CHEERING("응원", "응원", "응원단", "함성"),
    RESTROOM("화장실", "화장실");

    private final String label;
    private final List<String> keywords;

    ReviewTopic(String label, String... keywords) {
        this.label = label;
        this.keywords = List.of(keywords);
    }

    public String label() {
        return label;
    }

    public boolean matches(String point) {
        return keywords.stream().anyMatch(point::contains);
    }
}
