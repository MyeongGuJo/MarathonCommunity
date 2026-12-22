package com.enjoytrip.web.repository;

import java.util.List;

import com.enjoytrip.web.model.MarathonVerification;

public interface MarathonVerificationRepository {

    MarathonVerification findByMemberAndMarathon(long memberId, long marathonId);

    List<MarathonVerification> findByMemberId(long memberId);

    boolean existsByImageHash(String imageHash);

    boolean existsByMarathonAndBibHash(long marathonId, String bibNumberHash);

    void save(
        long memberId,
        long marathonId,
        String courseType,
        String finishTime,
        String bibNumberHash,
        String imageHash
    );

    boolean delete(long memberId, long marathonId);
}
