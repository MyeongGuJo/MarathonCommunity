package com.enjoytrip.web.tool;

import java.util.List;

import org.jspecify.annotations.Nullable;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.ai.tool.annotation.Tool;
import org.springframework.ai.tool.annotation.ToolParam;
import org.springframework.stereotype.Component;

import com.enjoytrip.web.service.AttractionService;
import com.enjoytrip.web.service.AttractionService.Detail;

@Component
public class TourTools {
    private static final Logger log = LoggerFactory.getLogger(TourTools.class);
    private final AttractionService attractions;

    public TourTools(AttractionService attractions) {
        this.attractions = attractions;
    }

    @Tool(description = "전국 광역지방자치단체 관광지의 이름과 contentId를 다양하게 최대 세 곳까지 조회한다.")
    public List<AttractionService.Summary> searchAttractions(
            @ToolParam(description = "광역지역 법정동 코드: 서울 11, 부산 26, 대구 27, 인천 28, 광주 29, 대전 30, 울산 31, 세종 36110, 경기 41, 강원 51, 충북 43, 충남 44, 경북 47, 경남 48, 전북 52, 전남 46, 제주 50") String regionCode) {
        var results = attractions.search(regionCode);
        log.info("searchAttractions regionCode={} contentIds={}", regionCode,
            results.stream().map(AttractionService.Summary::contentId).toList());
        return results;
    }

    @Tool(description = "관광지 contentId로 한국관광공사의 이름, 주소, 소개글을 조회한다.")
    public @Nullable Detail getAttractionDetail(
            @ToolParam(description = "관광공사 목록 조회 결과에 담긴 숫자 ID") String contentId) {
        var result = attractions.detail(contentId);
        log.info("getAttractionDetail contentId={} found={}", contentId, result != null);
        return result;
    }
}
