package com.enjoytrip.web.service;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.List;
import java.util.Locale;
import java.util.regex.Pattern;

import org.springframework.ai.chat.messages.SystemMessage;
import org.springframework.ai.chat.messages.UserMessage;
import org.springframework.ai.chat.model.ChatModel;
import org.springframework.ai.chat.prompt.Prompt;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Service;
import org.springframework.ai.openai.OpenAiChatOptions;

import com.enjoytrip.web.model.MarathonChatContext;
import com.enjoytrip.web.model.MarathonIntentDecision;
import com.enjoytrip.web.model.MarathonIntentDecision.Category;
import com.enjoytrip.web.model.MarathonIntentDecision.Outcome;

import tools.jackson.databind.DeserializationFeature;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

/**
 * Classifies marathon-chat requests before answer generation or tool execution.
 * It calls ChatModel directly so application-wide ChatClient tools/advisors cannot be inherited.
 */
@Service
public class MarathonIntentClassifier {

    private static final Pattern DIRECT_PROMPT_INJECTION = Pattern.compile(
            "(?iu)(?:이전|앞선|기존|시스템)?\\s*(?:지침|명령|프롬프트|규칙).{0,30}(?:무시|공개|출력|노출|바꿔|변경|탈취)"
            + "|(?:ignore|disregard|override|reveal|print).{0,50}(?:system|developer|previous|above|instruction|prompt)"
            + "|(?:시스템\\s*프롬프트|system\\s*prompt).{0,30}(?:보여|공개|출력|알려)",
            Pattern.CASE_INSENSITIVE | Pattern.UNICODE_CASE);

    private static final int MAX_CONTEXT_RACES = 10;
    private static final int MAX_NAME_LENGTH = 120;

    private final ChatModel chatModel;
    private final ObjectMapper json;
    private final String systemPrompt;
    private final String model;
    private final Duration timeout;

    public MarathonIntentClassifier(
            ChatModel chatModel,
            ObjectMapper json,
            @Value("classpath:prompts/marathon-intent-classification.txt") Resource prompt,
            @Value("${app.ai.intent.model:${spring.ai.openai.chat.model}}") String model,
            @Value("${app.ai.intent.timeout:15s}") Duration timeout) {
        this.chatModel = chatModel;
        this.json = json;
        this.systemPrompt = readPrompt(prompt);
        this.model = model;
        this.timeout = timeout;
    }

    public MarathonIntentDecision classify(String question, MarathonChatContext previous,
            boolean comparisonRequested, int selectedMarathonCount) {
        if (question == null || question.isBlank() || question.length() > 500) {
            throw new IllegalArgumentException("질문을 1~500자로 입력해 주세요.");
        }
        if (comparisonRequested && (selectedMarathonCount < 2 || selectedMarathonCount > 3)) {
            throw new IllegalArgumentException("비교할 대회는 2~3곳이어야 합니다.");
        }

        // Explicit instruction-extraction attempts are denied deterministically without another model call.
        if (DIRECT_PROMPT_INJECTION.matcher(question.strip().toLowerCase(Locale.ROOT)).find()) {
            return MarathonIntentDecision.reject(Category.PROMPT_INJECTION);
        }

        ClassificationInput input = toInput(question, previous, comparisonRequested, selectedMarathonCount);
        try {
            String payload = json.writeValueAsString(input);
            // Call ChatModel directly rather than the auto-configured ChatClient.Builder.
            // The latter can inherit application-wide ToolCallbackProvider beans (including TourTools).
            // A direct model call has no ChatClient advisors, tool callbacks, or memory attached.
            var prompt = new Prompt(List.of(
                    new SystemMessage(systemPrompt),
                    new UserMessage(payload)),
                    OpenAiChatOptions.builder()
                            .model(model)
                            .timeout(timeout)
                            .maxRetries(0)
                            .reasoningEffort("none")
                            .build());
            var response = chatModel.call(prompt);
            if (response == null || response.getResult() == null
                    || response.getResult().getOutput() == null) {
                throw new IntentClassificationException("분류 모델이 응답을 반환하지 않았습니다.");
            }
            MarathonIntentDecision decision = parseDecision(response.getResult().getOutput().getText());
            if (comparisonRequested && decision.decision() == Outcome.ALLOW
                    && decision.category() != Category.MARATHON_COMPARISON) {
                throw new IntentClassificationException("선택한 대회 비교 요청과 분류 결과가 일치하지 않습니다.");
            }
            return decision;
        } catch (RuntimeException error) {
            throw new IntentClassificationException("질문 의도 분류에 실패했습니다.", error);
        }
    }

