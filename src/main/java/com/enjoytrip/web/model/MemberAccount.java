package com.enjoytrip.web.model;

public record MemberAccount(
    long id,
    String email,
    String name,
    String region,
    String passwordHash,
    long version
) {
    public Member member() {
        return new Member(id, email, name, region);
    }
}