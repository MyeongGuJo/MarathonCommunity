package com.enjoytrip.web.model;

import java.sql.Timestamp;
import java.time.LocalDate;

/** 회원의 마라톤 기록증 참여 인증 정보. */
public class MarathonVerification {

    private long id;
    private long memberId;
    private long marathonId;
    private String marathonName;
    private LocalDate marathonStartDate;
    private String marathonRegion;
    private String courseType;
    private String finishTime;
    private Timestamp verifiedAt;

    public MarathonVerification() {
    }

    public long getId() {
        return id;
    }

    public void setId(long id) {
        this.id = id;
    }

    public long getMemberId() {
        return memberId;
    }

    public void setMemberId(long memberId) {
        this.memberId = memberId;
    }

    public long getMarathonId() {
        return marathonId;
    }

    public void setMarathonId(long marathonId) {
        this.marathonId = marathonId;
    }

    public String getMarathonName() {
        return marathonName;
    }

    public void setMarathonName(String marathonName) {
        this.marathonName = marathonName;
    }

    public LocalDate getMarathonStartDate() {
        return marathonStartDate;
    }

    public void setMarathonStartDate(LocalDate marathonStartDate) {
        this.marathonStartDate = marathonStartDate;
    }

    public String getMarathonRegion() {
        return marathonRegion;
    }

    public void setMarathonRegion(String marathonRegion) {
        this.marathonRegion = marathonRegion;
    }

    public String getCourseType() {
        return courseType;
    }

    public void setCourseType(String courseType) {
        this.courseType = courseType;
    }

    public String getFinishTime() {
        return finishTime;
    }

    public void setFinishTime(String finishTime) {
        this.finishTime = finishTime;
    }

    public Timestamp getVerifiedAt() {
        return verifiedAt;
    }

    public void setVerifiedAt(Timestamp verifiedAt) {
        this.verifiedAt = verifiedAt;
    }
}
