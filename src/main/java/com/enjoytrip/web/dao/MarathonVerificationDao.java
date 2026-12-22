package com.enjoytrip.web.dao;

import java.util.List;

import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;

import com.enjoytrip.web.model.MarathonVerification;

@Mapper
public interface MarathonVerificationDao {

    MarathonVerification findByMemberAndMarathon(
        @Param("memberId") long memberId,
        @Param("marathonId") long marathonId
    );

    List<MarathonVerification> findByMemberId(@Param("memberId") long memberId);

    boolean existsByImageHash(@Param("imageHash") String imageHash);

    boolean existsByMarathonAndBibHash(
        @Param("marathonId") long marathonId,
        @Param("bibNumberHash") String bibNumberHash
    );

    int insert(
        @Param("memberId") long memberId,
        @Param("marathonId") long marathonId,
        @Param("courseType") String courseType,
        @Param("finishTime") String finishTime,
        @Param("bibNumberHash") String bibNumberHash,
        @Param("imageHash") String imageHash
    );

    int deleteByMemberAndMarathon(
        @Param("memberId") long memberId,
        @Param("marathonId") long marathonId
    );
}
