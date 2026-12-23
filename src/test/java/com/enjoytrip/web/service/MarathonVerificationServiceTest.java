package com.enjoytrip.web.service;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNotNull;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.time.LocalDate;
import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.model.CertificateAnalysisResult;
import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonVerification;
import com.enjoytrip.web.model.Member;
import com.enjoytrip.web.model.MemberAccount;
import com.enjoytrip.web.model.MemberVerificationProfile;
import com.enjoytrip.web.repository.MarathonVerificationRepository;

class MarathonVerificationServiceTest {

    private static final byte[] VALID_PNG_BYTES = new byte[] {
        (byte) 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D
    };

    private MarathonVerificationRepository repository;
    private MarathonService marathonService;
    private MemberService memberService;
    private CertificateAnalyzer certificateAnalyzer;
    private MarathonVerificationService service;

    @BeforeEach
    void setUp() {
        repository = mock(MarathonVerificationRepository.class);
        marathonService = mock(MarathonService.class);
        memberService = mock(MemberService.class);
        certificateAnalyzer = mock(CertificateAnalyzer.class);
        service = new MarathonVerificationService(repository, marathonService, memberService, certificateAnalyzer);
    }

    private MarathonDetail sampleMarathon() {
        MarathonDetail detail = new MarathonDetail();
        detail.setMarathonId(10L);
        detail.setName("2026 서울마라톤");
        detail.setStartDate(LocalDate.of(2026, 3, 15));
        detail.setEndDate(LocalDate.of(2026, 3, 15));
        detail.setRegion("서울");
        return detail;
    }

    @Test
    void verifyCertificate_succeedsAndSavesNormalizedRecord() {
        Member member = new Member(1L, "runner@example.com", "달림이", "서울");
        MarathonDetail marathon = sampleMarathon();
        MockMultipartFile file = new MockMultipartFile("file", "cert.png", "image/png", VALID_PNG_BYTES);

        when(marathonService.findDetail(10L)).thenReturn(marathon);
        when(repository.findByMemberAndMarathon(1L, 10L))
            .thenReturn(null)
            .thenReturn(savedVerification(1L, 10L, "HALF", "01:52:30"));
        when(repository.existsByImageHash(anyString())).thenReturn(false);
        when(repository.existsByMarathonAndBibHash(eq(10L), anyString())).thenReturn(false);
        when(certificateAnalyzer.analyze(any(), any(), eq(marathon))).thenReturn(
            new CertificateAnalysisResult(
                true,
                true,
                "2026 서울마라톤",
                "2026-03-15",
                "하프",
                "1:52:30",
                "A-12345",
                0.95,
                null
            )
        );

        MarathonVerification result = service.verifyCertificate(member, 10L, file);

        assertNotNull(result);
        assertEquals("HALF", result.getCourseType());
        assertEquals("01:52:30", result.getFinishTime());
        verify(repository).save(eq(1L), eq(10L), eq("HALF"), eq("01:52:30"), anyString(), anyString());
    }

    @Test
    void verifyCertificate_rejectsUnfinishedMarathon() {
        Member member = new Member(1L, "runner@example.com", "달림이", "서울");
        MarathonDetail upcoming = sampleMarathon();
        upcoming.setStartDate(LocalDate.now().plusDays(7));
        upcoming.setEndDate(LocalDate.now().plusDays(7));
        MockMultipartFile file = new MockMultipartFile("file", "cert.png", "image/png", VALID_PNG_BYTES);

        when(marathonService.findDetail(10L)).thenReturn(upcoming);

        IllegalArgumentException error = assertThrows(
            IllegalArgumentException.class,
            () -> service.verifyCertificate(member, 10L, file)
        );
        assertEquals("종료된 대회에만 참여 인증을 등록할 수 있습니다.", error.getMessage());
        verify(certificateAnalyzer, never()).analyze(any(), any(), any());
    }

    @Test
    void verifyCertificate_rejectsNonImageFile() {
        Member member = new Member(1L, "runner@example.com", "달림이", "서울");
        when(marathonService.findDetail(10L)).thenReturn(sampleMarathon());
        MockMultipartFile file = new MockMultipartFile("file", "fake.png", "image/png", "not-an-image".getBytes());

        assertThrows(IllegalArgumentException.class, () -> service.verifyCertificate(member, 10L, file));
    }

    @Test
    void verifyCertificate_rejectsDuplicateImageHash() {
        Member member = new Member(1L, "runner@example.com", "달림이", "서울");
        when(marathonService.findDetail(10L)).thenReturn(sampleMarathon());
        when(repository.existsByImageHash(anyString())).thenReturn(true);
        MockMultipartFile file = new MockMultipartFile("file", "cert.png", "image/png", VALID_PNG_BYTES);

        assertThrows(IllegalStateException.class, () -> service.verifyCertificate(member, 10L, file));
    }

    @Test
    void verifyCertificate_rejectsMismatchedEventDate() {
        Member member = new Member(1L, "runner@example.com", "달림이", "서울");
        MarathonDetail marathon = sampleMarathon();
        MockMultipartFile file = new MockMultipartFile("file", "cert.png", "image/png", VALID_PNG_BYTES);

        when(marathonService.findDetail(10L)).thenReturn(marathon);
        when(certificateAnalyzer.analyze(any(), any(), eq(marathon))).thenReturn(
            new CertificateAnalysisResult(
                true,
                true,
                "2025 서울마라톤",
                "2025-03-16",
                "FULL",
                "03:45:10",
                "9999",
                0.92,
                null
            )
        );

        assertThrows(IllegalArgumentException.class, () -> service.verifyCertificate(member, 10L, file));
    }

    @Test
    void getPublicVerificationProfile_returnsProfileWithoutSensitiveFields() {
        MemberAccount account = new MemberAccount(1L, "runner@example.com", "달림이", "서울", "hash", 0L);
        when(memberService.account(1L)).thenReturn(account);
        when(repository.findByMemberId(1L)).thenReturn(List.of(savedVerification(1L, 10L, "HALF", "01:52:30")));

        MemberVerificationProfile profile = service.getPublicVerificationProfile(1L);

        assertEquals(1L, profile.memberId());
        assertEquals("달림이", profile.memberName());
        assertEquals(1, profile.verifiedCount());
        assertEquals(1, profile.verifications().size());
    }

    @Test
    void getPublicVerificationProfile_throwsNotFoundWhenMemberMissing() {
        when(memberService.account(anyLong())).thenReturn(null);
        assertThrows(ResponseStatusException.class, () -> service.getPublicVerificationProfile(999L));
    }

    private MarathonVerification savedVerification(long memberId, long marathonId, String course, String time) {
        MarathonVerification v = new MarathonVerification();
        v.setId(100L);
        v.setMemberId(memberId);
        v.setMarathonId(marathonId);
        v.setMarathonName("2026 서울마라톤");
        v.setCourseType(course);
        v.setFinishTime(time);
        return v;
    }
}
