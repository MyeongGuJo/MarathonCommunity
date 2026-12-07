package com.enjoytrip.web.repository;

import java.util.List;

import com.enjoytrip.web.model.MarathonSummary;

public interface MarathonRepository {

    List<MarathonSummary> findOptions();

    boolean existsById(long marathonId);
}
