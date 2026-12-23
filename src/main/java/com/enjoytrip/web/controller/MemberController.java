package com.enjoytrip.web.controller;

import com.enjoytrip.web.model.MemberAccount;
import com.enjoytrip.web.dao.MarathonBookmarkDao;
import com.enjoytrip.web.model.RunningPreferences;
import com.enjoytrip.web.service.MemberService;
import com.enjoytrip.web.service.MemberService.ResetDelivery;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

import java.util.LinkedHashMap;
import java.util.Map;
import java.util.List;
import com.enjoytrip.web.service.ChatHistory;
import java.util.Objects;

@RestController
@RequestMapping("/api/members")
public class MemberController {

    private static final Logger log =
        LoggerFactory.getLogger(MemberController.class);

    private final MemberService members;
    private final ResetDelivery resetDelivery;
    private final ChatHistory history;
    private final MarathonBookmarkDao bookmarks;

    // 생성자 주입
    public MemberController(
        MemberService members,
        ResetDelivery resetDelivery, ChatHistory history, MarathonBookmarkDao bookmarks) {
        this.bookmarks = bookmarks;
        this.history = history;
        this.members = members;
        this.resetDelivery = resetDelivery;
    }

    @GetMapping("/me/bookmarks")
    public ResponseEntity<List<Long>> calendar(HttpServletRequest request) {
        return response(HttpStatus.OK, bookmarks.list(requireMember(request).member().id()));
    }

    @PutMapping("/me/bookmarks/{raceId}")
    public ResponseEntity<List<Long>> saveRace(HttpServletRequest request, @PathVariable("raceId") long raceId) {
        long memberId = requireMember(request).member().id();
        validateCsrf(request);
        bookmarks.save(memberId, raceId);
        var saved = bookmarks.list(memberId);
        if (!saved.contains(raceId)) throw new IllegalArgumentException("대회를 찾을 수 없습니다.");
        return response(HttpStatus.OK, saved);
    }

    @DeleteMapping("/me/bookmarks/{raceId}")
    public ResponseEntity<List<Long>> removeRace(HttpServletRequest request, @PathVariable("raceId") long raceId) {
        long memberId = requireMember(request).member().id();
        validateCsrf(request);
        bookmarks.remove(memberId, raceId);
        return response(HttpStatus.OK, bookmarks.list(memberId));
    }

    // JSON 응답 및 캐시 방지
    private <T> ResponseEntity<T> response(HttpStatus status, T body) {
        return ResponseEntity.status(status)
            .cacheControl(CacheControl.noStore())
            .body(body);
    }

    // CSRF 토큰 생성
    private String csrf(HttpSession session) {
        String token = (String) session.getAttribute("csrf");

        if (token == null) {
            token = com.enjoytrip.web.service.Passwords.token();
            session.setAttribute("csrf", token);
        }

        return token;
    }

    // CSRF 토큰 검증
    void validateCsrf(HttpServletRequest request) {
        HttpSession session = request.getSession(false);

        if (session == null
                || session.getAttribute("csrf") == null
                || !Objects.equals(
                    session.getAttribute("csrf"),
                    request.getHeader("X-CSRF-Token")
                )) {

            throw new CsrfException(
                "화면을 새로고침한 후 다시 시도해 주세요."
            );
        }
    }

    // 로그인 회원 확인
    MemberAccount requireMember(HttpServletRequest request) {
        HttpSession session = request.getSession(false);

        if (session == null
                || !(session.getAttribute("memberId") instanceof Long id)) {

            throw new SecurityException("로그인이 필요합니다.");
        }

        MemberAccount account = members.account(id);

        if (account == null
                || !Objects.equals(
                    session.getAttribute("version"),
                    account.version()
                )) {

            session.invalidate();

            throw new SecurityException("다시 로그인해 주세요.");
        }

        return account;
    }

