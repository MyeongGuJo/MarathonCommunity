package com.enjoytrip.web.repository;

import java.util.List;

import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.model.MarathonSummary;

public interface MarathonRepository {

    List<MarathonSummary> findOptions();

    MarathonDetail findDetailById(long marathonId);

    boolean existsById(long marathonId);

    List<MarathonRecommendationCandidate> findRecommendationCandidates(
        MarathonRecommendationCriteria marathonRecommendationCriteria);
}
