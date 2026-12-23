package com.enjoytrip.web.dao;

import java.util.List;
import org.apache.ibatis.annotations.*;

public interface MarathonBookmarkDao {
    @Select("SELECT marathon_id FROM marathon_bookmarks WHERE member_id = #{memberId}")
    List<Long> list(long memberId);

    @Insert("""
        INSERT INTO marathon_bookmarks (member_id, marathon_id)
        SELECT #{memberId}, m.id FROM marathons m WHERE m.id = #{raceId}
        ON DUPLICATE KEY UPDATE marathon_id = #{raceId}
        """)
    void save(@Param("memberId") long memberId, @Param("raceId") long raceId);

    @Delete("DELETE FROM marathon_bookmarks WHERE member_id = #{memberId} AND marathon_id = #{raceId}")
    void remove(@Param("memberId") long memberId, @Param("raceId") long raceId);
}
