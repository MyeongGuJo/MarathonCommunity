package com.enjoytrip.web.repository;

import java.util.List;

import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import com.enjoytrip.web.dao.BoardDao;
import com.enjoytrip.web.model.BoardPost;
import com.enjoytrip.web.model.ReviewRating;

@Repository
public class BoardRepositoryImpl implements BoardRepository {

    private final BoardDao dao;

    public BoardRepositoryImpl(BoardDao dao) {
        this.dao = dao;
    }

    @Override
    public long countPosts(String region, String keyword, boolean freeBoard) {
        return dao.countPosts(region, keyword, freeBoard);
    }

    @Override
    public List<BoardPost> findPosts(String region, String keyword, int offset, int pageSize, boolean freeBoard) {
        return dao.findPosts(region, keyword, offset, pageSize, freeBoard);
    }

    @Override
    public long countPostsByMarathonId(long marathonId) {
        return dao.countPostsByMarathonId(marathonId);
    }

    @Override
    public List<BoardPost> findPostsByMarathonId(long marathonId, int offset, int pageSize) {
        return dao.findPostsByMarathonId(marathonId, offset, pageSize);
    }

    @Override
    public BoardPost findById(long postId) {
        return dao.findById(postId);
    }

    @Override
    @Transactional
    public long create(BoardPost post) {
        dao.insert(post);
        return post.getPostId();
    }

    @Override
    public boolean update(
        long postId,
        long memberId,
        Long marathonId,
        String region,
        String title,
        String content
    ) {
        return dao.update(postId, memberId, marathonId, region, title, content) == 1;
    }

    @Override
    public boolean delete(long postId, long memberId) {
        return dao.delete(postId, memberId) == 1;
    }

    @Override
    public void increaseViewCount(long postId) {
        dao.increaseViewCount(postId);
    }

    @Override
    public void replaceRating(long postId, ReviewRating rating) {
        if (rating == null) dao.deleteRating(postId);
        else dao.saveRating(postId, rating);
    }
}
