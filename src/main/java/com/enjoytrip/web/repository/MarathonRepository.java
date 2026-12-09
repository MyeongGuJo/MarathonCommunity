package com.enjoytrip.web.repository;

import java.util.List;

import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonSummary;

public interface MarathonRepository {

    List<MarathonSummary> findOptions();

    MarathonDetail findDetailById(long marathonId);

    boolean existsById(long marathonId);
}
