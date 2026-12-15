package com.enjoytrip.web.service;

import java.util.List;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.model.MarathonSummary;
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
        if (marathonId <= 0 || !repository.existsById(marathonId)) {
            throw new IllegalArgumentException("선택한 마라톤 대회를 찾을 수 없습니다. 목록을 새로고침해 주세요.");
        }
    }

    
    @Transactional(readOnly = true)
    public List<MarathonRecommendationCandidate> findRecommendationCandidates(
        MarathonRecommendationCriteria marathonRecommendationCriteria){
        if(marathonRecommendationCriteria == null) {
            throw new IllegalArgumentException("조회 조건이 없습니다. 반드시 조회 조건을 입력해주세요.");
        }
        return repository.findRecommendationCandidates(marathonRecommendationCriteria);
    }
}
