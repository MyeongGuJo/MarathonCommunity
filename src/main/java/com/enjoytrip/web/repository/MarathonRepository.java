package com.enjoytrip.web.repository;

import java.util.List;
import java.time.LocalDate;
import com.enjoytrip.web.model.EditionRating;

import com.enjoytrip.web.model.MarathonSchedule;
import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonEdition;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.model.MarathonSummary;
import com.enjoytrip.web.model.ReviewEdition;

public interface MarathonRepository {

    List<MarathonSummary> findOptions();

    List<MarathonSummary> searchByName(String name);
    List<ReviewEdition> searchReviewEditions(String name);

    MarathonDetail findDetailById(long marathonId);

    boolean existsById(long marathonId);

    List<MarathonRecommendationCandidate> findRecommendationCandidates(
        MarathonRecommendationCriteria marathonRecommendationCriteria);

    List<MarathonEdition> findEditionsByMarathonId(long marathonId);

    MarathonSchedule findScheduleById(long marathonId);

    List<EditionRating> previousRatings(List<Long> ids, LocalDate today);
}
