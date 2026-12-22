package com.enjoytrip.web.repository;

import java.sql.Timestamp;
import java.time.Instant;

import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Repository;
import org.springframework.transaction.annotation.Transactional;

import com.enjoytrip.web.dao.MemberDao;
import com.enjoytrip.web.exception.DuplicateEmailException;
import com.enjoytrip.web.model.MemberAccount;
import com.enjoytrip.web.model.RunningPreferences;

@Repository
public class MemberRepositoryImpl implements MemberRepository {

    private final MemberDao dao;

    public MemberRepositoryImpl(MemberDao dao) {
        this.dao = dao;
    }

    // 이메일로 회원 조회
    @Override
    public MemberAccount findByEmail(String email) {
        return dao.byEmail(email);
    }

    // ID로 회원 조회
    @Override
    public MemberAccount findById(long id) {
        return dao.byId(id);
    }

    // 회원가입
    @Override
    public void create(String email, String name, String hash) {
        try {
            dao.create(email, name, hash);

        } catch (DuplicateKeyException e) {
            throw new DuplicateEmailException();
        }
    }

    // 회원 정보 수정
    @Override
    public void update(long id, String name, String region) {
        dao.update(id, name, region);
    }

    // 회원 탈퇴
    @Override
    public void delete(long id) {
        dao.delete(id);
    }

    // 비밀번호 재설정 토큰 발급
    @Override
    @Transactional
    public void issueReset(
        long id,
        String tokenHash,
        Instant now,
        Instant expiresAt
    ) {
        dao.deleteResetRows(
            id,
            Timestamp.from(now)
        );

        dao.insertReset(
            tokenHash,
            id,
            Timestamp.from(expiresAt)
        );
    }

    // 비밀번호 재설정
    @Override
    @Transactional
    public boolean resetPassword(
        String tokenHash,
        String passwordHash,
        Instant now
    ) {
        // 유효한 토큰 조회 및 행 잠금
        Long id = dao.findResetMemberIdForUpdate(
            tokenHash,
            Timestamp.from(now)
        );

        if (id == null) {
            return false;
        }

        // 비밀번호 변경 및 인증 버전 증가
        int updated = dao.updatePassword(id, passwordHash);

        if (updated != 1) {
            return false;
        }

        // 사용된 재설정 토큰 삭제
        dao.deleteResetsByMemberId(id);

        return true;
    }

    @Override
    public RunningPreferences preferences(long id) {
        return dao.preferences(id);
    }

    @Override
    public void savePreferences(long id, RunningPreferences preferences) {
        if (preferences.empty()) dao.clearPreferences(id);
        else dao.savePreferences(id, preferences);
    }
}