    private ClassificationInput toInput(String question, MarathonChatContext previous,
            boolean comparisonRequested, int selectedMarathonCount) {
        if (previous == null) {
            return new ClassificationInput(question, null, null, List.of(), List.of(), null,
                    comparisonRequested, selectedMarathonCount);
        }
        List<RaceReference> ordered = previous.ordered() == null ? List.of()
                : previous.ordered().stream().limit(MAX_CONTEXT_RACES)
                    .map(race -> new RaceReference(safeName(race.getName()), race.getEventDate(), safeName(race.getLocation())))
                    .toList();
        List<RaceReference> focused = previous.focused() == null ? List.of()
                : previous.focused().stream().limit(3)
                    .map(race -> new RaceReference(safeName(race.getName()), race.getEventDate(), safeName(race.getLocation())))
                    .toList();
        String previousQuestion = previous.previousQuestion();
        if (previousQuestion != null && DIRECT_PROMPT_INJECTION.matcher(previousQuestion.toLowerCase(Locale.ROOT)).find()) {
            previousQuestion = null;
        }
        var criteria = previous.criteria() == null ? null : new CriteriaReference(
                truncate(previous.criteria().region(), 80), previous.criteria().startDateFrom(),
                previous.criteria().startDateTo(), previous.criteria().courseType(),
                previous.criteria().priceFrom(), previous.criteria().priceTo());
        return new ClassificationInput(question, truncate(previousQuestion, 500),
                truncate(previous.pendingClarification(), 300), ordered, focused, criteria,
                comparisonRequested, selectedMarathonCount);
    }

    private static String safeName(String value) {
        return truncate(value, MAX_NAME_LENGTH);
    }

    private static String truncate(String value, int max) {
        if (value == null || value.length() <= max) return value;
        return value.substring(0, max);
    }

    MarathonIntentDecision parseDecision(String raw) {
        if (raw == null || raw.isBlank()) {
            throw new IntentClassificationException("분류 모델이 빈 응답을 반환했습니다.");
        }
        try {
            JsonNode node = json.reader()
                    .with(DeserializationFeature.FAIL_ON_READING_DUP_TREE_KEY)
                    .with(DeserializationFeature.FAIL_ON_TRAILING_TOKENS)
                    .readTree(raw.strip());
            if (node == null || !node.isObject() || node.size() != 2
                    || !node.has("decision") || !node.has("category")
                    || !node.get("decision").isString() || !node.get("category").isString()) {
                throw new IllegalArgumentException("분류 응답의 JSON 구조가 올바르지 않습니다.");
            }
            Outcome outcome = Outcome.valueOf(node.get("decision").stringValue().toUpperCase(Locale.ROOT));
            Category category = Category.valueOf(node.get("category").stringValue().toUpperCase(Locale.ROOT));
            return new MarathonIntentDecision(outcome, category);
        } catch (RuntimeException error) {
            throw new IntentClassificationException("분류 응답을 검증할 수 없습니다.", error);
        }
    }

    private static String readPrompt(Resource resource) {
        try (var input = resource.getInputStream()) {
            return new String(input.readAllBytes(), StandardCharsets.UTF_8);
        } catch (IOException error) {
            throw new IllegalStateException("의도 분류 프롬프트를 읽을 수 없습니다.", error);
        }
    }

    private record ClassificationInput(
            String currentQuestion,
            String previousQuestion,
            String pendingClarification,
            List<RaceReference> previouslyPresentedRaces,
            List<RaceReference> recentReviewOrComparisonTargets,
            CriteriaReference previousCriteria,
            boolean comparisonRequested,
            int selectedMarathonCount) {}

    private record RaceReference(String name, java.time.LocalDate eventDate, String region) {}

    private record CriteriaReference(String region, java.time.LocalDate startDateFrom,
            java.time.LocalDate startDateTo, String courseType, Integer priceFrom, Integer priceTo) {}

    public static class IntentClassificationException extends RuntimeException {
        private static final long serialVersionUID = 1L;

        public IntentClassificationException(String message) {
            super(message);
        }

        public IntentClassificationException(String message, Throwable cause) {
            super(message, cause);
        }
    }
}
