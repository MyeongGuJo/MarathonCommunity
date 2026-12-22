package com.enjoytrip.web.dao;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.enjoytrip.web.model.BoardPost;
import com.enjoytrip.web.model.ReviewRating;

@Mapper
public interface BoardDao {

    long countPosts(
        @Param("region") String region,
        @Param("keyword") String keyword,
        @Param("freeBoard") boolean freeBoard
    );

    List<BoardPost> findPosts(
        @Param("region") String region,
        @Param("keyword") String keyword,
        @Param("offset") int offset,
        @Param("pageSize") int pageSize,
        @Param("freeBoard") boolean freeBoard
    );

    long countPostsByMarathonId(@Param("marathonId") long marathonId);

    List<BoardPost> findPostsByMarathonId(
        @Param("marathonId") long marathonId,
        @Param("offset") int offset,
        @Param("pageSize") int pageSize
    );

    BoardPost findById(@Param("postId") long postId);

    int insert(BoardPost post);

    int update(
        @Param("postId") long postId,
        @Param("memberId") long memberId,
        @Param("marathonId") Long marathonId,
        @Param("region") String region,
        @Param("title") String title,
        @Param("content") String content
    );

    int delete(
        @Param("postId") long postId,
        @Param("memberId") long memberId
    );

    int increaseViewCount(@Param("postId") long postId);

    void saveRating(@Param("postId") long postId, @Param("rating") ReviewRating rating);
    void deleteRating(@Param("postId") long postId);
}