    // 로그인 세션 생성
    private void establishSession(
        HttpServletRequest request,
        MemberAccount account
    ) {
        List<ChatHistory.Guest> guests = List.of();
        HttpSession oldSession = request.getSession(false);

        if (oldSession != null) {
            if (oldSession.getAttribute("memberId") == null &&
                oldSession.getAttribute(AIController.CONVERSATIONS) instanceof Map<?,?> chats) {
                synchronized (chats) {
                    guests = chats.values().stream().map(ChatHistory.Guest.class::cast).toList();
                }
            }
            oldSession.invalidate();
        }

        HttpSession session = request.getSession(true);
        session.setMaxInactiveInterval(1800);

        session.setAttribute("memberId", account.member().id());
        session.setAttribute("version", account.version());

        csrf(session);
        if (!guests.isEmpty()) {
            session.setAttribute("pendingChats", guests);
            try {
                migrateChats(session, account.member().id());
            } catch (RuntimeException ex) {
                log.warn("책갈피 이전 실패. 목록 조회 시 재시도합니다.", ex);
            }
        }
    }

    private void migrateChats(HttpSession session, long member) {
        synchronized (org.springframework.web.util.WebUtils.getSessionMutex(session)) {
            if (session.getAttribute("pendingChats") instanceof List<?> guests) {
                history.migrate(member, guests.stream().map(ChatHistory.Guest.class::cast).toList());
                session.removeAttribute("pendingChats");
            }
        }
    }

    @GetMapping("/chats")
    public ResponseEntity<?> chats(HttpServletRequest request) {
        long member = requireMember(request).member().id();
        migrateChats(request.getSession(false), member);
        return response(HttpStatus.OK, history.list(member));
    }

    @GetMapping("/chats/{id}")
    public ResponseEntity<?> chat(@PathVariable String id, HttpServletRequest request) {
        return response(HttpStatus.OK, history.detail(requireMember(request).member().id(), id));
    }

    @PostMapping("/chats/{id}")
    public void renameChat(@PathVariable String id, @RequestParam String title, HttpServletRequest request) {
        validateCsrf(request);
        history.rename(requireMember(request).member().id(), id, title);
    }

    @DeleteMapping("/chats/{id}")
    public void deleteChat(@PathVariable String id, HttpServletRequest request) {
        validateCsrf(request);
        history.delete(requireMember(request).member().id(), id);
    }

    // 현재 세션 정보
    @GetMapping("/session")
    public ResponseEntity<?> session(HttpServletRequest request) {
        Object member = null;

        try {
            member = requireMember(request).member();
        } catch (SecurityException ignored) {
            // 비로그인 상태도 정상적으로 응답
        }

        Map<String, Object> data = new LinkedHashMap<>();
        data.put("member", member);
        data.put("csrf", csrf(request.getSession(true)));

        return response(HttpStatus.OK, data);
    }

    // 현재 회원 정보 조회
    @GetMapping("/me")
    public ResponseEntity<?> me(HttpServletRequest request) {
        MemberAccount account = requireMember(request);

        return response(
            HttpStatus.OK,
            account.member()
        );
    }

    // 회원가입
    @PostMapping("/signup")
    public ResponseEntity<?> signup(
        @RequestParam("email") String email,
        @RequestParam("name") String name,
        @RequestParam("password") String password,
        @RequestParam Map<String, String> values,
        HttpServletRequest request
    ) {
        validateCsrf(request);

        MemberAccount account =
            members.register(email, name, password, RunningPreferences.from(values));

        establishSession(request, account);

        return response(
            HttpStatus.OK,
            account.member()
        );
    }

    // 로그인
    @PostMapping("/login")
    public ResponseEntity<?> login(
        @RequestParam("email") String email,
        @RequestParam("password") String password,
        HttpServletRequest request
    ) {
        validateCsrf(request);

        MemberAccount account =
            members.login(email, password);

        establishSession(request, account);

        return response(
            HttpStatus.OK,
            account.member()
        );
    }

    // 로그아웃
    @PostMapping("/logout")
    public ResponseEntity<?> logout(HttpServletRequest request) {
        validateCsrf(request);

        HttpSession session = request.getSession(false);

        if (session != null) {
            session.invalidate();
        }

        return response(
            HttpStatus.OK,
            Map.of("message", "로그아웃되었습니다.")
        );
    }

