package com.enjoytrip.web.dao;

import java.time.LocalDateTime;
import java.util.List;

import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;

@Mapper
public interface QnaMapper {
    record PostSummary(long id, String authorName, String title, LocalDateTime createdAt) {}
    record Post(long id, long authorId, String authorName, String title, String content,
                LocalDateTime createdAt) {}
    record Reply(long id, String authorName, String content, LocalDateTime createdAt) {}

    @Select("""
        SELECT r.id, m.name AS authorName, r.content, r.created_at AS createdAt
        FROM qna_replies r JOIN members m ON m.id = r.author_id
        WHERE r.post_id = #{postId}
        ORDER BY r.id
        """)
    List<Reply> findReplies(@Param("postId") long postId);

    @Insert("""
        INSERT INTO qna_replies (post_id, author_id, content)
        SELECT id, #{authorId}, #{content}
        FROM qna_posts WHERE id = #{postId}
        """)
    int insertReply(@Param("postId") long postId, @Param("authorId") long authorId,
                    @Param("content") String content);

    @Select("""
        SELECT q.id, m.name AS authorName, q.title, q.created_at AS createdAt
        FROM qna_posts q JOIN members m ON m.id = q.author_id
        ORDER BY q.id DESC
        """)
    List<PostSummary> findAll();

    @Select("""
        SELECT q.id, q.author_id AS authorId, m.name AS authorName, q.title,
               q.content, q.created_at AS createdAt
        FROM qna_posts q JOIN members m ON m.id = q.author_id
        WHERE q.id = #{id}
        """)
    Post findById(@Param("id") long id);

    @Insert("""
        INSERT INTO qna_posts (author_id, title, content)
        VALUES (#{authorId}, #{title}, #{content})
        """)
    void insert(@Param("authorId") long authorId, @Param("title") String title,
                @Param("content") String content);

    @Update("""
        UPDATE qna_posts SET title = #{title}, content = #{content}
        WHERE id = #{id} AND author_id = #{authorId}
        """)
    int update(@Param("id") long id, @Param("authorId") long authorId,
               @Param("title") String title, @Param("content") String content);

    @Delete("DELETE FROM qna_posts WHERE id = #{id} AND author_id = #{authorId}")
    int delete(@Param("id") long id, @Param("authorId") long authorId);
}
