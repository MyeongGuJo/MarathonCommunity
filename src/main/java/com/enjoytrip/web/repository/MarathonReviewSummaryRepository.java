package com.enjoytrip.web.repository;

import java.util.List;
import com.enjoytrip.web.model.ReviewRecommendation;

public interface MarathonReviewSummaryRepository {
    List<Long> reviewedIds();
    void clearEmpty(long id);

    List<ReviewRecommendation.Cached> findCached(List<Long> ids);

    List<ReviewRecommendation.Content> findReviewTexts(List<Long> ids);

    List<String> findContents(long marathonId);

    String find(long marathonId, String hash);

    void save(long marathonId, String hash, String json);
}
