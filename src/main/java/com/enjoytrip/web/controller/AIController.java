package com.enjoytrip.web.controller;

import com.enjoytrip.web.model.MarathonChatContext;
import com.enjoytrip.web.model.MarathonChatResponse;
import com.enjoytrip.web.model.MarathonIntentDecision;
import com.enjoytrip.web.model.MarathonIntentDecision.Outcome;
import com.enjoytrip.web.model.MarathonReviewSummaryResponse;
import com.enjoytrip.web.model.RunningPreferences;
import com.enjoytrip.web.service.ChatHistory;
import com.enjoytrip.web.service.ChatHistory.Guest;
import com.enjoytrip.web.service.ChatHistory.Turn;
import com.enjoytrip.web.service.MarathonChatService;
import com.enjoytrip.web.service.MarathonIntentClassifier;
import com.enjoytrip.web.service.MarathonReviewSummaryService;
import com.enjoytrip.web.service.MemberService;
import com.enjoytrip.web.service.TravelChatService;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import jakarta.servlet.http.HttpSession;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.web.util.WebUtils;

@RestController
@RequestMapping("/ai")
public class AIController {

    private static final Logger log = LoggerFactory.getLogger(AIController.class);
    private static final String REJECTION_MESSAGE = "런슐랭 가이드는 마라톤 대회 추천 및 참가 정보 안내를 위한 서비스입니다. 대회 일정, 참가비, 코스, 후기 및 대회 비교와 관련된 질문을 입력해 주세요.";
    private static final String CLARIFY_MESSAGE = "어떤 지역, 개최 시기 또는 참가 종목의 마라톤 대회를 찾으시나요? 예: 서울에서 열리는 10km 대회를 추천해 줘.";

    public record ChatRequest(String message) {}
    public record MarathonChatRequest(String message, String conversationId, Boolean personalized,
            List<Long> comparisonIds) {}
    public record ChatResponse(String answer) {}

    static final String CONVERSATIONS = AIController.class.getName() + ".conversations";
    private static final int MAX_CONVERSATIONS = 8;

    private final MemberService members;
    private final ChatHistory history;
    private final TravelChatService travelChat;
    private final MarathonChatService marathonChat;
    private final MarathonReviewSummaryService reviewSummary;
    private final MarathonIntentClassifier intentClassifier;

    public AIController(TravelChatService travelChat, MarathonChatService marathonChat,
            MarathonReviewSummaryService reviewSummary, MemberService members, ChatHistory history,
            MarathonIntentClassifier intentClassifier) {
        this.history = history;
        this.members = members;
        this.travelChat = travelChat;
        this.marathonChat = marathonChat;
        this.reviewSummary = reviewSummary;
        this.intentClassifier = intentClassifier;
    }

    @PostMapping("/chat")
    public ChatResponse chat(@RequestBody ChatRequest request) {
        return new ChatResponse(travelChat.answer(request.message()));
    }

