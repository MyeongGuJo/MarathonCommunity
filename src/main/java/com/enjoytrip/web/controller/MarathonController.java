package com.enjoytrip.web.controller;

import java.util.List;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.enjoytrip.web.model.MarathonSummary;
import com.enjoytrip.web.service.MarathonService;

/** 게시글 작성/수정 화면에서 사용할 마라톤 선택 목록 API. */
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
}