    @GetMapping("/preferences")
    public ResponseEntity<?> preferences(HttpServletRequest request) {
        long id = requireMember(request).member().id();
        var preferences = members.preferences(id);
        return response(HttpStatus.OK, preferences == null ? Map.of() : preferences);
    }

    @PostMapping("/preferences")
    public ResponseEntity<?> savePreferences(@RequestParam Map<String, String> values, HttpServletRequest request) {
        validateCsrf(request);
        long id = requireMember(request).member().id();
        var preferences = RunningPreferences.from(values);
        members.savePreferences(id, preferences);
        return response(HttpStatus.OK, preferences);
    }

    // 회원 정보 수정
    @PostMapping("/update")
    public ResponseEntity<?> update(
        @RequestParam("name") String name,
        @RequestParam("region") String region,
        HttpServletRequest request
    ) {
        validateCsrf(request);

        long memberId = requireMember(request).member().id();

        MemberAccount account =
            members.update(memberId, name, region);

        return response(
            HttpStatus.OK,
            account.member()
        );
    }

    // 회원 탈퇴
    @PostMapping("/delete")
    public ResponseEntity<?> delete(HttpServletRequest request) {
        validateCsrf(request);

        long memberId = requireMember(request).member().id();

        members.delete(memberId);

        request.getSession(false).invalidate();

        return response(
            HttpStatus.OK,
            Map.of("message", "탈퇴가 완료되었습니다.")
        );
    }

    // 비밀번호 재설정 요청
    @PostMapping("/password-request")
    public ResponseEntity<?> passwordRequest(
        @RequestParam("email") String email,
        HttpServletRequest request
    ) throws Exception {

        validateCsrf(request);

        members.requestReset(email, resetDelivery);

        return response(
            HttpStatus.OK,
            Map.of(
                "message",
                "가입된 이메일이면 비밀번호 재설정 안내를 전달합니다."
            )
        );
    }

    // 비밀번호 재설정
    @PostMapping("/password-reset")
    public ResponseEntity<?> passwordReset(
        @RequestParam("token") String token,
        @RequestParam("password") String password,
        HttpServletRequest request
    ) {
        validateCsrf(request);

        members.reset(token, password);

        HttpSession session = request.getSession(false);

        if (session != null) {
            session.invalidate();
        }

        return response(
            HttpStatus.OK,
            Map.of("message", "비밀번호를 변경했습니다. 다시 로그인해 주세요.")
        );
    }

    // 잘못된 요청
    @ExceptionHandler(IllegalArgumentException.class)
    public ResponseEntity<?> handleBadRequest(
        IllegalArgumentException e
    ) {
        return response(
            HttpStatus.BAD_REQUEST,
            Map.of("message", e.getMessage())
        );
    }

    // 인증 실패
    @ExceptionHandler(SecurityException.class)
    public ResponseEntity<?> handleUnauthorized(
        SecurityException e
    ) {
        return response(
            HttpStatus.UNAUTHORIZED,
            Map.of("message", e.getMessage())
        );
    }

    // CSRF 검증 실패
    @ExceptionHandler(CsrfException.class)
    public ResponseEntity<?> handleForbidden(
        CsrfException e
    ) {
        return response(
            HttpStatus.FORBIDDEN,
            Map.of("message", e.getMessage())
        );
    }

    // 상태 코드가 지정된 예외
    @ExceptionHandler(ResponseStatusException.class)
    public ResponseEntity<?> handleResponseStatus(
        ResponseStatusException e
    ) {
        return ResponseEntity.status(e.getStatusCode())
            .cacheControl(CacheControl.noStore())
            .body(Map.of("message", e.getReason() != null ? e.getReason() : ""));
    }

    // 기타 서버 오류
    @ExceptionHandler(Exception.class)
    public ResponseEntity<?> handleServerError(Exception e) {
        log.error("Member request failed", e);

        return response(
            HttpStatus.SERVICE_UNAVAILABLE,
            Map.of(
                "message",
                "회원 서비스를 사용할 수 없습니다. 서버 설정을 확인해 주세요."
            )
        );
    }

    static class CsrfException extends RuntimeException {

        public CsrfException(String message) {
            super(message);
        }
    }
}
