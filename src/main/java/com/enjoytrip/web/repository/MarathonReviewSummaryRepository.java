package com.enjoytrip.web.repository;

import java.util.List;

public interface MarathonReviewSummaryRepository {

    List<String> findContents(long marathonId);

    String find(long marathonId, String hash);

    void save(long marathonId, String hash, String json);
}
