package com.enjoytrip.web.service;

import java.util.List;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonSchedule;
import com.enjoytrip.web.model.RunningPreferences;
import com.enjoytrip.web.model.MarathonEdition;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.model.MarathonSummary;
import com.enjoytrip.web.model.ReviewEdition;
import com.enjoytrip.web.model.MarathonStatus;
import com.enjoytrip.web.repository.MarathonRepository;

@Service
public class MarathonService {

    private final MarathonRepository repository;

    public MarathonService(MarathonRepository repository) {
        this.repository = repository;
    }

    @Transactional(readOnly = true)
    public List<MarathonSummary> findOptions() {
        return repository.findOptions();
    }

    @Transactional(readOnly = true)
    public List<MarathonSummary> searchMarathonsByName(String name) {
        return repository.searchByName(normalizeName(name));
    }

    @Transactional(readOnly = true)
    public List<ReviewEdition> searchReviewEditions(String name) {
        return repository.searchReviewEditions(normalizeName(name));
    }

    private String normalizeName(String name) {
        String keyword = name == null ? "" : name.replaceAll("(?U)\\s+", " ").trim();
        if (keyword.isEmpty() || keyword.length() > 200) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "대회명을 1~200자로 입력해 주세요.");
        }
        return keyword;
    }

    @Transactional(readOnly = true)
    public MarathonDetail findDetail(long marathonId) {
        if (marathonId <= 0) {
            return null;
        }
        return repository.findDetailById(marathonId);
    }

    @Transactional(readOnly = true)
    public boolean exists(long marathonId) {
        return marathonId > 0 && repository.existsById(marathonId);
    }

    @Transactional(readOnly = true)
    public void validateOptionalMarathon(Long marathonId) {
        if (marathonId == null) {
            return;
        }
        var schedule = marathonId > 0 ? repository.findScheduleById(marathonId) : null;
        if (schedule == null) {
            throw new IllegalArgumentException("선택한 마라톤 대회를 찾을 수 없습니다. 목록을 새로고침해 주세요.");
        }
        if (schedule.getStatus() != MarathonStatus.FINISHED) {
            throw new IllegalArgumentException("종료된 대회에만 리뷰를 작성할 수 있습니다.");
        }
    }

    
    @Transactional(readOnly = true)
    public List<MarathonRecommendationCandidate> findRecommendationCandidates(
        MarathonRecommendationCriteria marathonRecommendationCriteria){
        if(marathonRecommendationCriteria == null) {
            throw new IllegalArgumentException("조회 조건이 없습니다. 반드시 조회 조건을 입력해주세요.");
        }
        return repository.findRecommendationCandidates(marathonRecommendationCriteria).stream()
            .filter(RunnerRecommendations::eligible)
            .sorted(java.util.Comparator.comparingInt((MarathonRecommendationCandidate r) ->
                RunnerRecommendations.registrationRank(r.getStatus())).thenComparing(RunnerRecommendations.BY_DATE))
            .toList();
    }

    @Transactional(readOnly = true)
    public List<MarathonRecommendationCandidate> findRaceRecords(MarathonRecommendationCriteria criteria,
            boolean finished) {
        var seen = new java.util.HashSet<Long>();
        return repository.findRecommendationCandidates(criteria).stream()
            .filter(r -> finished ? r.getStatus() == MarathonStatus.FINISHED
                : r.getStatus() == MarathonStatus.REGISTRATION_CLOSED || r.getStatus() == MarathonStatus.SOLD_OUT)
            .sorted(finished ? RunnerRecommendations.BY_DATE.reversed() : RunnerRecommendations.BY_DATE)
            .filter(r -> seen.add(r.getMarathonId()))
            .limit(10).toList();
    }

    @Transactional(readOnly = true)
    public List<MarathonEdition> findEditions(long marathonId) {
        if (marathonId <= 0 || !repository.existsById(marathonId)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "마라톤 대회를 찾을 수 없습니다.");
        }
        return repository.findEditionsByMarathonId(marathonId);
    }

    @Transactional(readOnly = true)
    public List<MarathonRecommendationCandidate> personalized(MarathonRecommendationCriteria criteria,
            RunningPreferences prefs, java.util.Set<RunnerRecommendations.Priority> priorities, int limit) {
        var candidates = findRecommendationCandidates(criteria);
        var ids = candidates.stream().map(MarathonRecommendationCandidate::getMarathonId).distinct().toList();
        var ratings = repository.previousRatings(ids, MarathonSchedule.today());
        return RunnerRecommendations.rank(candidates, ratings, prefs, criteria, priorities, limit);
    }
}
