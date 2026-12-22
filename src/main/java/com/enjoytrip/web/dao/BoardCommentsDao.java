package com.enjoytrip.web.dao;

import java.util.List;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import com.enjoytrip.web.model.BoardComment;

@Mapper
public interface BoardCommentsDao {
    long count(@Param("postId") long postId, @Param("parent") Long parent);

    long countActiveByPostId(@Param("postId") long postId);

    List<BoardComment> list(@Param("postId") long postId, @Param("parent") Long parent,
                            @Param("offset") long offset, @Param("limit") int limit);

    BoardComment find(@Param("postId") long postId, @Param("id") long id, @Param("lock") boolean lock);

    void insert(BoardComment row);

    void update(BoardComment row);

    void softDelete(BoardComment row);
}
