package com.enjoytrip.web.dao;

import java.sql.Timestamp;

import org.apache.ibatis.annotations.Param;

import com.enjoytrip.web.model.MemberAccount;
import com.enjoytrip.web.model.RunningPreferences;

public interface MemberDao {

    // 회원 조회
    MemberAccount byEmail(@Param("email") String email);

    MemberAccount byId(@Param("id") long id);

    // 회원 CRUD
    int create(
        @Param("email") String email,
        @Param("name") String name,
        @Param("hash") String hash
    );

    int update(
        @Param("id") long id,
        @Param("name") String name,
        @Param("region") String region
    );

    int delete(@Param("id") long id);

    // 비밀번호 재설정
    int deleteResetRows(
        @Param("id") long id,
        @Param("now") Timestamp now
    );

    int insertReset(
        @Param("hash") String hash,
        @Param("id") long id,
        @Param("expiresAt") Timestamp expiresAt
    );

    Long findResetMemberIdForUpdate(
        @Param("tokenHash") String tokenHash,
        @Param("now") Timestamp now
    );

    int updatePassword(
        @Param("id") long id,
        @Param("passwordHash") String passwordHash
    );

    int deleteResetsByMemberId(
        @Param("id") long id
    );

    RunningPreferences preferences(@Param("id") long id);
    void savePreferences(@Param("id") long id, @Param("p") RunningPreferences preferences);
    void clearPreferences(@Param("id") long id);
}
