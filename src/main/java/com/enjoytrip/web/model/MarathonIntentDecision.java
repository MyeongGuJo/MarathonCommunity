package com.enjoytrip.web.model;

/** A validated result from the marathon-chat intent classifier. */
public record MarathonIntentDecision(Outcome decision, Category category) {

    public enum Outcome {
        ALLOW,
        REJECT,
        CLARIFY
    }

    public enum Category {
        MARATHON_SEARCH,
        MARATHON_RECOMMENDATION,
        MARATHON_INFO,
        MARATHON_REVIEW,
        MARATHON_COMPARISON,
        MARATHON_FOLLOW_UP,
        GENERAL_OFF_TOPIC,
        PROMPT_INJECTION,
        AMBIGUOUS
    }

    public MarathonIntentDecision {
        if (decision == null || category == null) {
            throw new IllegalArgumentException("분류 결과와 분류 유형은 필수입니다.");
        }
        boolean valid = switch (decision) {
            case ALLOW -> switch (category) {
                case MARATHON_SEARCH, MARATHON_RECOMMENDATION, MARATHON_INFO,
                     MARATHON_REVIEW, MARATHON_COMPARISON, MARATHON_FOLLOW_UP -> true;
                default -> false;
            };
            case REJECT -> category == Category.GENERAL_OFF_TOPIC
                    || category == Category.PROMPT_INJECTION;
            case CLARIFY -> category == Category.AMBIGUOUS;
        };
        if (!valid) {
            throw new IllegalArgumentException("서로 일치하지 않는 의도 분류 결과입니다.");
        }
    }

    public static MarathonIntentDecision allow(Category category) {
        return new MarathonIntentDecision(Outcome.ALLOW, category);
    }

    public static MarathonIntentDecision reject(Category category) {
        return new MarathonIntentDecision(Outcome.REJECT, category);
    }

    public static MarathonIntentDecision clarify() {
        return new MarathonIntentDecision(Outcome.CLARIFY, Category.AMBIGUOUS);
    }
}
