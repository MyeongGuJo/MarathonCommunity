package com.enjoytrip.web.service;

import java.time.LocalDate;
import java.util.List;
import java.util.Locale;
import java.util.Set;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonRecommendationCandidate;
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

    private static final Set<String> ALLOWED_COURSE_TYPES = Set.of("FULL", "HALF", "10K", "5K", "ETC");

    @Transactional(readOnly = true)
    public List<MarathonRecommendationCandidate> findRecommendationCandidates(
        String region, LocalDate startDateFrom, LocalDate startDateTo,
        String courseType, Integer priceFrom, Integer priceTo){
        String normalizedRegion = (region == null || region.isBlank()) ? null : region.trim();
        String normalizedCourseType = (courseType == null || courseType.isBlank()) ? null : courseType.trim().toUpperCase(Locale.ROOT);

        if (normalizedRegion == null && startDateFrom == null && startDateTo == null
            && normalizedCourseType == null && priceFrom == null && priceTo == null) {
            throw new IllegalArgumentException("1개 이상의 조건을 입력해주세요.");
        }
        if (startDateFrom != null && startDateTo != null && startDateFrom.isAfter(startDateTo)) {
            throw new IllegalArgumentException("마라톤 날짜 조건이 잘못되었습니다.");
        }

        if (priceFrom != null && priceTo != null && priceFrom > priceTo) {
            throw new IllegalArgumentException("마라톤 가격 조건이 잘못되었습니다.");
        }

        if (normalizedCourseType != null
            && !ALLOWED_COURSE_TYPES.contains(normalizedCourseType)) {
            throw new IllegalArgumentException("올바르지 않은 마라톤 종목입니다.");
        }
        return repository.findRecommendationCandidates(
            normalizedRegion, startDateFrom, startDateTo, normalizedCourseType, priceFrom, priceTo);
    }
}
