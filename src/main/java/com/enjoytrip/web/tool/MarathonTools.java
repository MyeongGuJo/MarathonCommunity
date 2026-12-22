package com.enjoytrip.web.tool;

import java.time.LocalDate;
import java.util.List;
import java.util.Map;
import java.util.LinkedHashMap;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.ai.tool.annotation.Tool;
import org.springframework.ai.tool.annotation.ToolParam;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.model.MarathonChatResponse.ReviewCard;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.model.MarathonReviewSummaryResponse;
import com.enjoytrip.web.model.MarathonSummary;
import com.enjoytrip.web.model.MarathonStatus;
import com.enjoytrip.web.model.ReviewEdition;
import com.enjoytrip.web.model.ReviewRecommendation;
import com.enjoytrip.web.model.ReviewTopic;
import com.enjoytrip.web.service.MarathonReviewSummaryService;
import com.enjoytrip.web.service.MarathonService;
import com.enjoytrip.web.model.MarathonSchedule;
import com.enjoytrip.web.model.RunningPreferences;
import com.enjoytrip.web.service.RunnerRecommendations.Priority;

public class MarathonTools {
    private static final Logger log = LoggerFactory.getLogger(MarathonTools.class);
    private final RunningPreferences preferences;
    private final MarathonService service;
    private final MarathonReviewSummaryService reviewService;
    // 서버가 보관한 이전 결과와 이번 요청에서 확인한 대회만 허용한다.
    private final Map<Long, MarathonSummary> resolved = new ConcurrentHashMap<>();
    private final Map<Long, ReviewCard> reviewCards = new LinkedHashMap<>();
    private MarathonRecommendationCriteria lastCriteria;
    private List<MarathonRecommendationCandidate> lastCandidates = List.of();
    private List<ReviewRecommendation> reviewRecommendations;
    
    public MarathonTools(MarathonService service, MarathonReviewSummaryService reviewService) {
        this(service, reviewService, null);
    }

    public MarathonTools(MarathonService service, MarathonReviewSummaryService reviewService,
            RunningPreferences preferences) {
        this.preferences = preferences;
        this.service = service;
        this.reviewService = reviewService;
    }

    public void usePreviousResults(List<MarathonSummary> results) {
        results.forEach(race -> resolved.put(race.getMarathonId(), race));
    }

    @Tool(description = """
        일반 대회명 검색용이다. 이름으로 비교할 때는 compareByName, 단일 대회 후기는 searchReviewEditions를 사용한다.
        여러 개면 날짜와 장소를 보여 주고 선택을 요청한다. 결과가 없으면 대회명을 다시 확인한다.
        """)
    public List<MarathonSummary> searchMarathonsByName(
        @ToolParam(description = "질문에서 추출한 대회명만 입력한다. 예: 경주 벚꽃 마라톤") String name) {
        return resolveSingle(service.searchMarathonsByName(name));
    }

    public record ReviewEditions(List<MarathonSummary> candidates, boolean futureOnly) {}

    @Tool(description = "단일 대회 후기용 이름 검색. 개최 예정 회차는 제외한다. 후보가 한 건이면 요청 회차와 맞는지 확인하고 getMarathonReviewSummary를 호출한다.")
    public ReviewEditions searchReviewEditions(
            @ToolParam(description = "연도와 회차를 뺀 대회명") String name,
            @ToolParam(description = "사용자가 지정한 연도만 입력", required = false) Integer year,
            @ToolParam(description = "사용자가 지정한 회차 번호만 입력", required = false) Integer edition) {
        var matches = service.searchReviewEditions(name).stream()
            .filter(r -> year == null || year.equals(r.getEditionYear() != null ? r.getEditionYear()
                : r.getEventDate() == null ? null : Integer.valueOf(r.getEventDate().getYear())))
            .filter(r -> edition == null || r.getName().matches(".*(?<![0-9])" + edition + "\\s*회.*"))
            .toList();
        var today = MarathonSchedule.today();
        var selected = new java.util.LinkedHashMap<String, ReviewEdition>();
        for (var race : matches) {
            if (race.getEventDate() != null && race.getEventDate().isAfter(today)) continue;
            String key = race.getSeriesId() == null ? "id:" + race.getMarathonId() : "series:" + race.getSeriesId();
            selected.merge(key, race, MarathonTools::preferReviewedEdition);
        }
        List<MarathonSummary> candidates = List.copyOf(selected.values());
        return new ReviewEditions(resolveSingle(candidates), !matches.isEmpty() && candidates.isEmpty());
    }

