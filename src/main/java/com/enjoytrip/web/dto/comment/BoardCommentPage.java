package com.enjoytrip.web.dto.comment;

import java.util.List;

public class BoardCommentPage {
    private List<CommentResponse> comments;
    private int page;
    private int size;
    private long totalCount;
    private int totalPages;
    private long commentCount;

    public BoardCommentPage(List<CommentResponse> comments, int page, int size, long totalCount, int totalPages) {
        this(comments, page, size, totalCount, totalPages, totalCount);
    }

    public BoardCommentPage(List<CommentResponse> comments, int page, int size, long totalCount, int totalPages, long commentCount) {
        this.comments = comments;
        this.page = page;
        this.size = size;
        this.totalCount = totalCount;
        this.totalPages = totalPages;
        this.commentCount = commentCount;
    }

    public List<CommentResponse> getComments() {
        return comments;
    }
    public void setComments(List<CommentResponse> comments) {
        this.comments = comments;
    }
    public int getPage() {
        return page;
    }
    public void setPage(int page) {
        this.page = page;
    }
    public int getSize() {
        return size;
    }
    public void setSize(int size) {
        this.size = size;
    }
    public long getTotalCount() {
        return totalCount;
    }
    public void setTotalCount(long totalCount) {
        this.totalCount = totalCount;
    }
    public int getTotalPages() {
        return totalPages;
    }
    public void setTotalPages(int totalPages) {
        this.totalPages = totalPages;
    }
    public long getCommentCount() {
        return commentCount;
    }
    public void setCommentCount(long commentCount) {
        this.commentCount = commentCount;
    }
}
