package com.enjoytrip.web.model;

import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

/** 게시글에 연결된 마라톤 정보 및 게시글 작성/수정 선택 목록에 사용하는 요약 DTO. */
public class MarathonSummary implements MarathonSchedule {

    private Long marathonId;
    private String name;
    private LocalDate eventDate;
    private String location;
    private String detailUrl;
    private List<String> courseTypes = new ArrayList<>();

    public Long getMarathonId() {
        return marathonId;
    }

    public void setMarathonId(Long marathonId) {
        this.marathonId = marathonId;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }

    public LocalDate getEventDate() {
        return eventDate;
    }

    public void setEventDate(LocalDate eventDate) {
        this.eventDate = eventDate;
    }

    public String getLocation() {
        return location;
    }

    public void setLocation(String location) {
        this.location = location;
    }

    public String getDetailUrl() {
        return detailUrl;
    }

    public void setDetailUrl(String detailUrl) {
        this.detailUrl = detailUrl;
    }

    public List<String> getCourseTypes() {
        return courseTypes;
    }

    public void setCourseTypes(List<String> courseTypes) {
        this.courseTypes = courseTypes == null ? new ArrayList<>() : courseTypes;
    }

    private LocalDate endDate;
    public LocalDate getEndDate() { return endDate; }
    public void setEndDate(LocalDate endDate) { this.endDate = endDate; }

    private LocalDate regStartDate;
    public LocalDate getRegStartDate() { return regStartDate; }
    public void setRegStartDate(LocalDate regStartDate) { this.regStartDate = regStartDate; }

    private LocalDate regEndDate;
    public LocalDate getRegEndDate() { return regEndDate; }
    public void setRegEndDate(LocalDate regEndDate) { this.regEndDate = regEndDate; }

    private MarathonStatusOverride statusOverride = MarathonStatusOverride.NORMAL;
    public MarathonStatusOverride getStatusOverride() { return statusOverride; }
    public void setStatusOverride(MarathonStatusOverride value) { statusOverride = value; }

    @Override
    public LocalDate raceStart() { return eventDate; }

    private Double previousYearRating;
    public Double getPreviousYearRating() { return previousYearRating; }
    public void setPreviousYearRating(Double value) { previousYearRating = value; }
}
