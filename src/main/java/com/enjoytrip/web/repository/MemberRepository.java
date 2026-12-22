package com.enjoytrip.web.repository;

import java.time.Instant;

import com.enjoytrip.web.model.MemberAccount;
import com.enjoytrip.web.model.RunningPreferences;

public interface MemberRepository {

    // 회원 조회
    MemberAccount findByEmail(String email);

    MemberAccount findById(long id);

    // 회원 CRUD
    void create(String email, String name, String hash);

    void update(long id, String name, String region);

    void delete(long id);

    // 비밀번호 재설정
    void issueReset(
        long id,
        String tokenHash,
        Instant now,
        Instant expiresAt
    );

    boolean resetPassword(
        String tokenHash,
        String passwordHash,
        Instant now
    );

    RunningPreferences preferences(long id);
    void savePreferences(long id, RunningPreferences preferences);
}
