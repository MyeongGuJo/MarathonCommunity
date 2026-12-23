package com.enjoytrip.web.model;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;

/** 마라톤 대회 상세 조회 API 응답 DTO. */
public class MarathonDetail implements MarathonSchedule {

    private String seriesId;
    private Integer editionYear;
    private List<MarathonEdition> editions = List.of();
    private MarathonEdition previousEdition;
    private MarathonEdition nextEdition;

    public String getSeriesId() { return seriesId; }
    public void setSeriesId(String seriesId) { this.seriesId = seriesId; }
    public Integer getEditionYear() { return editionYear; }
    public void setEditionYear(Integer editionYear) { this.editionYear = editionYear; }
    public List<MarathonEdition> getEditions() { return editions; }
    public void setEditions(List<MarathonEdition> editions) { this.editions = editions; }
    public MarathonEdition getPreviousEdition() { return previousEdition; }
    public void setPreviousEdition(MarathonEdition previousEdition) { this.previousEdition = previousEdition; }
    public MarathonEdition getNextEdition() { return nextEdition; }
    public void setNextEdition(MarathonEdition nextEdition) { this.nextEdition = nextEdition; }

    private Long marathonId;
    private String externalId;
    private String slug;
    private String name;
    private String description;
    private String type;
    private Integer scale;
    private String officialSite;
    private LocalDate startDate;
    private LocalDate endDate;
    private LocalTime startTime;
    private LocalTime endTime;
    private LocalDate regStartDate;
    private LocalDate regEndDate;
    private String region;
    private String venue;
    private String address;
    private BigDecimal latitude;
    private BigDecimal longitude;
    private MarathonExtraInfo extraInfo;
    private List<MarathonCourse> courses;

    public Long getMarathonId() {
        return marathonId;
    }

    public void setMarathonId(Long marathonId) {
        this.marathonId = marathonId;
    }

    public String getExternalId() {
        return externalId;
    }

    public void setExternalId(String externalId) {
        this.externalId = externalId;
    }

    public String getSlug() {
        return slug;
    }

    public void setSlug(String slug) {
        this.slug = slug;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }

    public String getDescription() {
        return description;
    }

    public void setDescription(String description) {
        this.description = description;
    }

    public String getType() {
        return type;
    }

    public void setType(String type) {
        this.type = type;
    }

    public Integer getScale() {
        return scale;
    }

    public void setScale(Integer scale) {
        this.scale = scale;
    }

    public String getOfficialSite() {
        return officialSite;
    }

    public void setOfficialSite(String officialSite) {
        this.officialSite = officialSite;
    }

    public LocalDate getStartDate() {
        return startDate;
    }

    public void setStartDate(LocalDate startDate) {
        this.startDate = startDate;
    }

    public LocalDate getEndDate() {
        return endDate;
    }

    public void setEndDate(LocalDate endDate) {
        this.endDate = endDate;
    }

    public LocalTime getStartTime() {
        return startTime;
    }

    public void setStartTime(LocalTime startTime) {
        this.startTime = startTime;
    }

    public LocalTime getEndTime() {
        return endTime;
    }

    public void setEndTime(LocalTime endTime) {
        this.endTime = endTime;
    }

    public LocalDate getRegStartDate() {
        return regStartDate;
    }

    public void setRegStartDate(LocalDate regStartDate) {
        this.regStartDate = regStartDate;
    }

    public LocalDate getRegEndDate() {
        return regEndDate;
    }

    public void setRegEndDate(LocalDate regEndDate) {
        this.regEndDate = regEndDate;
    }

    public String getRegion() {
        return region;
    }

    public void setRegion(String region) {
        this.region = region;
    }

    public String getVenue() {
        return venue;
    }

    public void setVenue(String venue) {
        this.venue = venue;
    }

    public String getAddress() {
        return address;
    }

    public void setAddress(String address) {
        this.address = address;
    }

    public BigDecimal getLatitude() {
        return latitude;
    }

    public void setLatitude(BigDecimal latitude) {
        this.latitude = latitude;
    }

    public BigDecimal getLongitude() {
        return longitude;
    }

    public void setLongitude(BigDecimal longitude) {
        this.longitude = longitude;
    }

    public MarathonExtraInfo getExtraInfo() {
        return extraInfo;
    }

    public void setExtraInfo(MarathonExtraInfo extraInfo) {
        this.extraInfo = extraInfo;
    }

    public List<MarathonCourse> getCourses() {
        return courses;
    }

    public void setCourses(List<MarathonCourse> courses) {
        this.courses = courses;
    }

    private MarathonStatusOverride statusOverride = MarathonStatusOverride.NORMAL;
    public MarathonStatusOverride getStatusOverride() { return statusOverride; }
    public void setStatusOverride(MarathonStatusOverride value) { statusOverride = value; }

    @Override
    public LocalDate raceStart() { return startDate; }

    private List<ReviewStats> reviewStats = List.of();
    private List<ReviewStats> previousReviewStats = List.of();

    public List<ReviewStats> getReviewStats() { return reviewStats; }
    public void setReviewStats(List<ReviewStats> value) { reviewStats = value; }
    public List<ReviewStats> getPreviousReviewStats() { return previousReviewStats; }
    public void setPreviousReviewStats(List<ReviewStats> value) { previousReviewStats = value; }

    private MarathonEdition previousFinishedEdition;
    public MarathonEdition getPreviousFinishedEdition() { return previousFinishedEdition; }
    public void setPreviousFinishedEdition(MarathonEdition value) { previousFinishedEdition = value; }
}
