package com.enjoytrip.web.dao;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import com.enjoytrip.web.model.ReviewRecommendation;

@Mapper
public interface MarathonReviewSummaryDao {
    List<ReviewRecommendation.Cached> findCached(@Param("ids") List<Long> ids);

    List<ReviewRecommendation.Content> findReviewTexts(@Param("ids") List<Long> ids);

    List<String> findContents(@Param("id") long id);

    String find(@Param("id") long id, @Param("hash") String hash);

    void save(@Param("id") long id, @Param("hash") String hash, @Param("json") String json);
}
