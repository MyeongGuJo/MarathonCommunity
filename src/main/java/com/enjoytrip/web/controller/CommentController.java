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

    private Member writer(HttpSession session, String csrf) {
        Member member = viewer(session);
        if (member == null) throw CommentError.AUTH_REQUIRED.failure();
        if (csrf == null || !csrf.equals(session.getAttribute("csrf"))) {
            throw CommentError.CSRF_INVALID.failure();
        }
        return member;
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public CommentResponse create(@PathVariable("postId") long postId,
            @RequestBody CommentCreateRequest body, HttpSession session,
            @RequestHeader(value = "X-CSRF-Token", required = false) String csrf) {
        return comments.create(postId, body, writer(session, csrf));
    }

    @PatchMapping("/{id}")
    public CommentResponse update(@PathVariable("postId") long postId, @PathVariable("id") long id,
            @RequestBody CommentUpdateRequest body, HttpSession session,
            @RequestHeader(value = "X-CSRF-Token", required = false) String csrf) {
        return comments.update(postId, id, body.content(), writer(session, csrf));
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@PathVariable("postId") long postId, @PathVariable("id") long id,
            HttpSession session, @RequestHeader(value = "X-CSRF-Token", required = false) String csrf) {
        comments.delete(postId, id, writer(session, csrf));
    }
}
