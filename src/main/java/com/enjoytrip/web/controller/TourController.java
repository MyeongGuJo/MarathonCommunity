package com.enjoytrip.web.controller;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/tour")
public class TourController {

    private static final Set<String> OPERATIONS = Set.of(
        "ldongCode2",
        "areaBasedList2",
        "detailCommon2",
        "detailIntro2"
    );

    private static final List<String> PARAMS = List.of(
        "numOfRows",
        "pageNo",
        "lDongRegnCd",
        "lDongSignguCd",
        "contentTypeId",
        "contentId",
        "arrange"
    );

    private static final String API_URL =
        "https://apis.data.go.kr/B551011/KorService2/";

    private final HttpClient client = HttpClient.newBuilder()
        .connectTimeout(Duration.ofSeconds(5))
        .build();

    @Value("${TOUR_API_KEY:}")
    private String apiKey;

    // URL 인코딩
    private String encode(String value) {
        return URLEncoder.encode(value, StandardCharsets.UTF_8);
    }

    // 공통 오류 응답
    private ResponseEntity<Map<String, String>> error(
        HttpStatus status,
        String message
    ) {
        return ResponseEntity.status(status)
            .contentType(MediaType.APPLICATION_JSON)
            .header("X-Content-Type-Options", "nosniff")
            .body(Map.of("message", message));
    }

    // 관광공사 API 조회
    @GetMapping("/{operation}")
    public ResponseEntity<?> getTourData(
        @PathVariable String operation,
        @RequestParam Map<String, String> requestParams
    ) {

        // 허용된 API 작업인지 확인
        if (!OPERATIONS.contains(operation)) {
            return error(
                HttpStatus.NOT_FOUND,
                "지원하지 않는 관광 API 요청입니다."
            );
        }

        // API Key 확인
        if (apiKey == null || apiKey.isBlank()) {
            return error(
                HttpStatus.SERVICE_UNAVAILABLE,
                "서버 TOUR_API_KEY 설정이 필요합니다."
            );
        }

        // 기본 파라미터
        Map<String, String> values = new LinkedHashMap<>();

        values.put("numOfRows", "20");
        values.put("pageNo", "1");

        // 요청 파라미터 검증
        for (String param : PARAMS) {

            String value = requestParams.get(param);

            if (value == null) {
                continue;
            }

            // arrange만 영문 대문자 A~Q 허용
            String pattern = param.equals("arrange")
                ? "[A-Q]"
                : "[0-9]{1,10}";

            if (!value.matches(pattern)) {
                return error(
                    HttpStatus.BAD_REQUEST,
                    "잘못된 요청 파라미터입니다."
                );
            }

            if (!param.equals("arrange")) {
                long number = Long.parseLong(value);

                if (param.equals("numOfRows") && number > 2000) {
                    return error(
                        HttpStatus.BAD_REQUEST,
                        "조회 건수는 2000을 초과할 수 없습니다."
                    );
                }

                if (param.equals("pageNo") && number < 1) {
                    return error(
                        HttpStatus.BAD_REQUEST,
                        "페이지 번호는 1 이상이어야 합니다."
                    );
                }
            }

            values.put(param, value);
        }

        // API 요청 URL 구성
        List<String> query = new ArrayList<>();

        query.add("serviceKey=" + encode(apiKey));
        query.add("MobileOS=ETC");
        query.add("MobileApp=EnjoyTrip");
        query.add("_type=json");

        for (Map.Entry<String, String> entry : values.entrySet()) {
            query.add(
                entry.getKey() + "=" + encode(entry.getValue())
            );
        }

        String url = API_URL
            + operation
            + "?"
            + String.join("&", query);

        // 외부 API 요청
        try {

            HttpRequest request = HttpRequest.newBuilder()
                .uri(URI.create(url))
                .timeout(Duration.ofSeconds(20))
                .GET()
                .build();

            HttpResponse<String> upstream = client.send(
                request,
                HttpResponse.BodyHandlers.ofString(
                    StandardCharsets.UTF_8
                )
            );

            if (upstream.statusCode() != 200) {
                return error(
                    HttpStatus.BAD_GATEWAY,
                    "관광공사 API 요청에 실패했습니다."
                );
            }

            return ResponseEntity.ok()
                .contentType(MediaType.APPLICATION_JSON)
                .header("X-Content-Type-Options", "nosniff")
                .body(upstream.body());

        } catch (InterruptedException e) {

            Thread.currentThread().interrupt();

            return error(
                HttpStatus.BAD_GATEWAY,
                "관광공사 API 요청이 중단되었습니다."
            );

        } catch (IOException e) {

            return error(
                HttpStatus.BAD_GATEWAY,
                "관광공사 API 서버에 연결할 수 없습니다."
            );
        }
    }
}