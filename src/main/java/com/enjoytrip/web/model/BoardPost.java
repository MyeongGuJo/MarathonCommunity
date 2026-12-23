package com.enjoytrip.web.model;

import java.sql.Timestamp;

/** 게시판 게시글 도메인 모델. */
public class BoardPost {

    private long postId;
    private Long memberId;
    /** 선택적으로 연결한 마라톤 대회 ID. 선택하지 않으면 null. */
    private Long marathonId;
    /** 연결된 마라톤 대회의 화면 표시용 요약 정보. */
    private MarathonSummary marathonSummary;
    private String authorName;
    private String region;
    private String title;
    private String content;
    private int viewCount;
    private int commentCount;
    private boolean verifiedParticipation;
    private Timestamp createdAt;
    private Timestamp updatedAt;

    public BoardPost() {
    }

    public long getPostId() {
        return postId;
    }

    public void setPostId(long postId) {
        this.postId = postId;
    }

    public Long getMemberId() {
        return memberId;
    }

    public void setMemberId(Long memberId) {
        this.memberId = memberId;
    }

    public Long getMarathonId() {
        return marathonId;
    }

    public void setMarathonId(Long marathonId) {
        this.marathonId = marathonId;
    }

    public MarathonSummary getMarathonSummary() {
        return marathonSummary;
    }

    public void setMarathonSummary(MarathonSummary marathonSummary) {
        this.marathonSummary = marathonSummary;
    }

    public String getAuthorName() {
        return authorName;
    }

    public void setAuthorName(String authorName) {
        this.authorName = authorName;
    }

    public String getRegion() {
        return region;
    }

    public void setRegion(String region) {
        this.region = region;
    }

    public String getTitle() {
        return title;
    }

    public void setTitle(String title) {
        this.title = title;
    }

    public String getContent() {
        return content;
    }

    public void setContent(String content) {
        this.content = content;
    }

    public int getViewCount() {
        return viewCount;
    }

    public void setViewCount(int viewCount) {
        this.viewCount = viewCount;
    }

    public int getCommentCount() {
        return commentCount;
    }

    public void setCommentCount(int commentCount) {
        this.commentCount = commentCount;
    }

    public boolean isVerifiedParticipation() {
        return verifiedParticipation;
    }

    public void setVerifiedParticipation(boolean verifiedParticipation) {
        this.verifiedParticipation = verifiedParticipation;
    }

    public Timestamp getCreatedAt() {
        return createdAt;
    }

    public void setCreatedAt(Timestamp createdAt) {
        this.createdAt = createdAt;
    }

    public Timestamp getUpdatedAt() {
        return updatedAt;
    }

    public void setUpdatedAt(Timestamp updatedAt) {
        this.updatedAt = updatedAt;
    }

    private ReviewRating rating;
    public ReviewRating getRating() { return rating; }
    public void setRating(ReviewRating rating) { this.rating = rating; }
}