    @PostMapping("/marathons/chat")
    public MarathonChatResponse marathonChat(@RequestBody MarathonChatRequest request, HttpSession session,
            @RequestHeader(value = "X-CSRF-Token", required = false) String token) {
        if ((session.getAttribute("memberId") != null || token != null)
                && (token == null || !token.equals(session.getAttribute("csrf")))) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "로그인 상태가 변경됐어요. 새로고침해 주세요.");
        }

        Long owner = null;
        RunningPreferences prefs = null;
        if (session.getAttribute("memberId") instanceof Long memberId) {
            var account = members.account(memberId);
            if (account == null || !java.util.Objects.equals(session.getAttribute("version"), account.version())) {
                throw new ResponseStatusException(HttpStatus.UNAUTHORIZED);
            }
            owner = memberId;
            prefs = members.preferences(memberId);
        }

        boolean personalized = Boolean.TRUE.equals(request.personalized());
        if (personalized && request.comparisonIds() != null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "맞춤 추천과 대회 비교 요청은 함께 사용할 수 없습니다.");
        }
        if (personalized && prefs == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "로그인 후 러닝 취향을 먼저 설정해 주세요.");
        }
        validateQuestion(request.message());
        if (request.comparisonIds() != null) validateComparisonIds(request.comparisonIds());

        String id = request.conversationId();
        var conversations = owner == null ? conversations(session) : null;
        Guest guest = null;
        MarathonChatContext previous = null;
        boolean existingConversation = false;
        if (owner == null) {
            synchronized (conversations) {
                guest = conversations.get(id);
            }
            if (guest != null) {
                previous = guest.context();
                existingConversation = true;
            }
        } else if (id != null) {
            previous = history.context(owner, id);
            existingConversation = true;
        }
        if (!existingConversation) {
            id = UUID.randomUUID().toString();
        }

        String contextQuestion = personalized ? "내 취향으로 추천해줘" : request.message();
        if (!personalized) {
            MarathonIntentDecision decision;
            try {
                decision = intentClassifier.classify(contextQuestion, previous,
                        request.comparisonIds() != null,
                        request.comparisonIds() == null ? 0 : request.comparisonIds().size());
                if (decision == null) throw new IllegalStateException("분류 결과가 비어 있습니다.");
            } catch (RuntimeException unavailable) {
                log.warn("마라톤 질문 의도 분류 실패: {}", unavailable.getClass().getSimpleName());
                throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE,
                        "질문 의도를 확인할 수 없어 요청을 처리하지 못했어요. 잠시 후 다시 시도해 주세요.");
            }
            if (decision.decision() == Outcome.REJECT) {
                return recordNonAllowedTurn(owner, conversations, guest, existingConversation,
                        id, previous, request.message(), REJECTION_MESSAGE, false);
            }
            if (decision.decision() == Outcome.CLARIFY) {
                return recordNonAllowedTurn(owner, conversations, guest, existingConversation,
                        id, previous, request.message(), CLARIFY_MESSAGE, true);
            }
        }

        MarathonChatResponse response;
        if (request.comparisonIds() != null) {
            response = marathonChat.comparePicks(request.message(), request.comparisonIds());
        } else if (personalized) {
            response = marathonChat.personalized(prefs);
        } else if (prefs != null) {
            response = marathonChat.answer(request.message(), previous, prefs);
        } else {
            response = previous == null ? marathonChat.answer(request.message())
                    : marathonChat.answer(request.message(), previous);
        }

        MarathonChatContext context = MarathonChatContext.next(previous, contextQuestion, response);
        MarathonChatResponse result = response.withConversationId(id);
        Turn turn = new Turn(request.message(), result.answer());
        if (owner != null) {
            history.save(owner, context, result, List.of(turn), !existingConversation);
        } else {
            synchronized (conversations) {
                List<Turn> turns = guest == null ? new ArrayList<>() : new ArrayList<>(guest.turns());
                turns.add(turn);
                conversations.put(id, new Guest(context, result, turns));
                if (conversations.size() > MAX_CONVERSATIONS) conversations.pollFirstEntry();
            }
        }
        return result;
    }

    private MarathonChatResponse recordNonAllowedTurn(Long owner,
            LinkedHashMap<String, Guest> conversations, Guest guest, boolean existingConversation,
            String id, MarathonChatContext previous, String question, String answer, boolean clarificationNeeded) {
        MarathonChatContext preservedContext = previous == null ? MarathonChatContext.empty() : previous;
        if (clarificationNeeded) preservedContext = preservedContext.withPendingClarification(answer);
        Turn turn = new Turn(question, answer);

        if (owner != null) {
            if (existingConversation) {
                // Preserve prior recommendation data; only clarification metadata changes when needed.
                MarathonChatResponse updated = history.response(owner, id)
                        .withAnswer(answer).withConversationId(id);
                history.appendTurn(owner, id, turn, preservedContext, updated);
                return updated;
            }
            MarathonChatResponse initial = emptyResponse(answer, id);
            history.save(owner, preservedContext, initial, List.of(turn), true);
            return initial;
        }

        MarathonChatResponse savedResponse;
        synchronized (conversations) {
            List<Turn> turns = guest == null ? new ArrayList<>() : new ArrayList<>(guest.turns());
            turns.add(turn);
            savedResponse = guest == null || guest.response() == null
                    ? emptyResponse(answer, id)
                    : guest.response().withAnswer(answer).withConversationId(id);
            conversations.put(id, new Guest(preservedContext, savedResponse, turns));
            if (conversations.size() > MAX_CONVERSATIONS) conversations.pollFirstEntry();
        }
        return savedResponse;
    }

    private static MarathonChatResponse emptyResponse(String answer, String conversationId) {
        return new MarathonChatResponse(answer, null, List.of(), List.of(), null, conversationId);
    }

    private static void validateQuestion(String question) {
        if (question == null || question.isBlank() || question.length() > 500) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "질문을 1~500자로 입력해 주세요.");
        }
    }

    private static void validateComparisonIds(List<Long> ids) {
        if (ids.size() < 2 || ids.size() > 3 || ids.stream().anyMatch(value -> value == null || value <= 0)
                || new java.util.HashSet<>(ids).size() != ids.size()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "비교할 대회 2~3곳을 선택해 주세요.");
        }
    }

    @SuppressWarnings("unchecked")
    private LinkedHashMap<String, Guest> conversations(HttpSession session) {
        synchronized (WebUtils.getSessionMutex(session)) {
            Object saved = session.getAttribute(CONVERSATIONS);
            if (saved != null) return (LinkedHashMap<String, Guest>) saved;
            var created = new LinkedHashMap<String, Guest>(16, 0.75f, true);
            session.setAttribute(CONVERSATIONS, created);
            return created;
        }
    }

    @PostMapping("/marathons/{id}/reviews/summary")
    public MarathonReviewSummaryResponse summarizeReviews(@PathVariable("id") long id) {
        return reviewSummary.summarizeReviews(id);
    }

    @ExceptionHandler(ResponseStatusException.class)
    public ResponseEntity<Map<String, String>> handleChatError(ResponseStatusException error) {
        return ResponseEntity.status(error.getStatusCode())
                .body(Map.of("message", error.getReason() != null ? error.getReason() : ""));
    }
}
