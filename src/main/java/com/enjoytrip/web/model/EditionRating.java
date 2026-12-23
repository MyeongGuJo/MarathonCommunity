package com.enjoytrip.web.model;

public record EditionRating(long marathonId, long sourceId, int year, String courseType, long ratingCount,
        double beginner, double personalBest, double scenery) {}
