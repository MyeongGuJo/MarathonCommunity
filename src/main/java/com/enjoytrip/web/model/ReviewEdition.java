package com.enjoytrip.web.model;

public class ReviewEdition extends MarathonSummary {
    private String seriesId;
    private Integer editionYear;
    private boolean hasReviews;

    public String getSeriesId() { return seriesId; }
    public void setSeriesId(String seriesId) { this.seriesId = seriesId; }
    public Integer getEditionYear() { return editionYear; }
    public void setEditionYear(Integer editionYear) { this.editionYear = editionYear; }
    public boolean hasReviews() { return hasReviews; }
    public void setHasReviews(boolean hasReviews) { this.hasReviews = hasReviews; }
}
