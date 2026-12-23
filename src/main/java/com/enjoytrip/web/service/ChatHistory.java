package com.enjoytrip.web.service;

import com.enjoytrip.web.model.MarathonChatContext;
import com.enjoytrip.web.model.MarathonChatResponse;
import java.util.List;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;
import tools.jackson.databind.ObjectMapper;

@Service
public class ChatHistory {
    public record Guest(MarathonChatContext context, MarathonChatResponse response, List<Turn> turns) {}

    @Transactional
    public void migrate(long member, List<Guest> guests) {
        for (Guest guest : guests) save(member, guest.context(), guest.response(), guest.turns(), true);
    }

    public record Turn(String question, String answer) {}
    public record Room(String id, String title, long updatedAt) {}
    public record Detail(List<Turn> turns, MarathonChatResponse response) {}
    private final JdbcTemplate db;
    private final ObjectMapper json;

    public ChatHistory(JdbcTemplate db, ObjectMapper json) {
        this.db = db;
        this.json = json;
    }

    public List<Room> list(long member) {
        return db.query("SELECT id,title,updated_at FROM ai_chat_room WHERE member_id=? ORDER BY updated_at DESC",
            (rs,i) -> new Room(rs.getString(1), rs.getString(2), rs.getTimestamp(3).getTime()), member);
    }

    public MarathonChatContext context(long member, String id) {
        return db.query("SELECT context_json FROM ai_chat_room WHERE member_id=? AND id=?",
            (rs,i) -> json.readValue(rs.getString(1), MarathonChatContext.class), member,id)
            .stream().findFirst().orElseThrow(ChatHistory::missing);
    }

    @Transactional(readOnly=true)
    public Detail detail(long member, String id) {
        var response = db.query("SELECT response_json FROM ai_chat_room WHERE member_id=? AND id=?",
            (rs,i) -> json.readValue(rs.getString(1), MarathonChatResponse.class), member,id)
            .stream().findFirst().orElseThrow(ChatHistory::missing);
        var turns = db.query("SELECT question,answer FROM ai_chat_turn WHERE room_id=? ORDER BY id",
            (rs,i) -> new Turn(rs.getString(1), rs.getString(2)), id);
        return new Detail(turns, response);
    }

    /**
     * Adds a non-LLM turn while preserving the previous recommendation data.
     * A pending clarification may be added to context so a short user reply remains interpretable.
     */
    @Transactional
    public void appendTurn(long member, String id, Turn turn, MarathonChatContext context,
            MarathonChatResponse response) {
        if (db.update("UPDATE ai_chat_room SET context_json=?,response_json=?,updated_at=CURRENT_TIMESTAMP(6) WHERE member_id=? AND id=?",
                json.writeValueAsString(context), json.writeValueAsString(response), member, id) == 0) throw missing();
        db.update("INSERT INTO ai_chat_turn(room_id,question,answer) VALUES(?,?,?)",
                id, turn.question(), turn.answer());
    }

    public MarathonChatResponse response(long member, String id) {
        return db.query("SELECT response_json FROM ai_chat_room WHERE member_id=? AND id=?",
                (rs, i) -> json.readValue(rs.getString(1), MarathonChatResponse.class), member, id)
                .stream().findFirst().orElseThrow(ChatHistory::missing);
    }

    @Transactional
    public void save(long member, MarathonChatContext context, MarathonChatResponse response,
                     List<Turn> turns, boolean create) {
        String id = response.conversationId();
        String state = json.writeValueAsString(context);
        String result = json.writeValueAsString(response);
        if (create) {
            db.update("INSERT INTO ai_chat_room(id,member_id,title,context_json,response_json) VALUES(?,?,LEFT(?,80),?,?)",
                id, member, turns.getFirst().question(), state, result);
        } else if (db.update("UPDATE ai_chat_room SET context_json=?,response_json=?,updated_at=CURRENT_TIMESTAMP(6) WHERE member_id=? AND id=?",
                state,result,member,id) == 0) throw missing();
        for (Turn turn : turns) {
            db.update("INSERT INTO ai_chat_turn(room_id,question,answer) VALUES(?,?,?)",id,turn.question(),turn.answer());
        }
    }

    public void rename(long member, String id, String title) {
        if (title == null || title.isBlank() || title.length() > 80) throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        if (db.update("UPDATE ai_chat_room SET title=? WHERE member_id=? AND id=?",title.strip(),member,id)==0) throw missing();
    }

    public void delete(long member, String id) {
        if (db.update("DELETE FROM ai_chat_room WHERE member_id=? AND id=?",member,id)==0) throw missing();
    }

    private static ResponseStatusException missing() {
        return new ResponseStatusException(HttpStatus.NOT_FOUND);
    }
}

