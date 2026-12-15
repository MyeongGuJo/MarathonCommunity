package com.enjoytrip.web.model;

import java.time.LocalDate;

public class MarathonRecommendationCandidate {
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
}
