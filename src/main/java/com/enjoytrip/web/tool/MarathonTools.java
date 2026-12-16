package com.enjoytrip.web.tool;

import java.time.LocalDate;
import java.util.List;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.ai.tool.annotation.Tool;
import org.springframework.ai.tool.annotation.ToolParam;

import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.service.MarathonService;

public class MarathonTools {
    private static final Logger log = LoggerFactory.getLogger(MarathonTools.class);
    private final MarathonService service;
    private MarathonRecommendationCriteria lastCriteria;
    private List<MarathonRecommendationCandidate> lastCandidates = List.of();
    
    public MarathonTools(MarathonService service) {
        this.service = service;
    }

    @Tool(description = "사용자가 마라톤 대회 추천이나 검색을 요청하면 개최 지역, 날짜, 종목, 참가비 조건으로 후보를 조회한다. 검색 조건은 하나 이상 필요하다.")
    public List<MarathonRecommendationCandidate> searchMarathonCandidates(
        @ToolParam(description = "개최 지역. 예를 들면 '부산'", required = false)String region,
        @ToolParam(description = "개최일 검색 범위의 시작일. YYYY-MM-DD", required = false)LocalDate startDateFrom,
        @ToolParam(description = "개최일 검색 범위의 종료일. YYYY-MM-DD", required = false)LocalDate startDateTo,
        @ToolParam(description = "마라톤 코스 타입. FULL, HALF, 10K, 5K, ETC 중 하나.", required = false)String courseType,
        @ToolParam(description = "최소 참가비. 원 단위", required = false)Integer priceFrom,
        @ToolParam(description = "최대 참가비. 원 단위", required = false)Integer priceTo){
        log.info("searchMarathonCandidates input: region={}, startDateFrom={}, startDateTo={}, courseType={}, priceFrom={}, priceTo={}",
            region, startDateFrom, startDateTo, courseType, priceFrom, priceTo);
        MarathonRecommendationCriteria criteria = new MarathonRecommendationCriteria(
            region, startDateFrom, startDateTo, courseType, priceFrom, priceTo);

        List<MarathonRecommendationCandidate> results = service.findRecommendationCandidates(criteria);
        lastCriteria = criteria;
        lastCandidates = results;
        log.info("searchMarathonCandidates criteria={} count={}", criteria, results.size());
        return results;
    }

    
    public MarathonRecommendationCriteria getLastCriteria() {
        return lastCriteria;
    }

    public List<MarathonRecommendationCandidate> getLastCandidates() {
        return lastCandidates;
    }

}
