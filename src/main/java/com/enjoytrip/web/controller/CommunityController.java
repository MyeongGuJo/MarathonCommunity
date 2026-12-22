package com.enjoytrip.web.controller;

import java.util.LinkedHashMap;
import java.util.Map;
import java.util.Objects;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.model.BoardPage;
import com.enjoytrip.web.model.BoardPost;
import com.enjoytrip.web.model.ReviewRating;
import com.enjoytrip.web.model.Member;
import com.enjoytrip.web.model.MemberAccount;
import com.enjoytrip.web.service.BoardService;
import com.enjoytrip.web.service.MemberService;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;

/**
 * Vue 커뮤니티 화면에서 사용하는 REST API.
 * 회원 인증과 CSRF 정책은 기존 /api/members 세션을 그대로 재사용한다.
 */
@RestController
@RequestMapping("/api/community/posts")
public class CommunityController {

    private final BoardService boardService;
    private final MemberService memberService;

    public CommunityController(BoardService boardService, MemberService memberService) {
        this.boardService = boardService;
        this.memberService = memberService;
    }

    @GetMapping
    public BoardPage list(
        @RequestParam(name = "region", defaultValue = "") String region,
        @RequestParam(name = "keyword", defaultValue = "") String keyword,
        @RequestParam(name = "page", defaultValue = "1") int page,
        @RequestParam(name = "board", defaultValue = "travel") String board
    ) {
        if (!"travel".equals(board) && !"free".equals(board)) {
            throw new IllegalArgumentException("게시판 구분값이 올바르지 않습니다.");
        }
        return boardService.findPage(region, keyword, page, "free".equals(board));
    }

    @GetMapping("/{postId}")
    public BoardPost detail(
        @PathVariable("postId") long postId,
        @RequestParam(name = "increaseView", defaultValue = "true") boolean increaseView
    ) {
        BoardPost post = increaseView
            ? boardService.findPost(postId)
            : boardService.findPostWithoutViewIncrease(postId);
        if (post == null) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "게시글을 찾을 수 없습니다.");
        }
        return post;
    }

    @PostMapping
    public ResponseEntity<Map<String, Object>> create(
        @RequestBody BoardWriteRequest body,
        HttpServletRequest request
    ) {
        Member member = requireMember(request);
        validateCsrf(request);
        long postId = boardService.create(
            member,
            body.region(),
            body.title(),
            body.content(),
            body.marathonId(), body.rating()
        );

        Map<String, Object> response = new LinkedHashMap<>();
        response.put("postId", postId);
        response.put("message", "게시글을 등록했습니다.");
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    @PutMapping("/{postId}")
    public ResponseEntity<Map<String, String>> update(
        @PathVariable("postId") long postId,
        @RequestBody BoardWriteRequest body,
        HttpServletRequest request
    ) {
        Member member = requireMember(request);
        validateCsrf(request);
        boardService.update(
            postId,
            member,
            body.region(),
            body.title(),
            body.content(),
            body.marathonId(), body.rating()
        );
        return ResponseEntity.ok(Map.of("message", "게시글을 수정했습니다."));
    }

    @DeleteMapping("/{postId}")
    public ResponseEntity<Void> delete(
        @PathVariable("postId") long postId,
        HttpServletRequest request
    ) {
        Member member = requireMember(request);
        validateCsrf(request);
        boardService.delete(postId, member);
        return ResponseEntity.noContent().build();
    }

    private Member requireMember(HttpServletRequest request) {
        HttpSession session = request.getSession(false);
        if (session == null || !(session.getAttribute("memberId") instanceof Long memberId)) {
            throw new SecurityException("로그인이 필요합니다.");
        }

        MemberAccount account = memberService.account(memberId);
        if (account == null || !Objects.equals(session.getAttribute("version"), account.version())) {
            session.invalidate();
            throw new SecurityException("세션이 만료되었습니다. 다시 로그인해 주세요.");
        }
        return account.member();
    }

    private void validateCsrf(HttpServletRequest request) {
        HttpSession session = request.getSession(false);
        String sessionToken = session == null ? null : (String) session.getAttribute("csrf");
        String requestToken = request.getHeader("X-CSRF-Token");
        if (sessionToken == null || !Objects.equals(sessionToken, requestToken)) {
            throw new ResponseStatusException(
                HttpStatus.FORBIDDEN,
                "보안 토큰이 만료되었습니다. 화면을 새로고침한 후 다시 시도해 주세요."
            );
        }
    }

    @ExceptionHandler(IllegalArgumentException.class)
    public ResponseEntity<Map<String, String>> badRequest(IllegalArgumentException exception) {
        return ResponseEntity.badRequest().body(Map.of("message", exception.getMessage()));
    }

    @ExceptionHandler(SecurityException.class)
    public ResponseEntity<Map<String, String>> unauthorized(SecurityException exception) {
        return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
            .body(Map.of("message", exception.getMessage()));
    }

    @ExceptionHandler(IllegalStateException.class)
    public ResponseEntity<Map<String, String>> conflict(IllegalStateException exception) {
        return ResponseEntity.status(HttpStatus.CONFLICT)
            .body(Map.of("message", exception.getMessage()));
    }

    public record BoardWriteRequest(String region, String title, String content, Long marathonId, ReviewRating rating) {}
}
