package com.enjoytrip.web.model;

import java.util.List;

/** 원본 region은 유지하고 검색할 때만 시도 표기와 세부 지역을 구분한다. */
public record MarathonSearchArea(List<String> regions, String locality) {
    private static final List<List<String>> PROVINCES = List.of(
        List.of("서울", "서울시", "서울특별시"),
        List.of("부산", "부산시", "부산광역시"),
        List.of("대구", "대구시", "대구광역시"),
        List.of("인천", "인천시", "인천광역시"),
        List.of("광주", "광주광역시"),
        List.of("대전", "대전시", "대전광역시"),
        List.of("울산", "울산시", "울산광역시"),
        List.of("세종", "세종시", "세종특별자치시"),
        List.of("경기", "경기도"),
        List.of("강원", "강원도", "강원특별자치도"),
        List.of("충북", "충청북도"), List.of("충남", "충청남도"),
        List.of("전북", "전라북도", "전북특별자치도"), List.of("전남", "전라남도"),
        List.of("경북", "경상북도"), List.of("경남", "경상남도"),
        List.of("제주", "제주도", "제주특별자치도")
    );

    public static MarathonSearchArea parse(String input) {
        if (input == null || input.isBlank()) return new MarathonSearchArea(List.of(), null);
        if ("수도권".equals(input.strip())) {
            var regions = java.util.stream.Stream.of("서울", "경기", "인천")
                    .flatMap(name -> parse(name).regions().stream()).toList();
            return new MarathonSearchArea(regions, null);
        }
        String[] parts = input.strip().split("(?U)\\s+", 2);
        for (List<String> aliases : PROVINCES) {
            if (aliases.contains(parts[0])) {
                var regions = new java.util.ArrayList<>(aliases);
                // 현재 공급 데이터에서 시도 대신 시군명이 저장된 항목도 포함한다.
                switch (aliases.getFirst()) {
                    case "경기" -> regions.addAll(List.of("용인", "용인시"));
                    case "강원" -> regions.addAll(List.of("강릉", "강릉시"));
                    case "전북" -> regions.addAll(List.of("무주", "무주군"));
                }
                return new MarathonSearchArea(List.copyOf(regions), parts.length == 1 ? null : local(parts[1]));
            }
        }
        return new MarathonSearchArea(List.of(), local(input.strip()));
    }

    private static String local(String value) {
        return value.length() > 2 ? value.replaceFirst("[시군구]$", "") : value;
    }
}
