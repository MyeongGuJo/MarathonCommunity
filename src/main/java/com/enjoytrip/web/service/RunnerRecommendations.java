package com.enjoytrip.web.service;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;

import com.enjoytrip.web.model.EditionRating;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.model.MarathonSearchArea;
import com.enjoytrip.web.model.MarathonStatus;
import com.enjoytrip.web.model.RunningPreferences;

public final class RunnerRecommendations {
    private RunnerRecommendations() {}

    public enum Priority { BEGINNER, PERSONAL_BEST, SCENERY }
    private record Ranked(MarathonRecommendationCandidate race, int matches, double score) {}

    public static boolean eligible(MarathonRecommendationCandidate race) {
        return race.getStartDate() != null && registrationRank(race.getStatus()) != Integer.MAX_VALUE;
    }

    static int registrationRank(MarathonStatus status) {
        return switch (status) {
            case REGISTRATION_OPEN, REGISTRATION_LAST_DAY, REGISTRATION_CLOSING_SOON -> 0;
            case REGISTRATION_UPCOMING -> 1;
            case REGISTRATION_UNKNOWN -> 2;
            default -> Integer.MAX_VALUE;
        };
    }

    static final Comparator<MarathonRecommendationCandidate> BY_DATE =
            Comparator.comparing(MarathonRecommendationCandidate::getStartDate)
                .thenComparing(MarathonRecommendationCandidate::getRegEndDate,
                    Comparator.nullsLast(Comparator.naturalOrder()));

    static List<MarathonRecommendationCandidate> rank(List<MarathonRecommendationCandidate> races,
            List<EditionRating> ratings, RunningPreferences prefs, MarathonRecommendationCriteria criteria,
            Set<Priority> priorities, int limit) {
        Map<Long, Map<String, EditionRating>> scores = new HashMap<>();
        for (var r : ratings) {
            scores.computeIfAbsent(r.marathonId(), id -> new HashMap<>()).put(r.courseType(), r);
        }
        var regions = MarathonSearchArea.parse(prefs.preferredRegion()).regions();
        var ranked = new ArrayList<Ranked>();
        for (var race : races) {
            var reasons = new ArrayList<String>();
            if (criteria.courseType() == null && prefs.courseType() != null
                    && prefs.courseType().equals(race.getCourseType())) reasons.add("선호 거리 일치");
            if (criteria.region() == null && race.getRegion() != null && regions.contains(race.getRegion())) {
                reasons.add("선호 지역 일치");
            }
            int matches = reasons.size();
            if (race.getCourseType() == null) reasons.add("종목 미정");
            if (criteria.courseType() == null && prefs.courseType() != null
                    && race.getCourseType() != null && !prefs.courseType().equals(race.getCourseType())) reasons.add("선호 거리 외 대안");
            if (criteria.region() == null && !regions.isEmpty()
                    && (race.getRegion() == null || !regions.contains(race.getRegion()))) reasons.add("선호 지역 외 대안");
            var byCourse = scores.getOrDefault(race.getMarathonId(), Map.of());
            var rating = race.getCourseType() == null ? byCourse.get("ALL")
                    : byCourse.getOrDefault(race.getCourseType(), byCourse.get("ALL"));
            double score = rating == null ? 0 : weighted(rating, prefs, priorities, reasons);
            race.setMatch(new MarathonRecommendationCandidate.Match(List.copyOf(reasons), rating));
            ranked.add(new Ranked(race, matches, score));
        }
        Set<Long> seen = new HashSet<>();
        return ranked.stream().sorted(Comparator.comparingInt((Ranked r) -> registrationRank(r.race().getStatus()))
                .thenComparing(Comparator.comparingInt(Ranked::matches).reversed())
                .thenComparing(Comparator.comparingDouble(Ranked::score).reversed())
                .thenComparing(Ranked::race, BY_DATE)
                .thenComparing(r -> r.race().getMarathonId()))
                .map(Ranked::race).filter(r -> seen.add(r.getMarathonId()))
                .limit(Math.clamp(limit, 1, 10)).toList();
    }

    private static double weighted(EditionRating r, RunningPreferences p, Set<Priority> priorities,
            List<String> reasons) {
        int beginner, record, scenery;
        if (priorities != null && !priorities.isEmpty()) {
            beginner = priorities.contains(Priority.BEGINNER) ? 1 : 0;
            record = priorities.contains(Priority.PERSONAL_BEST) ? 1 : 0;
            scenery = priorities.contains(Priority.SCENERY) ? 1 : 0;
        } else {
            beginner = 1 + (p.beginner() ? 2 : 0) + ("FINISH".equals(p.goal()) ? 1 : 0)
                    + ("NEW".equals(p.experience()) || "UNDER_YEAR".equals(p.experience()) ? 1 : 0);
            record = 1 + (p.personalBest() ? 2 : 0) + ("RECORD".equals(p.goal()) ? 1 : 0);
            scenery = 1 + (p.scenery() ? 2 : 0) + ("TRAVEL".equals(p.goal()) ? 1 : 0);
        }
        int max = Math.max(beginner, Math.max(record, scenery));
        if (beginner == record && record == scenery) reasons.add("세 항목 평균");
        else {
            if (beginner == max) reasons.add("입문자 평가 우선");
            if (record == max) reasons.add("기록 도전 평가 우선");
            if (scenery == max) reasons.add("경관 평가 우선");
        }
        return (r.beginner() * beginner + r.personalBest() * record + r.scenery() * scenery)
                / (beginner + record + scenery);
    }
}
