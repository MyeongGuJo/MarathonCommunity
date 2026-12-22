package com.enjoytrip.web.controller;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.model.BoardPage;
import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonEdition;
import com.enjoytrip.web.model.MarathonSummary;
import com.enjoytrip.web.service.BoardService;
import com.enjoytrip.web.service.MarathonService;

/** 마라톤 선택 목록, 대회 상세 및 대회별 리뷰 조회 REST API. */
@RestController
@RequestMapping("/api/marathons")
public class MarathonController {

    private final MarathonService marathonService;
    private final BoardService boardService;

    public MarathonController(MarathonService marathonService, BoardService boardService) {
        this.marathonService = marathonService;
        this.boardService = boardService;
    }

    @GetMapping("/options")
    public List<MarathonSummary> options() {
        return marathonService.findOptions();
    }

    @GetMapping("/search")
    public List<MarathonSummary> searchByName(@RequestParam("name") String name) {
        return marathonService.searchMarathonsByName(name);
    }

    @GetMapping("/{id}")
    public MarathonDetail detail(@PathVariable("id") long id) {
        MarathonDetail detail = marathonService.findDetail(id);
        if (detail == null) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "마라톤 대회를 찾을 수 없습니다.");
        }
        return detail;
    }

    @GetMapping("/{id}/reviews")
    public BoardPage reviews(
        @PathVariable("id") long id,
        @RequestParam(name = "page", defaultValue = "1") int page
    ) {
        if (!marathonService.exists(id)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "마라톤 대회를 찾을 수 없습니다.");
        }
        return boardService.findMarathonReviews(id, page);
    }

    @GetMapping("/{id}/editions")
    public List<MarathonEdition> editions(@PathVariable("id") long id) {
        return marathonService.findEditions(id);
    }
}
