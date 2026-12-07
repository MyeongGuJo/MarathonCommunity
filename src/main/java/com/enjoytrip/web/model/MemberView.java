package com.enjoytrip.web.model;

/** JSP에서 로그인 회원의 공개 정보에 접근하기 위한 JavaBean. */
public class MemberView {

    private final long id;
    private final String name;

    public MemberView(long id, String name) {
        this.id = id;
        this.name = name;
    }

    public long getId() {
        return id;
    }

    public String getName() {
        return name;
    }
}
