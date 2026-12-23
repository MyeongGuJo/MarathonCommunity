package com.enjoytrip.web.repository;

import java.util.List;
import java.time.LocalDate;
import com.enjoytrip.web.model.EditionRating;

import org.springframework.stereotype.Repository;

import com.enjoytrip.web.dao.MarathonDao;
import com.enjoytrip.web.model.MarathonSchedule;
import com.enjoytrip.web.model.MarathonStatus;
import com.enjoytrip.web.model.MarathonCourse;
import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonEdition;
import com.enjoytrip.web.model.MarathonNeighbors;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.model.MarathonSummary;
import com.enjoytrip.web.model.ReviewEdition;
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
    public List<ReviewEdition> searchReviewEditions(String name) {
        return dao.searchReviewEditions(name.split(" "));
    }

    @Override
    public MarathonDetail findDetailById(long marathonId) {
        MarathonDetail detail = dao.findDetailById(marathonId);
        if (detail == null) {
            return null;
        }
        List<MarathonCourse> courses = dao.findCoursesByMarathonId(marathonId);
        if (detail.getStatus() == MarathonStatus.FINISHED) {
            detail.setReviewStats(dao.findReviewStats(marathonId));
        }
        detail.setCourses(courses == null ? List.of() : courses);
        if (detail.getSeriesId() != null && detail.getEditionYear() != null) {
            var editions = dao.findEditions(detail.getSeriesId());
            detail.setEditions(editions);
            MarathonNeighbors neighbors = MarathonNeighbors.around(editions, detail.getEditionYear());
            detail.setPreviousEdition(neighbors.previous());
            var today = MarathonSchedule.today();
            editions.stream()
                    .filter(e -> e.year() < detail.getEditionYear() && e.finishedOn(today))
                    .max(java.util.Comparator.comparingInt(MarathonEdition::year))
                    .ifPresent(previous -> {
                        detail.setPreviousFinishedEdition(previous);
                        detail.setPreviousReviewStats(dao.findReviewStats(previous.marathonId()));
                    });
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

    @Override
    public MarathonSchedule findScheduleById(long marathonId) {
        return dao.findDetailById(marathonId);
    }

    @Override
    public List<EditionRating> previousRatings(List<Long> ids, LocalDate today) {
        return ids.isEmpty() ? List.of() : dao.previousRatings(ids, today);
    }
}
