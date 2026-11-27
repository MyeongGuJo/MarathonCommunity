package com.enjoytrip.web.service;

import java.util.List;
import java.util.Map;
import java.util.ArrayList;
import java.util.Collections;
import java.util.stream.StreamSupport;

import org.jspecify.annotations.Nullable;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

import tools.jackson.core.JacksonException;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

@Service
public class AttractionService {
    public record Summary(String contentId, String title) {}
    public record Detail(String contentId, String title, String address, String overview) {}

    private final TourService tour;
    private final ObjectMapper json;

    public AttractionService(TourService tour, ObjectMapper json) {
        this.tour = tour;
        this.json = json;
    }

    public List<Summary> search(String regionCode) {
        var rows = items("areaBasedList2", Map.of("lDongRegnCd", regionCode, "contentTypeId", "12",
            "numOfRows", "30", "pageNo", "1", "arrange", "A"));
        var candidates = rows.stream()
            .map(row -> new Summary(row.path("contentid").asString(""), row.path("title").asString("")))
            .filter(item -> !item.contentId().isBlank() && !item.title().isBlank())
            .collect(java.util.stream.Collectors.collectingAndThen(
                java.util.stream.Collectors.toCollection(ArrayList::new),
                list -> {
                    Collections.shuffle(list);
                    return list;
                }));
        return candidates.stream().limit(3).toList();
    }

    public @Nullable Detail detail(String contentId) {
        if (contentId == null) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "관광지 ID는 필수입니다.");
        }
        return items("detailCommon2", Map.of("contentId", contentId)).stream()
            .filter(row -> contentId.equals(row.path("contentid").asString("")))
            .map(row -> new Detail(contentId, row.path("title").asString(""),
                row.path("addr1").asString(""), row.path("overview").asString("")))
            .findFirst().orElse(null);
    }

    private List<JsonNode> items(String operation, Map<String, String> params) {
        JsonNode response;
        try {
            response = json.readTree(tour.query(operation, params)).path("response");
        } catch (JacksonException e) {
            throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "관광공사 응답을 읽을 수 없습니다.");
        }
        if (!response.path("header").path("resultCode").asString("").matches("0+")) {
            throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "관광공사 조회에 실패했습니다. 인증키와 호출 한도를 확인해 주세요.");
        }
        var item = response.path("body").path("items").path("item");
        if (item.isObject()) return List.of(item);
        if (!item.isArray()) return List.of();
        return StreamSupport.stream(item.spliterator(), false).toList();
    }
}
