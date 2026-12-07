package com.enjoytrip.web.service;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Set;
import java.util.StringJoiner;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

@Service
public class TourService {

    private static final String BASE_URL = "https://apis.data.go.kr/B551011/KorService2/";
    private static final Set<String> OPERATIONS = Set.of(
        "ldongCode2", "areaBasedList2", "detailCommon2", "detailIntro2"
    );
    private static final Set<String> PARAMS = Set.of(
        "numOfRows", "pageNo", "lDongRegnCd", "lDongSignguCd", "contentTypeId", "contentId", "arrange"
    );

    private final HttpClient client = HttpClient.newBuilder()
        .connectTimeout(Duration.ofSeconds(5))
        .build();
    private final String apiKey;

    public TourService(@Value("${TOUR_API_KEY:}") String apiKey) {
        this.apiKey = apiKey;
    }

    public String query(String operation, Map<String, String> params) {
        if (!OPERATIONS.contains(operation)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "지원하지 않는 관광 API 요청입니다.");
        }
        if (apiKey.isBlank()) {
            throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "서버 TOUR_API_KEY 설정이 필요합니다.");
        }

        Map<String, String> values = new LinkedHashMap<>();
        values.put("serviceKey", apiKey);
        values.put("MobileOS", "ETC");
        values.put("MobileApp", "EnjoyTrip");
        values.put("_type", "json");
        values.put("numOfRows", "20");
        values.put("pageNo", "1");
        for (var entry : params.entrySet()) {
            if (PARAMS.contains(entry.getKey())) {
                validate(entry.getKey(), entry.getValue());
                values.put(entry.getKey(), entry.getValue());
            }
        }

        StringJoiner query = new StringJoiner("&");
        values.forEach((key, value) -> query.add(key + "=" + URLEncoder.encode(value, StandardCharsets.UTF_8)));
        HttpRequest request = HttpRequest.newBuilder(URI.create(BASE_URL + operation + "?" + query))
            .timeout(Duration.ofSeconds(20))
            .GET()
            .build();
        try {
            var response = client.send(request, HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
            if (response.statusCode() != 200) {
                throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "관광공사 API 요청에 실패했습니다.");
            }
            return response.body();
        } catch (InterruptedException e) {
            Thread.currentThread().interrupt();
            throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "관광공사 API 요청이 중단되었습니다.");
        } catch (IOException e) {
            throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "관광공사 API 서버에 연결할 수 없습니다.");
        }
    }

    private static void validate(String name, String value) {
        String pattern = name.equals("arrange") ? "[A-Q]" : "[0-9]{1,10}";
        if (!value.matches(pattern)) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "잘못된 요청 파라미터입니다.");
        }
        if (name.equals("numOfRows") && Long.parseLong(value) > 2000) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "조회 건수는 2000을 초과할 수 없습니다.");
        }
        if (name.equals("pageNo") && Long.parseLong(value) < 1) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "페이지 번호는 1 이상이어야 합니다.");
        }
    }
}
