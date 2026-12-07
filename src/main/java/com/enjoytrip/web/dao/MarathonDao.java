package com.enjoytrip.web.dao;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.enjoytrip.web.model.MarathonSummary;

@Mapper
public interface MarathonDao {

    List<MarathonSummary> findOptions();

    int existsById(@Param("marathonId") long marathonId);
}
