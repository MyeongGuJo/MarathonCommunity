package com.enjoytrip.web.service;

import com.enjoytrip.web.dao.BoardCommentsDao;
import com.enjoytrip.web.dto.comment.*;
import com.enjoytrip.web.model.BoardComment;
import com.enjoytrip.web.model.Member;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@Transactional(readOnly = true)
public class CommentService {
    private static final int SIZE = 10;
    private final BoardCommentsDao comments;
    private final BoardService boards;

    public CommentService(BoardCommentsDao comments, BoardService boards) {
        this.comments = comments;
        this.boards = boards;
    }

    public BoardCommentPage page(long postId, Long parent, int requested, Member viewer) {
        requirePost(postId);
        if (parent != null) {
            BoardComment root = find(postId, parent, false);
            if (root.getParentCommentId() != null) throw CommentError.INVALID_COMMENT_PARENT.failure();
        }
        long count = comments.count(postId, parent);
        long commentCount = comments.countActiveByPostId(postId);
        int pages = (int) Math.ceilDiv(count, SIZE);
        int page = Math.max(1, Math.min(requested, pages));
        var rows = comments.list(postId, parent, (page - 1L) * SIZE, SIZE);
        return new BoardCommentPage(rows.stream().map(c -> response(c, viewer)).toList(),
                page, SIZE, count, pages, commentCount);
    }

    private void requirePost(long postId) {
        if (boards.findPostWithoutViewIncrease(postId) == null) throw CommentError.POST_NOT_FOUND.failure();
    }

    private BoardComment find(long postId, long id, boolean lock) {
        BoardComment row = comments.find(postId, id, lock);
        if (row == null) throw CommentError.COMMENT_NOT_FOUND.failure();
        return row;
    }

    private CommentResponse response(BoardComment c, Member viewer) {
        boolean deleted = c.getDeletedAt() != null;
        boolean owner = !deleted && viewer != null && Long.valueOf(viewer.id()).equals(c.getMemberId());
        return new CommentResponse(c.getCommentId(), c.getPostId(), c.getParentCommentId(),
                deleted ? null : c.getAuthorName(), deleted ? null : c.getContent(), deleted,
                c.getReplyCount(), c.getCreatedAt(), c.getUpdatedAt(), owner, owner);
    }

    private String validate(String content) {
        String text = content == null ? "" : content.strip();
        if (text.isEmpty() || text.codePointCount(0, text.length()) > 500) {
            throw CommentError.INVALID_COMMENT_CONTENT.failure();
        }
        return text;
    }

    @Transactional
    public CommentResponse create(long postId, CommentCreateRequest body, Member member) {
        requirePost(postId);
        if (body.parentCommentId() != null) {
            // 부모 삭제와 답글 등록을 같은 행 잠금으로 직렬화한다.
            BoardComment root = find(postId, body.parentCommentId(), true);
            if (root.getDeletedAt() != null || root.getParentCommentId() != null) {
                throw CommentError.INVALID_COMMENT_PARENT.failure();
            }
        }
        BoardComment row = new BoardComment();
        row.setPostId(postId);
        row.setParentCommentId(body.parentCommentId());
        row.setMemberId(member.id());
        row.setAuthorName(member.name());
        row.setContent(validate(body.content()));
        comments.insert(row);
        return response(find(postId, row.getCommentId(), false), member);
    }

    private BoardComment owned(long postId, long id, Member member) {
        BoardComment row = find(postId, id, true);
        if (row.getDeletedAt() != null) throw CommentError.COMMENT_NOT_FOUND.failure();
        if (!Long.valueOf(member.id()).equals(row.getMemberId())) throw CommentError.ACCESS_DENIED.failure();
        return row;
    }

    @Transactional
    public CommentResponse update(long postId, long id, String content, Member member) {
        BoardComment row = owned(postId, id, member);
        row.setContent(validate(content));
        comments.update(row);
        return response(find(postId, id, false), member);
    }

    @Transactional
    public void delete(long postId, long id, Member member) {
        comments.softDelete(owned(postId, id, member));
    }
}
