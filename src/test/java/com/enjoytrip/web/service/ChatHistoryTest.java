package com.enjoytrip.web.service;

import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import org.junit.jupiter.api.Test;
import org.springframework.jdbc.core.JdbcTemplate;

import tools.jackson.databind.ObjectMapper;

class ChatHistoryTest {

    @Test
    void appendTurnUpdatesVisibleResponseAndContextAndAppendsTurnRow() {
        JdbcTemplate db = org.mockito.Mockito.mock(JdbcTemplate.class);
        ChatHistory history = new ChatHistory(db, new ObjectMapper());
        when(db.update(eq("UPDATE ai_chat_room SET context_json=?,response_json=?,updated_at=CURRENT_TIMESTAMP(6) WHERE member_id=? AND id=?"),
                org.mockito.ArgumentMatchers.anyString(), org.mockito.ArgumentMatchers.anyString(),
                eq(7L), eq("room-7"))).thenReturn(1);

        var previous = new com.enjoytrip.web.model.MarathonChatResponse(
                "런슐랭 서비스 범위 안내", null, java.util.List.of(), java.util.List.of(), null, "room-7");
        var context = com.enjoytrip.web.model.MarathonChatContext.empty()
                .withPendingClarification("어떤 지역의 대회를 찾으시나요?");
        history.appendTurn(7L, "room-7", new ChatHistory.Turn("CPU 스케줄링", "런슐랭 서비스 범위 안내"),
                context, previous);

        verify(db).update(eq("UPDATE ai_chat_room SET context_json=?,response_json=?,updated_at=CURRENT_TIMESTAMP(6) WHERE member_id=? AND id=?"),
                eq(new ObjectMapper().writeValueAsString(context)),
                eq(new ObjectMapper().writeValueAsString(previous)), eq(7L), eq("room-7"));
        verify(db).update(eq("INSERT INTO ai_chat_turn(room_id,question,answer) VALUES(?,?,?)"),
                eq("room-7"), eq("CPU 스케줄링"), eq("런슐랭 서비스 범위 안내"));
    }
}
