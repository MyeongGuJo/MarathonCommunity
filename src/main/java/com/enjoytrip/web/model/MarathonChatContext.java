package com.enjoytrip.web.model;

import java.util.List;

/** 화면에 표시한 대회 순서, 직전 후기 대상 및 추가 확인 상태를 유지한다. */
public record MarathonChatContext(List<MarathonSummary> ordered, List<MarathonSummary> focused,
    MarathonRecommendationCriteria criteria, String previousQuestion, String pendingClarification) {

    public MarathonChatContext(List<MarathonSummary> ordered, List<MarathonSummary> focused,
            MarathonRecommendationCriteria criteria, String previousQuestion) {
        this(ordered, focused, criteria, previousQuestion, null);
    }

    public MarathonChatContext {
        ordered = ordered == null ? List.of() : List.copyOf(ordered);
        focused = focused == null ? List.of() : List.copyOf(focused);
    }

    public static MarathonChatContext empty() {
        return new MarathonChatContext(List.of(), List.of(), null, null, null);
    }

    public MarathonChatContext withPendingClarification(String clarification) {
        return new MarathonChatContext(ordered, focused, criteria, previousQuestion, clarification);
    }

    public static MarathonChatContext next(MarathonChatContext previous, String question, MarathonChatResponse result) {
        List<MarathonSummary> focus = result.reviewCards().stream()
            .map(MarathonChatResponse.ReviewCard::marathon).toList();
        if (result.reviewRecommendations() != null) {
            var races = result.reviewRecommendations().stream()
                .map(r -> race(r.marathonId(), r.name(), r.startDate(), r.region())).toList();
            return new MarathonChatContext(races, List.of(), result.appliedCriteria(), question, null);
        }
        if (!result.recommendations().isEmpty() || result.appliedCriteria() != null) {
            var races = result.recommendations().stream()
                .map(r -> race(r.getMarathonId(), r.getName(), r.getStartDate(), r.getRegion())).toList();
            return new MarathonChatContext(races, List.of(), result.appliedCriteria(), question, null);
        }
        if (focus.isEmpty() && previous != null) {
            return new MarathonChatContext(previous.ordered(), previous.focused(), previous.criteria(), question, null);
        }
        boolean fromList = previous != null && focus.stream().allMatch(race ->
            previous.ordered().stream().anyMatch(item -> item.getMarathonId().equals(race.getMarathonId())));
        return new MarathonChatContext(fromList ? previous.ordered() : focus, focus,
            fromList ? previous.criteria() : null, question, null);
    }

    private static MarathonSummary race(Long id, String name, java.time.LocalDate date, String region) {
        var race = new MarathonSummary();
        race.setMarathonId(id);
        race.setName(name);
        race.setEventDate(date);
        race.setLocation(region);
        return race;
    }

    public String withQuestion(String question) {
        var text = new StringBuilder("이전 대화 참고 자료 (현재 요청이 아님)\n");
        text.append("직전 관련 질문: ").append(previousQuestion).append('\n');
        if (pendingClarification != null) {
            text.append("직전 추가 확인 요청: ").append(pendingClarification).append('\n');
        }
        if (criteria != null) text.append("추천 조건: ").append(criteria).append('\n');
        for (int i = 0; i < ordered.size(); i++) {
            var race = ordered.get(i);
            text.append(i + 1).append("번: ").append(race.getName())
                .append(" / marathonId=").append(race.getMarathonId())
                .append(" / 개최일=").append(race.getEventDate()).append('\n');
        }
        text.append("직전 후기·비교 대상 ID: ").append(focused.stream().map(MarathonSummary::getMarathonId).toList());
        return text.append("\n현재 질문: ").append(question).toString();
    }
}