    private static ReviewEdition preferReviewedEdition(ReviewEdition a, ReviewEdition b) {
        if (a.hasReviews() != b.hasReviews()) return a.hasReviews() ? a : b;
        return a.getEditionYear() >= b.getEditionYear() ? a : b;
    }

    private List<MarathonSummary> resolveSingle(List<MarathonSummary> matches) {
        if (matches.size() == 1) {
            MarathonSummary race = matches.getFirst();
            resolved.put(race.getMarathonId(), race);
        }
        return matches;
    }

    public record ReviewLookup(long marathonId, MarathonReviewSummaryResponse reviews, String message) {}

    @Tool(description = """
        대회별 러너 리뷰 요약, 리뷰 수, 좋았던 점과 아쉬웠던 점을 조회한다.
        reviewCount가 0이면 등록된 후기가 없다고 안내한다. reviews가 없으면 message를 따른다.
        """)
    public ReviewLookup getMarathonReviewSummary(
        @ToolParam(description = "이전 대화 참고 자료 또는 단일 대회명 검색 결과의 marathonId") long marathonId) {
        MarathonSummary race = resolved.get(marathonId);
        if (race == null) {
            return new ReviewLookup(marathonId, null, "대회명 검색으로 대회 한 곳을 먼저 확인해 주세요.");
        }
        ReviewCard card = loadReview(race);
        synchronized (reviewCards) {
            reviewCards.put(marathonId, card);
        }
        return new ReviewLookup(marathonId, card.reviews(), card.message());
    }

    private ReviewCard loadReview(MarathonSummary race) {
        if (race.getEventDate() != null && race.getEventDate().isAfter(MarathonSchedule.today())) {
            return new ReviewCard(race, null, "아직 열리지 않은 대회라 이번 회차의 참가 후기는 없어요.");
        }
        try {
            return new ReviewCard(race, reviewService.summarizeReviews(race.getMarathonId()), null);
        } catch (ResponseStatusException error) {
            return new ReviewCard(race, null, "현재 리뷰 요약을 불러올 수 없습니다. 잠시 후 다시 시도해 주세요.");
        }
    }

    public record Comparison(List<ReviewCard> races, String message) {}

    @Tool(description = "이름으로 대회 2~3곳을 비교한다. 회차 선택부터 비교표 생성까지 한 번에 처리한다.")
    public Comparison compareByName(
        @ToolParam(description = "질문 순서대로 연도를 제외한 대회명 목록") List<String> names,
        @ToolParam(description = "명시한 비교 연도만 전달. 미지정 시 생략", required = false) Integer year,
        @ToolParam(description = "참가 후기 비교가 주목적일 때만 true", required = false) Boolean reviewsOnly) {
        if (names == null || names.size() < 2 || names.size() > 3
                || names.stream().anyMatch(n -> n == null || n.isBlank() || n.length() > 200)) {
            return new Comparison(List.of(), "비교할 대회 이름을 2~3개 알려 주세요.");
        }
        var selected = new java.util.ArrayList<ReviewEdition>();
        var fallback = new java.util.ArrayList<String>();
        var today = MarathonSchedule.today();
        for (var name : names) {
            var matches = service.searchReviewEditions(name).stream()
                .filter(r -> r.getEventDate() != null && (year == null || r.getEventDate().getYear() == year))
                .filter(r -> r.getStatus() != MarathonStatus.CANCELLED && r.getStatus() != MarathonStatus.POSTPONED)
                .toList();
            if (matches.isEmpty()) return new Comparison(List.of(), name + "의 해당 회차를 확인할 수 없어요.");
            var first = matches.getFirst();
            if (matches.size() > 1 && (first.getSeriesId() == null
                    || matches.stream().anyMatch(r -> !first.getSeriesId().equals(r.getSeriesId())))) {
                return new Comparison(List.of(), "비교할 대회를 선택해 주세요. " +
                    matches.stream().map(ReviewEdition::getName).distinct().limit(5).toList());
            }
            var byDate = java.util.Comparator.comparing(ReviewEdition::getEventDate);
            var upcoming = matches.stream().filter(r -> r.getEventDate().isAfter(today)).min(byDate);
            var latest = matches.stream().filter(r -> r.getStatus() == MarathonStatus.FINISHED).max(byDate);
            ReviewEdition race;
            if (year != null && matches.size() == 1) {
                race = first;
            } else if (Boolean.TRUE.equals(reviewsOnly)) {
                race = matches.stream().filter(r -> r.getStatus() == MarathonStatus.FINISHED && r.hasReviews())
                    .max(byDate).orElse(latest.orElse(null));
            } else {
                race = upcoming.orElse(latest.orElse(null));
                if (race != null && upcoming.isEmpty() && year == null) fallback.add(race.getName());
            }
            if (race == null) return new Comparison(List.of(), name + "의 비교 가능한 회차가 없어요.");
            selected.add(race);
        }
        usePreviousResults(List.copyOf(selected));
        var result = compareMarathons(selected.stream().map(ReviewEdition::getMarathonId).toList());
        if (fallback.isEmpty() || result.races().isEmpty()) return result;
        return new Comparison(result.races(), "다음 회차가 등록되지 않아 최근 개최 회차로 비교한 대회: " + String.join(", ", fallback));
    }

