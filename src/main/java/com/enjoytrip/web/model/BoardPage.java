package com.enjoytrip.web.model;

import java.util.List;

/** JSP와 Controller 사이에 게시글 목록 및 페이지네이션 정보를 전달한다. */
public class BoardPage {

    private final List<BoardPost> posts;
    private final int page;
    private final int pageSize;
    private final long totalCount;
    private final int totalPages;
    private final String region;
    private final String keyword;

    public BoardPage(
        List<BoardPost> posts,
        int page,
        int pageSize,
        long totalCount,
        int totalPages,
        String region,
        String keyword
    ) {
        this.posts = posts;
        this.page = page;
        this.pageSize = pageSize;
        this.totalCount = totalCount;
        this.totalPages = totalPages;
        this.region = region;
        this.keyword = keyword;
    }

    public List<BoardPost> getPosts() {
        return posts;
    }

    public int getPage() {
        return page;
    }

    public int getPageSize() {
        return pageSize;
    }

    public long getTotalCount() {
        return totalCount;
    }

    public int getTotalPages() {
        return totalPages;
    }

    public String getRegion() {
        return region;
    }

    public String getKeyword() {
        return keyword;
    }
}
