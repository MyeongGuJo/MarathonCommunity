package com.enjoytrip.web.repository;

import java.util.List;

import org.springframework.stereotype.Repository;

import com.enjoytrip.web.dao.MarathonVerificationDao;
import com.enjoytrip.web.model.MarathonVerification;

@Repository
public class MarathonVerificationRepositoryImpl implements MarathonVerificationRepository {

    private final MarathonVerificationDao dao;

    public MarathonVerificationRepositoryImpl(MarathonVerificationDao dao) {
        this.dao = dao;
    }

    @Override
    public MarathonVerification findByMemberAndMarathon(long memberId, long marathonId) {
        return dao.findByMemberAndMarathon(memberId, marathonId);
    }

    @Override
    public List<MarathonVerification> findByMemberId(long memberId) {
        return dao.findByMemberId(memberId);
    }

    @Override
    public boolean existsByImageHash(String imageHash) {
        return dao.existsByImageHash(imageHash);
    }

    @Override
    public boolean existsByMarathonAndBibHash(long marathonId, String bibNumberHash) {
        return dao.existsByMarathonAndBibHash(marathonId, bibNumberHash);
    }

    @Override
    public void save(
        long memberId,
        long marathonId,
        String courseType,
        String finishTime,
        String bibNumberHash,
        String imageHash
    ) {
        dao.insert(memberId, marathonId, courseType, finishTime, bibNumberHash, imageHash);
    }

    @Override
    public boolean delete(long memberId, long marathonId) {
        return dao.deleteByMemberAndMarathon(memberId, marathonId) > 0;
    }
}
