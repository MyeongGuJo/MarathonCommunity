package com.enjoytrip.web.repository;

import java.util.List;

import org.springframework.stereotype.Repository;

import com.enjoytrip.web.dao.MarathonDao;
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
    public boolean existsById(long marathonId) {
        return dao.existsById(marathonId) > 0;
    }
}
