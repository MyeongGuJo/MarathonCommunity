package com.enjoytrip.web.service;

import java.util.Arrays;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;

import org.springframework.ai.chat.client.ChatClient;
import org.springframework.ai.chat.messages.UserMessage;
import org.springframework.ai.tool.ToolCallback;
import org.springframework.ai.tool.ToolCallbackProvider;
import org.springframework.ai.tool.execution.ToolExecutionException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

import com.enjoytrip.web.planner.TravelPlanner;
import com.enjoytrip.web.resource.AttractionToolResource;

@Service
public class TravelChatService {
    private final Map<String, ToolCallback> tools;
    private final ObjectMapper json;
    private final ChatClient chat;
    private final TravelPlanner planner;

    public TravelChatService(ToolCallbackProvider tourToolCallbacks, ObjectMapper json,
                            ChatClient.Builder builder,
                            TravelPlanner planner,
                            @Value("classpath:prompts/attraction-summary.txt") Resource prompt) {
        this.tools = Arrays.stream(tourToolCallbacks.getToolCallbacks())
            .collect(Collectors.toMap(tool -> tool.getToolDefinition().name(), Function.identity()));
        this.json = json;
        this.chat = builder.defaultSystem(prompt).build();
        this.planner = planner;
    }

    public String answer(String question) {
        if (question == null || question.isBlank() || question.length() > 500) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                "질문을 1~500자로 입력해 주세요.");
        }
        var plan = planner.plan(question);
        if (plan.isEmpty()) {
            return "어느 지역을 볼까요? 서울, 부산, 제주, 강원 등 원하는 지역을 골라 주세요.";
        }

        AttractionToolResource resource = execute(plan);
        JsonNode list = resource.list();
        JsonNode detail = resource.detail();

        if (detail != null) {
            return introduce(question, list == null ? json.createArrayNode() : list, detail);
        }

        if (plan.regionName() != null && (list == null || list.isEmpty())) {
            return plan.regionName() + "에서 조회된 관광지가 없어요.";
        }
        if (plan.regionName() == null) {
            return "조회된 관광지 상세 정보가 없어요.";
        }
        if (plan.listOnly()) {
            var answer = new StringBuilder(plan.regionName()).append(" 관광지 목록이에요.\n");
            for (var place : list) {
                answer.append("\n• ").append(place.path("title").asString())
                    .append(" (ID ").append(place.path("contentId").asString()).append(")");
            }
            return answer.append("\n\n‘ID 번호 소개해 줘’라고 입력하면 상세 정보를 볼 수 있어요.").toString();
        }
        return "조회된 관광지 상세 정보가 없어요.";
    }

    private AttractionToolResource execute(TravelPlanner.Plan plan) {
        JsonNode list = null;
        JsonNode detail = null;
        for (var step : plan.steps()) {
            String argument = step.argument();
            if (step.kind() == TravelPlanner.Step.Kind.SEARCH_ATTRACTION) {
                list = callTool("searchAttractions", "regionCode", argument);
            } else if (step.kind() == TravelPlanner.Step.Kind.GET_ATTRACTION_DETAIL) {
                if (argument == null) {
                    if (list == null || list.isEmpty()) return AttractionToolResource.empty();
                    argument = list.get(0).path("contentId").asString("");
                }
                if (argument.isBlank()) return new AttractionToolResource(list, null);
                detail = callTool("getAttractionDetail", "contentId", argument);
            }
        }
        return new AttractionToolResource(list, detail);
    }

    private JsonNode callTool(String name, String argument, String value) {
        var tool = tools.get(name);
        if (tool == null) {
            throw new ResponseStatusException(HttpStatus.NOT_IMPLEMENTED, "요청한 Tool을 사용할 수 없습니다.");
        }
        String input = json.writeValueAsString(Map.of(argument, value));
        try {
            return json.readTree(tools.get(name).call(input));
        } catch (ToolExecutionException e) {
            if (e.getCause() instanceof ResponseStatusException cause) throw cause;
            throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "관광지 조회 중 문제가 발생했습니다.");
        }
    }

    private String introduce(String question, JsonNode list, JsonNode detail) {
        if (detail == null || detail.isNull()) return "해당 ID의 관광지 상세 정보가 없어요.";
        String summary = "관광공사에 등록된 소개글이 없어요.";
        if (!detail.path("overview").asString("").isBlank()) {
            String data = json.writeValueAsString(Map.of("question", question, "list", list, "detail", detail));
            try {
                summary = chat.prompt().messages(new UserMessage(data)).call().content();
            } catch (RuntimeException e) {
                throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "AI 소개를 생성하지 못했어요. 잠시 후 다시 시도해 주세요.");
            }
            if (summary == null || summary.isBlank()) {
                throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "AI가 빈 답변을 반환했어요. 다시 시도해 주세요.");
            }
        }
        String address = detail.path("address").asString("");
        return detail.path("title").asString() + "\n" + summary.strip() + "\n\n주소 · "
            + (address.isBlank() ? "등록된 주소가 없어요." : address);
    }
}
