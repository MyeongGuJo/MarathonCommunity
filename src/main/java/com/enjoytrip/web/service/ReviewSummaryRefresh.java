package com.enjoytrip.web.service;

import com.enjoytrip.web.model.MarathonRecommendationCandidate;
import com.enjoytrip.web.model.MarathonRecommendationCriteria;
import com.enjoytrip.web.model.MarathonSchedule;
import com.enjoytrip.web.repository.MarathonReviewSummaryRepository;
import java.util.List;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.context.event.ApplicationReadyEvent;
import org.springframework.context.event.EventListener;
import org.springframework.core.task.TaskExecutor;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionalEventListener;

@Component
public class ReviewSummaryRefresh {
    private final MarathonReviewSummaryService summaries;
    private final MarathonReviewSummaryRepository repository;
    private final MarathonService races;
    private final TaskExecutor executor;
    private final String backfill;

    public ReviewSummaryRefresh(MarathonReviewSummaryService summaries, MarathonReviewSummaryRepository repository,
            MarathonService races, @Qualifier("applicationTaskExecutor") TaskExecutor executor,
            @Value("${reviews.backfill:off}") String backfill) {
        this.summaries = summaries;
        this.repository = repository;
        this.races = races;
        this.executor = executor;
        this.backfill = backfill;
    }

    @TransactionalEventListener
    public void afterCommit(BoardService.ReviewChanged event) {
        executor.execute(() -> summaries.tryRefresh(event.marathonId()));
    }

    @EventListener(ApplicationReadyEvent.class)
    public void onReady() {
        if ("all".equals(backfill) || "upcoming".equals(backfill)) {
            executor.execute(() -> backfill("all".equals(backfill)));
        }
    }

    int backfill(boolean all) {
        List<Long> ids;
        if (all) {
            ids = repository.reviewedIds();
        } else {
            var criteria = new MarathonRecommendationCriteria(null, MarathonSchedule.today(), null, null, null, null);
            var targets = races.findRecommendationCandidates(criteria).stream()
                .map(MarathonRecommendationCandidate::getMarathonId).distinct().toList();
            if (targets.isEmpty()) return 0;
            var latest = new java.util.LinkedHashMap<Long, Long>();
            repository.findCached(targets).forEach(row -> latest.putIfAbsent(row.marathonId(), row.sourceId()));
            ids = latest.values().stream().distinct().toList();
        }
        int ready = 0;
        for (long id : ids) {
            var result = summaries.tryRefresh(id);
            if (result != null && result.reviewCount() > 0) ready++;
        }
        return ready;
    }
}
