package com.enjoytrip.web.model;

/** 마라톤 대회 부가 안내 정보(extra_info JSON) DTO. */
public class MarathonExtraInfo {

    private String park;
    private String souvenir;
    private String program;
    private String memo;
    private MarathonHostInfo hosts;

    public String getPark() {
        return park;
    }

    public void setPark(String park) {
        this.park = park;
    }

    public String getSouvenir() {
        return souvenir;
    }

    public void setSouvenir(String souvenir) {
        this.souvenir = souvenir;
    }

    public String getProgram() {
        return program;
    }

    public void setProgram(String program) {
        this.program = program;
    }

    public String getMemo() {
        return memo;
    }

    public void setMemo(String memo) {
        this.memo = memo;
    }

    public MarathonHostInfo getHosts() {
        return hosts;
    }

    public void setHosts(MarathonHostInfo hosts) {
        this.hosts = hosts;
    }
}
