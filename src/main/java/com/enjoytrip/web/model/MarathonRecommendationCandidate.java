package com.enjoytrip.web.model;

import java.time.LocalDate;

public class MarathonRecommendationCandidate implements MarathonSchedule {
    private Long marathonId;
    private String name;
    private String region;
    private LocalDate startDate;
    private Long courseId;
    private String courseName;
    private String courseType;
    private Integer price;
    
    public String getName() {
        return name;
    }
    public void setName(String name) {
        this.name = name;
    }
    public String getRegion() {
        return region;
    }
    public void setRegion(String region) {
        this.region = region;
    }
    public LocalDate getStartDate() {
        return startDate;
    }
    public void setStartDate(LocalDate startDate) {
        this.startDate = startDate;
    }
    public String getCourseType() {
        return courseType;
    }
    public void setCourseType(String courseType) {
        this.courseType = courseType;
    }
    public Long getMarathonId() {
        return marathonId;
    }
    public void setMarathonId(Long marathonId) {
        this.marathonId = marathonId;
    }
    public Long getCourseId() {
        return courseId;
    }
    public void setCourseId(Long courseId) {
        this.courseId = courseId;
    }
    public String getCourseName() {
        return courseName;
    }
    public void setCourseName(String courseName) {
        this.courseName = courseName;
    }
    public Integer getPrice() {
        return price;
    }
    public void setPrice(Integer price) {
        this.price = price;
    }

    @Override
    public String toString() {
        return "MarathonRecommendationCandidate{"
            + "marathonId=" + marathonId
            + ", name='" + name + '\''
            + ", region='" + region + '\''
            + ", startDate=" + startDate
            + ", courseId=" + courseId
            + ", courseName='" + courseName + '\''
            + ", courseType='" + courseType + '\''
            + ", price=" + price
            + '}';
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
    public LocalDate raceStart() { return startDate; }

    private Match match;
    public Match getMatch() { return match; }
    public void setMatch(Match match) { this.match = match; }

    public record Match(java.util.List<String> reasons, EditionRating rating) {}
}
