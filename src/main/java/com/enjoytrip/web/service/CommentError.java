package com.enjoytrip.web.service;

public enum CommentError {
    POST_NOT_FOUND(404, "게시글을 찾을 수 없습니다."),
    COMMENT_NOT_FOUND(404, "댓글을 찾을 수 없습니다."),
    INVALID_COMMENT_PARENT(400, "답글을 달 수 없는 댓글입니다."),
    INVALID_COMMENT_CONTENT(400, "댓글을 1~2,000자로 입력해 주세요."),
    ACCESS_DENIED(403, "작성자만 변경할 수 있습니다."),
    AUTH_REQUIRED(401, "다시 로그인해 주세요."),
    CSRF_INVALID(403, "화면을 새로고침한 후 다시 시도해 주세요.");

    public final int status;
    private final String message;

    CommentError(int status, String message) {
        this.status = status;
        this.message = message;
    }

    public Failure failure() { return new Failure(this); }

    public static class Failure extends RuntimeException {
        public final CommentError error;
        private Failure(CommentError error) {
            super(error.message);
            this.error = error;
        }
    }
}
