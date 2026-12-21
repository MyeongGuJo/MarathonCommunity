package com.enjoytrip.web.dto.comment;

public record CommentCreateRequest(Long parentCommentId, String content) {
}
