package com.enjoytrip.web.repository;

import java.util.List;

import org.springframework.stereotype.Repository;

import com.enjoytrip.web.dao.MarathonDao;
import com.enjoytrip.web.model.MarathonCourse;
import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonEdition;
import com.enjoytrip.web.model.MarathonNeighbors;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.model.MarathonSummary;
import com.enjoytrip.web.model.MarathonSearchArea;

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
    public List<MarathonSummary> searchByName(String name) {
        return dao.searchByName(name.replace(" ", ""), name.split(" "));
    }

    @Override
    public MarathonDetail findDetailById(long marathonId) {
        MarathonDetail detail = dao.findDetailById(marathonId);
        if (detail == null) {
            return null;
        }
        List<MarathonCourse> courses = dao.findCoursesByMarathonId(marathonId);
        detail.setReviewStats(dao.findReviewStats(marathonId));
        detail.setCourses(courses == null ? List.of() : courses);
        if (detail.getSeriesId() != null && detail.getEditionYear() != null) {
            MarathonNeighbors neighbors = MarathonNeighbors.around(
                    dao.findEditions(detail.getSeriesId()), detail.getEditionYear());
            detail.setPreviousEdition(neighbors.previous());
            if (neighbors.previous() != null) {
                detail.setPreviousReviewStats(dao.findReviewStats(neighbors.previous().marathonId()));
            }
            detail.setNextEdition(neighbors.next());
        }
        return detail;
    }

    @Override
    public boolean existsById(long marathonId) {
        return dao.existsById(marathonId) > 0;
    }

    @Override
    public List<MarathonRecommendationCandidate> findRecommendationCandidates (
        MarathonRecommendationCriteria marathonRecommendationCriteria) {

        return dao.findRecommendationCandidates(marathonRecommendationCriteria,
            MarathonSearchArea.parse(marathonRecommendationCriteria.region()));

    }

    @Override
    public List<MarathonEdition> findEditionsByMarathonId(long marathonId) {
        return dao.findEditionsByMarathonId(marathonId);
    }
}
