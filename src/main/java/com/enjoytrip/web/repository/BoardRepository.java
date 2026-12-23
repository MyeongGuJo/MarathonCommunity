package com.enjoytrip.web.repository;

import java.util.List;

import com.enjoytrip.web.model.BoardPost;
import com.enjoytrip.web.model.ReviewRating;

public interface BoardRepository {

    long countPosts(String region, String keyword, boolean freeBoard);

    List<BoardPost> findPosts(String region, String keyword, int offset, int pageSize, boolean freeBoard);

    long countPostsByMarathonId(long marathonId);

    List<BoardPost> findPostsByMarathonId(long marathonId, int offset, int pageSize);

    BoardPost findById(long postId);

    long create(BoardPost post);

    boolean update(long postId, long memberId, Long marathonId, String region, String title, String content);

    boolean delete(long postId, long memberId);

    void increaseViewCount(long postId);

    void replaceRating(long postId, ReviewRating rating);
}
