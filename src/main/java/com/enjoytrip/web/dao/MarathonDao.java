package com.enjoytrip.web.dao;

import java.util.List;
import java.time.LocalDate;
import com.enjoytrip.web.model.EditionRating;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.enjoytrip.web.model.ReviewStats;
import com.enjoytrip.web.model.MarathonCourse;
import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonEdition;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.model.MarathonSummary;
import com.enjoytrip.web.model.ReviewEdition;
import com.enjoytrip.web.model.MarathonSearchArea;

@Mapper
public interface MarathonDao {

    List<MarathonSummary> findOptions();

    List<MarathonSummary> searchByName(@Param("name") String name, @Param("words") String[] words);
    List<ReviewEdition> searchReviewEditions(@Param("words") String[] words);

    List<MarathonEdition> findEditions(@Param("seriesId") String seriesId);

    List<MarathonEdition> findEditionsByMarathonId(@Param("marathonId") long marathonId);

    MarathonDetail findDetailById(@Param("marathonId") long marathonId);

    List<MarathonCourse> findCoursesByMarathonId(@Param("marathonId") long marathonId);

    int existsById(@Param("marathonId") long marathonId);

    List<MarathonRecommendationCandidate> findRecommendationCandidates(
        @Param("criteria") MarathonRecommendationCriteria criteria, @Param("area") MarathonSearchArea area);

    List<ReviewStats> findReviewStats(@Param("marathonId") long marathonId);

    List<EditionRating> previousRatings(@Param("ids") List<Long> ids, @Param("today") LocalDate today);
}
