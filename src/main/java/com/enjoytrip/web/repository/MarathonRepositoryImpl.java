package com.enjoytrip.web.repository;

import java.time.LocalDate;
import java.util.List;

import org.springframework.stereotype.Repository;

import com.enjoytrip.web.dao.MarathonDao;
import com.enjoytrip.web.model.MarathonCourse;
import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonSummary;

@Repository
public class MarathonRepositoryImpl implements MarathonRepository {

    private final MarathonDao dao;

    public MarathonRepositoryImpl(MarathonDao dao) {
        this.dao = dao;
    }

    @Override
    public List<MarathonSummary> findOptions() {
        return dao.findOptions();
    }

    @Override
    public MarathonDetail findDetailById(long marathonId) {
        MarathonDetail detail = dao.findDetailById(marathonId);
        if (detail == null) {
            return null;
        }
        List<MarathonCourse> courses = dao.findCoursesByMarathonId(marathonId);
        detail.setCourses(courses == null ? List.of() : courses);
        return detail;
    }

    @Override
    public boolean existsById(long marathonId) {
        return dao.existsById(marathonId) > 0;
    }

    @Override
    public List<MarathonRecommendationCandidate> findRecommendationCandidates (
        String region, LocalDate startDateFrom, LocalDate startDateTo,
        String courseType, Integer priceFrom, Integer priceTo) {

        return dao.findRecommendationCandidates(region, startDateFrom, startDateTo, courseType, priceFrom, priceTo);

    }
}
