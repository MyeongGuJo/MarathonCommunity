package com.enjoytrip.web.model;

import java.util.List;

/** 특정 회원의 공개 마라톤 참여 인증 프로필 응답 DTO. */
public record MemberVerificationProfile(
    long memberId,
    String memberName,
    String region,
    int verifiedCount,
    List<MarathonVerification> verifications
) {}
