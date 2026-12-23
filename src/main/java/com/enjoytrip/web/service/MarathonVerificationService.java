package com.enjoytrip.web.service;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.time.temporal.ChronoUnit;
import java.util.HexFormat;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.regex.Pattern;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.util.MimeType;
import org.springframework.util.MimeTypeUtils;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.model.CertificateAnalysisResult;
import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonStatus;
import com.enjoytrip.web.model.MarathonVerification;
import com.enjoytrip.web.model.Member;
import com.enjoytrip.web.model.MemberAccount;
import com.enjoytrip.web.model.MemberVerificationProfile;
import com.enjoytrip.web.repository.MarathonVerificationRepository;

/**
 * 마라톤 기록증 기반 참여 인증 서비스.
 * 개인정보 보호를 위해 업로드된 기록증 이미지는 메모리에서만 검증하고 즉시 파기한다.
 */
@Service
public class MarathonVerificationService {

    private static final long MAX_FILE_SIZE_BYTES = 10L * 1024 * 1024;
    private static final double MIN_CONFIDENCE = 0.6;
    private static final Set<String> VALID_COURSE_TYPES = Set.of("FULL", "HALF", "10K", "5K", "ETC");
    private static final Pattern FINISH_TIME_PATTERN = Pattern.compile("^\\d{1,2}:\\d{2}:\\d{2}$");

    private final MarathonVerificationRepository repository;
    private final MarathonService marathonService;
    private final MemberService memberService;
    private final CertificateAnalyzer certificateAnalyzer;

    public MarathonVerificationService(
        MarathonVerificationRepository repository,
        MarathonService marathonService,
        MemberService memberService,
        CertificateAnalyzer certificateAnalyzer
    ) {
        this.repository = repository;
        this.marathonService = marathonService;
        this.memberService = memberService;
        this.certificateAnalyzer = certificateAnalyzer;
    }

    public MarathonVerification getMyVerification(long memberId, long marathonId) {
        if (marathonId <= 0) {
            throw new IllegalArgumentException("올바르지 않은 대회 ID입니다.");
        }
        return repository.findByMemberAndMarathon(memberId, marathonId);
    }

    public List<MarathonVerification> getMemberVerifications(long memberId) {
        return repository.findByMemberId(memberId);
    }

