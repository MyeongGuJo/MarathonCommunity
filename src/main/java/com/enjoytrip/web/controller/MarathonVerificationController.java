package com.enjoytrip.web.controller;

import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Objects;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MaxUploadSizeExceededException;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.model.MarathonVerification;
import com.enjoytrip.web.model.Member;
import com.enjoytrip.web.model.MemberAccount;
import com.enjoytrip.web.model.MemberVerificationProfile;
import com.enjoytrip.web.service.MarathonVerificationService;
import com.enjoytrip.web.service.MemberService;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;

/**
 * 마라톤 기록증 기반 참여 인증 REST API.
 * 기존 컨트롤러와의 병합 충돌을 최소화하기 위해 독립 컨트롤러로 분리한다.
 */
@RestController
@RequestMapping("/api")
public class MarathonVerificationController {

    private final MarathonVerificationService verificationService;
    private final MemberService memberService;

    public MarathonVerificationController(
        MarathonVerificationService verificationService,
        MemberService memberService
    ) {
        this.verificationService = verificationService;
        this.memberService = memberService;
    }

    /** 현재 로그인 회원의 특정 대회 인증 상태 조회 (비로그인 시 verified=false 반환). */
    @GetMapping("/marathons/{marathonId}/verifications/me")
    public Map<String, Object> myMarathonVerification(
        @PathVariable("marathonId") long marathonId,
        HttpServletRequest request
    ) {
        Member member = optionalMember(request);
        MarathonVerification verification = member == null
            ? null
            : verificationService.getMyVerification(member.id(), marathonId);

        Map<String, Object> response = new LinkedHashMap<>();
        response.put("verified", verification != null);
        response.put("verification", verification);
        return response;
    }

    /** 마라톤 기록증 이미지 업로드 및 참여 인증 등록. */
    @PostMapping(
        value = "/marathons/{marathonId}/verifications",
        consumes = MediaType.MULTIPART_FORM_DATA_VALUE
    )
    public ResponseEntity<Map<String, Object>> verifyMarathon(
        @PathVariable("marathonId") long marathonId,
        @RequestParam("file") MultipartFile file,
        HttpServletRequest request
    ) {
        Member member = requireMember(request);
        validateCsrf(request);

        MarathonVerification verification = verificationService.verifyCertificate(member, marathonId, file);
        Map<String, Object> response = new LinkedHashMap<>();
        response.put("verified", true);
        response.put("verification", verification);
        response.put("message", "마라톤 참여 인증이 완료되었습니다.");
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    /** 현재 로그인 회원의 특정 대회 참여 인증 삭제. */
    @DeleteMapping("/marathons/{marathonId}/verifications/me")
    public ResponseEntity<Void> deleteMyMarathonVerification(
        @PathVariable("marathonId") long marathonId,
        HttpServletRequest request
    ) {
        Member member = requireMember(request);
        validateCsrf(request);
        verificationService.deleteMyVerification(member.id(), marathonId);
        return ResponseEntity.noContent().build();
    }

    /** 현재 로그인 회원의 전체 참여 인증 목록 조회. */
    @GetMapping("/members/me/verifications")
    public List<MarathonVerification> myVerifications(HttpServletRequest request) {
        Member member = requireMember(request);
        return verificationService.getMemberVerifications(member.id());
    }

    /** 특정 회원의 공개 참여 인증 프로필 페이지 조회 (닉네임 클릭 시 이동). */
    @GetMapping("/members/{memberId}/verifications")
    public MemberVerificationProfile memberVerificationProfile(
        @PathVariable("memberId") long memberId
    ) {
        return verificationService.getPublicVerificationProfile(memberId);
    }

    private Member optionalMember(HttpServletRequest request) {
        try {
            return requireMember(request);
        } catch (SecurityException ignored) {
            return null;
        }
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

    @ExceptionHandler(MaxUploadSizeExceededException.class)
    public ResponseEntity<Map<String, String>> contentTooLarge(MaxUploadSizeExceededException exception) {
        return ResponseEntity.status(HttpStatus.CONTENT_TOO_LARGE)
            .body(Map.of("message", "이미지 파일은 최대 10MB까지 업로드할 수 있습니다."));
    }
}
