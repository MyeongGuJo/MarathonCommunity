package com.enjoytrip.web.repository;

import java.util.List;

import org.springframework.stereotype.Repository;

import com.enjoytrip.web.dao.MarathonReviewSummaryDao;

@Repository
public class MarathonReviewSummaryRepositoryImpl implements MarathonReviewSummaryRepository {

    private final MarathonReviewSummaryDao dao;

    public MarathonReviewSummaryRepositoryImpl(MarathonReviewSummaryDao dao) {
        this.dao = dao;
    }

    @Override
    public List<String> findContents(long marathonId) {
        return dao.findContents(marathonId);
    }

    @Override
    public String find(long marathonId, String hash) {
        return dao.find(marathonId, hash);
    }

    @Override
    public void save(long marathonId, String hash, String json) {
        dao.save(marathonId, hash, json);
    }
}