    public MemberVerificationProfile getPublicVerificationProfile(long memberId) {
        if (memberId <= 0) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "회원을 찾을 수 없습니다.");
        }
        MemberAccount account = memberService.account(memberId);
        if (account == null) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "회원을 찾을 수 없습니다.");
        }
        Member member = account.member();
        List<MarathonVerification> verifications = repository.findByMemberId(memberId);
        return new MemberVerificationProfile(
            member.id(),
            member.name(),
            member.region(),
            verifications.size(),
            verifications
        );
    }

    @Transactional
    public MarathonVerification verifyCertificate(Member member, long marathonId, MultipartFile file) {
        if (marathonId <= 0) {
            throw new IllegalArgumentException("올바르지 않은 대회 ID입니다.");
        }

        MarathonDetail marathon = marathonService.findDetail(marathonId);
        if (marathon == null) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "마라톤 대회를 찾을 수 없습니다.");
        }

        if (marathon.getStatus() != MarathonStatus.FINISHED) {
            throw new IllegalArgumentException("종료된 대회에만 참여 인증을 등록할 수 있습니다.");
        }

        if (repository.findByMemberAndMarathon(member.id(), marathonId) != null) {
            throw new IllegalStateException("이미 참여 인증이 완료된 대회입니다.");
        }

        byte[] imageBytes = readAndValidateImage(file);
        MimeType mimeType = detectImageMimeType(imageBytes);
        String imageHash = sha256Hex(imageBytes);

        if (repository.existsByImageHash(imageHash)) {
            throw new IllegalStateException("이미 다른 인증에 사용된 기록증 이미지입니다.");
        }

        // 원본 이미지는 디스크/DB에 저장하지 않고 AI 분석 후 즉시 메모리에서 해제되도록 지역 변수로만 사용한다.
        CertificateAnalysisResult analysis = certificateAnalyzer.analyze(imageBytes, mimeType, marathon);
        validateAnalysisResult(analysis, marathon);

        String bibHash = hashBibNumber(marathonId, analysis.bibNumber());
        if (bibHash != null && repository.existsByMarathonAndBibHash(marathonId, bibHash)) {
            throw new IllegalStateException("이미 인증에 사용된 배번호입니다.");
        }

        String normalizedCourse = normalizeCourseType(analysis.courseType());
        String normalizedFinishTime = normalizeFinishTime(analysis.finishTime());

        try {
            repository.save(
                member.id(),
                marathonId,
                normalizedCourse,
                normalizedFinishTime,
                bibHash,
                imageHash
            );
        } catch (DataIntegrityViolationException error) {
            throw new IllegalStateException("이미 인증이 등록되었거나 중복된 기록증입니다.");
        }

        return repository.findByMemberAndMarathon(member.id(), marathonId);
    }

    @Transactional
    public void deleteMyVerification(long memberId, long marathonId) {
        if (marathonId <= 0) {
            throw new IllegalArgumentException("올바르지 않은 대회 ID입니다.");
        }
        if (!repository.delete(memberId, marathonId)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "삭제할 참여 인증 내역이 없습니다.");
        }
    }

    private byte[] readAndValidateImage(MultipartFile file) {
        if (file == null || file.isEmpty()) {
            throw new IllegalArgumentException("마라톤 기록증 이미지를 첨부해 주세요.");
        }
        if (file.getSize() > MAX_FILE_SIZE_BYTES) {
            throw new IllegalArgumentException("이미지 파일은 최대 10MB까지 업로드할 수 있습니다.");
        }
        try {
            byte[] bytes = file.getBytes();
            if (bytes.length == 0) {
                throw new IllegalArgumentException("빈 파일은 업로드할 수 없습니다.");
            }
            if (bytes.length > MAX_FILE_SIZE_BYTES) {
                throw new IllegalArgumentException("이미지 파일은 최대 10MB까지 업로드할 수 있습니다.");
            }
            return bytes;
        } catch (IllegalArgumentException error) {
            throw error;
        } catch (Exception error) {
            throw new IllegalArgumentException("업로드된 파일을 읽을 수 없습니다.");
        }
    }

    private MimeType detectImageMimeType(byte[] bytes) {
        if (bytes.length >= 3
            && (bytes[0] & 0xFF) == 0xFF
            && (bytes[1] & 0xFF) == 0xD8
            && (bytes[2] & 0xFF) == 0xFF) {
            return MimeTypeUtils.IMAGE_JPEG;
        }
        if (bytes.length >= 8
            && (bytes[0] & 0xFF) == 0x89
            && bytes[1] == 0x50
            && bytes[2] == 0x4E
            && bytes[3] == 0x47
            && bytes[4] == 0x0D
            && bytes[5] == 0x0A
            && bytes[6] == 0x1A
            && bytes[7] == 0x0A) {
            return MimeTypeUtils.IMAGE_PNG;
        }
        if (bytes.length >= 12
            && bytes[0] == 'R' && bytes[1] == 'I' && bytes[2] == 'F' && bytes[3] == 'F'
            && bytes[8] == 'W' && bytes[9] == 'E' && bytes[10] == 'B' && bytes[11] == 'P') {
            return MimeType.valueOf("image/webp");
        }
        if (bytes.length >= 6
            && bytes[0] == 'G' && bytes[1] == 'I' && bytes[2] == 'F' && bytes[3] == '8') {
            return MimeTypeUtils.IMAGE_GIF;
        }
        throw new IllegalArgumentException("JPG, PNG, WEBP, GIF 형식의 이미지 파일만 업로드할 수 있습니다.");
    }

    private void validateAnalysisResult(CertificateAnalysisResult analysis, MarathonDetail marathon) {
        if (!analysis.isRecordCertificate()) {
            throw new IllegalArgumentException(
                defaultReason(analysis.rejectReason(), "마라톤 기록증으로 확인되지 않는 이미지입니다.")
            );
        }
        if (analysis.confidence() < MIN_CONFIDENCE) {
            throw new IllegalArgumentException(
                defaultReason(analysis.rejectReason(), "기록증 글씨가 흐릿해 판독할 수 없습니다. 선명한 이미지로 다시 시도해 주세요.")
            );
        }
        if (!analysis.matchesTargetMarathon()) {
            throw new IllegalArgumentException(
                defaultReason(analysis.rejectReason(), "기록증의 대회 정보가 선택한 마라톤 대회와 일치하지 않습니다.")
            );
        }
        validateEventDateIfPresent(analysis.eventDate(), marathon);
    }

    private void validateEventDateIfPresent(String extractedDateText, MarathonDetail marathon) {
        if (extractedDateText == null || extractedDateText.isBlank()) {
            return;
        }
        LocalDate targetStart = marathon.getStartDate();
        if (targetStart == null) {
            return;
        }
        try {
            LocalDate extractedDate = LocalDate.parse(extractedDateText.strip());
            LocalDate targetEnd = marathon.getEndDate() != null ? marathon.getEndDate() : targetStart;
            boolean withinRange = !extractedDate.isBefore(targetStart.minusDays(1))
                && !extractedDate.isAfter(targetEnd.plusDays(1));
            if (!withinRange && Math.abs(ChronoUnit.DAYS.between(targetStart, extractedDate)) > 1) {
                throw new IllegalArgumentException("기록증의 대회 날짜가 선택한 대회의 개최일과 일치하지 않습니다.");
            }
        } catch (DateTimeParseException ignored) {
            // AI가 완전한 YYYY-MM-DD가 아닌 문자열을 반환한 경우 matchesTargetMarathon 판정을 따른다.
        }
    }

    private String normalizeCourseType(String rawCourse) {
        if (rawCourse == null || rawCourse.isBlank()) {
            return null;
        }
        String upper = rawCourse.strip().toUpperCase(Locale.ROOT);
        if (VALID_COURSE_TYPES.contains(upper)) {
            return upper;
        }
        if (upper.contains("FULL") || upper.contains("42")) return "FULL";
        if (upper.contains("HALF") || upper.contains("하프") || upper.contains("21")) return "HALF";
        if (upper.contains("10K") || upper.contains("10KM")) return "10K";
        if (upper.contains("5K") || upper.contains("5KM")) return "5K";
        return "ETC";
    }

    private String normalizeFinishTime(String rawTime) {
        if (rawTime == null || rawTime.isBlank()) {
            return null;
        }
        String trimmed = rawTime.strip();
        if (FINISH_TIME_PATTERN.matcher(trimmed).matches()) {
            return trimmed.length() == 7 ? "0" + trimmed : trimmed;
        }
        return trimmed.length() <= 20 ? trimmed : trimmed.substring(0, 20);
    }

    private String hashBibNumber(long marathonId, String rawBib) {
        if (rawBib == null || rawBib.isBlank()) {
            return null;
        }
        String normalized = rawBib.replaceAll("[^A-Za-z0-9]", "").toUpperCase(Locale.ROOT);
        if (normalized.isBlank()) {
            return null;
        }
        return sha256Hex((marathonId + ":" + normalized).getBytes(StandardCharsets.UTF_8));
    }

    private String sha256Hex(byte[] input) {
        try {
            byte[] digest = MessageDigest.getInstance("SHA-256").digest(input);
            return HexFormat.of().formatHex(digest);
        } catch (NoSuchAlgorithmException error) {
            throw new IllegalStateException(error);
        }
    }

    private String defaultReason(String reason, String fallback) {
        return reason != null && !reason.isBlank() ? reason.strip() : fallback;
    }
}
