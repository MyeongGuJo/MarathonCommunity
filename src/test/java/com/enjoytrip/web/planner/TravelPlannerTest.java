package com.enjoytrip.web.planner;

import static org.junit.jupiter.api.Assertions.assertEquals;

import org.junit.jupiter.api.Test;

class TravelPlannerTest {
    private final TravelPlanner planner = new TravelPlanner();

    @Test
    void directDetailUsesOneToolOnly() {
        var plan = planner.plan("관광지 ID 12345 소개해줘");

        assertEquals(1, plan.steps().size());
        assertEquals("12345", plan.steps().get(0).argument());
        assertEquals(TravelPlanner.Step.Kind.GET_ATTRACTION_DETAIL, plan.steps().get(0).kind());
    }

    @Test
    void regionDetailChainsSearchAndDetailInOrder() {
        var plan = planner.plan("부산 관광지 한 곳을 소개해줘");

        assertEquals(2, plan.steps().size());
        assertEquals(TravelPlanner.Step.Kind.SEARCH_ATTRACTION, plan.steps().get(0).kind());
        assertEquals("26", plan.steps().get(0).argument());
        assertEquals(TravelPlanner.Step.Kind.GET_ATTRACTION_DETAIL, plan.steps().get(1).kind());
    }

    @Test
    void regionListUsesOnlySearchTool() {
        var plan = planner.plan("서울 관광지 목록을 보여줘");

        assertEquals(1, plan.steps().size());
        assertEquals(TravelPlanner.Step.Kind.SEARCH_ATTRACTION, plan.steps().get(0).kind());
        assertEquals("11", plan.steps().get(0).argument());
        assertEquals(true, plan.listOnly());
    }

    @Test
    void ambiguousRegionStopsBeforeToolExecution() {
        var plan = planner.plan("관광지 추천해줘");

        assertEquals(true, plan.isEmpty());
    }

    @Test
    void jejuRegionUsesJejuCode() {
        var plan = planner.plan("제주도 관광지 목록을 보여줘");

        assertEquals("제주", plan.regionName());
        assertEquals("50", plan.steps().get(0).argument());
    }

    @Test
    void fullProvinceNameUsesCorrectCode() {
        var plan = planner.plan("강원특별자치도 관광지 추천해줘");

        assertEquals("강원", plan.regionName());
        assertEquals("51", plan.steps().get(0).argument());
    }

    @Test
    void nationwideRequestUsesOneSupportedRegion() {
        var plan = planner.plan("우리나라에서 관광지 추천해줘");

        assertEquals(false, plan.isEmpty());
        assertEquals(TravelPlanner.Step.Kind.SEARCH_ATTRACTION, plan.steps().get(0).kind());
    }
}
