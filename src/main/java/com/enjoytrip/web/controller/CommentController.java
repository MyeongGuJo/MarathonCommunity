package com.enjoytrip.web.controller;

import java.util.Map;
import java.util.Objects;
import jakarta.servlet.http.HttpSession;
import org.springframework.http.*;
import org.springframework.web.bind.annotation.*;
import com.enjoytrip.web.dto.comment.*;
import com.enjoytrip.web.model.Member;
import com.enjoytrip.web.service.*;

@RestController
@RequestMapping("/api/community/posts/{postId}/comments")
public class CommentController {
    private final CommentService comments;
    private final MemberService members;

    public CommentController(CommentService comments, MemberService members) {
        this.comments = comments;
        this.members = members;
    }

    private Member viewer(HttpSession session) {
        if (!(session.getAttribute("memberId") instanceof Long id)) return null;
        var account = members.account(id);
        if (account == null || !Objects.equals(session.getAttribute("version"), account.version())) {
            session.invalidate();
            return null;
        }
        return account.member();
    }

    @GetMapping
    public BoardCommentPage page(@PathVariable("postId") long postId,
            @RequestParam(value = "parentCommentId", required = false) Long parent,
            @RequestParam(value = "page", defaultValue = "1") int page, HttpSession session) {
        return comments.page(postId, parent, page, viewer(session));
    }

    @ExceptionHandler(CommentError.Failure.class)
    public ResponseEntity<Map<String, String>> error(CommentError.Failure ex) {
        return ResponseEntity.status(ex.error.status)
                .body(Map.of("code", ex.error.name(), "message", ex.getMessage()));
    }
}
