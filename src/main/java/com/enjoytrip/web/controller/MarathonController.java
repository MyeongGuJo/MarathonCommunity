package com.enjoytrip.web.controller;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonSummary;
import com.enjoytrip.web.service.MarathonService;

/** 마라톤 선택 목록 및 대회 상세 조회 REST API. */
@RestController
@RequestMapping("/api/marathons")
public class MarathonController {

    private final MarathonService marathonService;

    public MarathonController(MarathonService marathonService) {
        this.marathonService = marathonService;
    }

    @GetMapping("/options")
    public List<MarathonSummary> options() {
        return marathonService.findOptions();
    }

    @GetMapping("/{id}")
    public MarathonDetail detail(@PathVariable("id") long id) {
        MarathonDetail detail = marathonService.findDetail(id);
        if (detail == null) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "마라톤 대회를 찾을 수 없습니다.");
        }
        return detail;
    }
}
