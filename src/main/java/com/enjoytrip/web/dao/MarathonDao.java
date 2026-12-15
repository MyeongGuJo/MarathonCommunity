package com.enjoytrip.web.dao;

import java.time.LocalDate;
import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.enjoytrip.web.model.MarathonCourse;
import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonSummary;

@Mapper
public interface MarathonDao {

    List<MarathonSummary> findOptions();

    MarathonDetail findDetailById(@Param("marathonId") long marathonId);

    List<MarathonCourse> findCoursesByMarathonId(@Param("marathonId") long marathonId);

    int existsById(@Param("marathonId") long marathonId);

    List<MarathonRecommendationCandidate> findRecommendationCandidates(
        @Param("region") String region,
        @Param("startDateFrom") LocalDate startDateFrom,
        @Param("startDateTo") LocalDate startDateTo,
        @Param("courseType") String courseType,
        @Param("priceFrom") Integer priceFrom,
        @Param("priceTo") Integer priceTo
    );
}