    @Tool(description = """
        사용자가 지정한 서로 다른 대회 2~3개의 개최 정보, 종목별 참가비와 참가 후기를 비교한다.
        이전 대화에서 ID가 확정된 대상을 비교할 때 사용한다. 이름 비교는 compareByName을 사용한다.
        """)
    public Comparison compareMarathons(
        @ToolParam(description = "이전 대화 또는 단일 이름 검색에서 확인한 marathonId 목록. 질문 순서대로 전달한다.")
        List<Long> marathonIds) {
        if (marathonIds == null || marathonIds.size() < 2 || marathonIds.size() > 3
            || marathonIds.stream().distinct().count() != marathonIds.size()
            || marathonIds.stream().anyMatch(id -> id == null || !resolved.containsKey(id))) {
            return new Comparison(List.of(), "서로 다른 대회 2~3곳의 이름을 각각 확인해 주세요.");
        }
        List<ReviewCard> cards = marathonIds.stream().map(id -> {
            var detail = service.findDetail(id);
            var race = resolved.get(id);
            if (detail == null) return new ReviewCard(race, null, "대회 정보를 찾을 수 없습니다.");
            if (race.getEventDate() != null && race.getEventDate().isAfter(MarathonSchedule.today())) {
                return reviewService.compareUpcoming(race, detail);
            }
            return loadReview(race).forComparison(detail.getCourses());
        }).toList();
        synchronized (reviewCards) {
            reviewCards.clear();
            cards.forEach(card -> reviewCards.put(card.marathon().getMarathonId(), card));
        }
        reviewRecommendations = null;
        lastCriteria = null;
        lastCandidates = List.of();
        return new Comparison(cards, null);
    }

    public List<ReviewCard> getReviewCards() {
        synchronized (reviewCards) {
            return List.copyOf(reviewCards.values());
        }
    }

    @Tool(description = """
        참가 후기, 풍경, 운영, 급수 등 경험을 기준으로 대회를 추천할 때 사용한다.
        지역·날짜·종목·가격 조건도 함께 적용한다. 참가 가능한 대회에 같은 시리즈의 지난 후기 요약을 연결한다. sourceYear는 후기 연도다.
        reasons는 조건과 연관된 긍정 의견, cautions는 아쉬운 점, unconfirmed는 확인되지 않은 요청 조건이다.
        """)
    public List<ReviewRecommendation> recommendByReviews(
        @ToolParam(description = "풍경 SCENERY, 운영 OPERATIONS, 급수 WATER, 주차 PARKING, 입문 BEGINNER, 평지 FLAT, 교통 TRANSPORT, 짐 보관 STORAGE, 응원 CHEERING, 화장실 RESTROOM. 전반적인 후기 추천은 빈 배열") Set<ReviewTopic> topics,
        @ToolParam(description = "시도 또는 시군구", required = false) String region,
        @ToolParam(description = "개최 시작일", required = false) LocalDate startDateFrom,
        @ToolParam(description = "개최 종료일", required = false) LocalDate startDateTo,
        @ToolParam(description = "FULL, HALF, 10K, 5K, ETC", required = false) String courseType,
        @ToolParam(description = "최소 참가비(원)", required = false) Integer priceFrom,
        @ToolParam(description = "최대 참가비(원)", required = false) Integer priceTo,
        @ToolParam(description = "추천 개수, 기본 3개", required = false) Integer limit) {
        boolean filtered = (region != null && !region.isBlank()) || startDateFrom != null || startDateTo != null
            || (courseType != null && !courseType.isBlank()) || priceFrom != null || priceTo != null;
        lastCriteria = filtered ? new MarathonRecommendationCriteria(
            region, startDateFrom, startDateTo, courseType, priceFrom, priceTo) : null;
        var criteria = filtered ? lastCriteria : new MarathonRecommendationCriteria(
            null, MarathonSchedule.today(), null, null, null, null);
        var candidates = service.findRecommendationCandidates(criteria);
        lastCandidates = List.of();
        reviewRecommendations = reviewService.recommendFromCache(candidates, topics == null ? Set.of() : topics,
            limit == null ? 3 : Math.clamp(limit, 1, 10));
        return reviewRecommendations;
    }

