package com.enjoytrip.web.planner;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ThreadLocalRandom;
import java.util.regex.Pattern;

import org.springframework.stereotype.Component;

@Component
public class TravelPlanner {
    private static final Pattern CONTENT_ID = Pattern.compile(
        "(?i)(?:\\bID|아이디|관광지\\s*번호)\\s*[:#]?\\s*([0-9]{1,10})(?![0-9])");
    private static final Map<String, String> REGION_CODES = createRegionCodes();
    private static final List<String> REGION_NAMES = List.copyOf(REGION_CODES.keySet());

    public record Step(Kind kind, String argument) {
        public enum Kind {
            SEARCH_ATTRACTION,
            GET_ATTRACTION_DETAIL
        }
    }

    public record Plan(List<Step> steps, String regionName, boolean listOnly) {
        public boolean isEmpty() {
            return steps.isEmpty();
        }
    }

    public Plan plan(String question) {
        var id = CONTENT_ID.matcher(question);
        if (id.find()) {
            return new Plan(List.of(new Step(Step.Kind.GET_ATTRACTION_DETAIL, id.group(1))), null, false);
        }

        String regionName = findRegion(question);
        if (regionName == null && (question.contains("전국") || question.contains("우리나라")
                || question.contains("대한민국") || question.contains("다양한 지역"))) {
            regionName = REGION_NAMES.get(ThreadLocalRandom.current().nextInt(REGION_NAMES.size()));
        }
        if (regionName == null) {
            return new Plan(List.of(), null, false);
        }

        String regionCode = REGION_CODES.get(regionName);
        boolean listOnly = question.contains("목록") || question.contains("리스트");
        if (listOnly) {
            return new Plan(List.of(new Step(Step.Kind.SEARCH_ATTRACTION, regionCode)), regionName, true);
        }

        List<Step> steps = new ArrayList<>();
        steps.add(new Step(Step.Kind.SEARCH_ATTRACTION, regionCode));
        steps.add(new Step(Step.Kind.GET_ATTRACTION_DETAIL, null));
        return new Plan(List.copyOf(steps), regionName, false);
    }

    private static String findRegion(String question) {
        if (question.contains("서울특별시")) return "서울";
        if (question.contains("부산광역시")) return "부산";
        if (question.contains("대구광역시")) return "대구";
        if (question.contains("인천광역시")) return "인천";
        if (question.contains("광주광역시")) return "광주";
        if (question.contains("대전광역시")) return "대전";
        if (question.contains("울산광역시")) return "울산";
        if (question.contains("세종특별자치시") || question.contains("세종시")) return "세종";
        if (question.contains("경기도")) return "경기";
        if (question.contains("강원도") || question.contains("강원특별자치도")) return "강원";
        if (question.contains("충청북도") || question.contains("충북")) return "충북";
        if (question.contains("충청남도") || question.contains("충남")) return "충남";
        if (question.contains("경상북도") || question.contains("경북")) return "경북";
        if (question.contains("경상남도") || question.contains("경남")) return "경남";
        if (question.contains("전라북도") || question.contains("전북")) return "전북";
        if (question.contains("전북특별자치도")) return "전북";
        if (question.contains("전라남도") || question.contains("전남")) return "전남";
        if (question.contains("제주도") || question.contains("제주특별자치도")) return "제주";
        for (var entry : REGION_CODES.entrySet()) {
            if (question.contains(entry.getKey())) {
                return entry.getKey();
            }
        }
        return null;
    }

    private static Map<String, String> createRegionCodes() {
        var regions = new LinkedHashMap<String, String>();
        regions.put("서울", "11");
        regions.put("부산", "26");
        regions.put("대구", "27");
        regions.put("인천", "28");
        regions.put("광주", "29");
        regions.put("대전", "30");
        regions.put("울산", "31");
        regions.put("세종", "36110");
        regions.put("경기", "41");
        regions.put("강원", "51");
        regions.put("충북", "43");
        regions.put("충남", "44");
        regions.put("경북", "47");
        regions.put("경남", "48");
        regions.put("전북", "52");
        regions.put("전남", "46");
        regions.put("제주", "50");
        return Map.copyOf(regions);
    }
}