    public List<ReviewRecommendation> getReviewRecommendations() {
        return reviewRecommendations;
    }

    public enum RecordType { FINISHED, CLOSED }

    @Tool(description = "과거 대회(FINISHED) 또는 접수 마감 대회(CLOSED)를 명시적으로 조회할 때만 사용한다. 추천에는 사용하지 않는다.")
    public List<MarathonRecommendationCandidate> searchRaceRecords(
        @ToolParam(description = "조회 대상") RecordType type,
        @ToolParam(description = "지역", required = false) String region,
        @ToolParam(description = "개최일 하한", required = false) LocalDate startDateFrom,
        @ToolParam(description = "개최일 상한", required = false) LocalDate startDateTo,
        @ToolParam(description = "종목", required = false) String courseType,
        @ToolParam(description = "최소 참가비", required = false) Integer priceFrom,
        @ToolParam(description = "최대 참가비", required = false) Integer priceTo) {
        boolean finished = type == RecordType.FINISHED;
        if (startDateFrom == null && startDateTo == null) {
            if (finished) startDateTo = MarathonSchedule.today().minusDays(1);
            else startDateFrom = MarathonSchedule.today().plusDays(1);
        }
        return service.findRaceRecords(new MarathonRecommendationCriteria(
            region, startDateFrom, startDateTo, courseType, priceFrom, priceTo), finished);
    }

    @Tool(description = "참가 가능한 향후 대회만 개최 지역, 날짜, 종목, 참가비 조건으로 추천한다. 검색 조건은 하나 이상 필요하다.")
    public List<MarathonRecommendationCandidate> searchMarathonCandidates(
        @ToolParam(description = "개최 시도 또는 시군구. 예: 부산, 경주, 경기도 광주시. 시군구를 생략하지 않는다.", required = false)String region,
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
        reviewRecommendations = null;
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


    @Tool(description = """
        저장된 러닝 취향이 있을 때 참가할 대회를 추천한다. 사용자 요청 조건만 인자로 전달한다.
        오늘 이후 대회와 같은 시리즈의 지난 평가를 비교한다. match.rating은 이전 회차의 평가이며
        ALL은 대회 전체, null은 평가 없음이다. 접수 미정은 접수 중이 아니다.
        """)
    public List<MarathonRecommendationCandidate> recommendForRunner(
            @ToolParam(description = "요청한 개최 지역", required = false) String region,
            @ToolParam(description = "시작일", required = false) LocalDate startDateFrom,
            @ToolParam(description = "종료일", required = false) LocalDate startDateTo,
            @ToolParam(description = "FULL, HALF, 10K, 5K, ETC", required = false) String courseType,
            @ToolParam(description = "최소 참가비", required = false) Integer priceFrom,
            @ToolParam(description = "최대 참가비", required = false) Integer priceTo,
            @ToolParam(description = "이번 질문에 명시한 평가만 BEGINNER, PERSONAL_BEST, SCENERY", required = false)
            Set<Priority> priorities,
            @ToolParam(description = "추천 개수 기본 3개", required = false) Integer limit) {
        if (preferences == null) return List.of();
        lastCriteria = new MarathonRecommendationCriteria(region,
                startDateFrom == null && startDateTo == null ? MarathonSchedule.today() : startDateFrom,
                startDateTo, courseType, priceFrom, priceTo);
        lastCandidates = service.personalized(lastCriteria, preferences, priorities, limit == null ? 3 : limit);
        reviewRecommendations = null;
        return lastCandidates;
    }
}
