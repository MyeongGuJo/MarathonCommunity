package com.enjoytrip.web.service;

import com.enjoytrip.web.model.MemberAccount;
import com.enjoytrip.web.model.RunningPreferences;
import com.enjoytrip.web.repository.MemberRepository;
import com.enjoytrip.web.exception.DuplicateEmailException;

import java.time.Instant;
import java.util.Locale;

import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service("Member")
public class MemberService {

    private final MemberRepository repository;
    private final String dummyHash = Passwords.hash("UnusedPassword123");

    public MemberService(MemberRepository repository) {
        this.repository = repository;
    }

    // 입력값 검증
    public static String text(String value, int max, String label) {
        if (value == null || value.isBlank() || value.strip().length() > max) {
            throw new IllegalArgumentException(
                label + " 입력값을 확인해 주세요."
            );
        }

        return value.strip();
    }

    // 이메일 검증 및 정규화
    public static String email(String value) {
        String email = text(value, 254, "이메일")
            .toLowerCase(Locale.ROOT);

        if (!email.matches("[^\\s@]+@[^\\s@]+\\.[^\\s@]+")) {
            throw new IllegalArgumentException(
                "이메일 형식을 확인해 주세요."
            );
        }

        return email;
    }

    // 회원가입
    @Transactional
    public MemberAccount register(String email, String name, String password, RunningPreferences preferences) {
        email = email(email);
        name = text(name, 50, "이름");

        Passwords.validate(password);

        try {
            repository.create(email, name, Passwords.hash(password));
        } catch (DuplicateEmailException e) {
            throw new IllegalArgumentException("이미 가입된 이메일입니다.");
        }

        var account = repository.findByEmail(email);
        if (!preferences.empty()) repository.savePreferences(account.id(), preferences);
        return account;
    }

    // 로그인
    public MemberAccount login(String email, String password) {
        var account = repository.findByEmail(email(email));

        boolean valid = Passwords.matches(
            password,
            account == null ? dummyHash : account.passwordHash()
        );

        if (account == null || !valid) {
            throw new SecurityException(
                "이메일 또는 비밀번호를 확인해 주세요."
            );
        }

        return account;
    }

    // 회원 조회
    public MemberAccount account(long id) {
        return repository.findById(id);
    }

    // 회원 정보 수정
    public MemberAccount update(long id, String name, String region) {
        repository.update(
            id,
            text(name, 50, "이름"),
            text(region, 50, "지역")
        );

        return repository.findById(id);
    }

    // 회원 탈퇴
    public void delete(long id) {
        repository.delete(id);
    }

    // 비밀번호 재설정 요청
    public void requestReset(String email, ResetDelivery delivery) throws Exception {
        var account = repository.findByEmail(email(email));

        if (account != null) {
            String token = Passwords.token();
            Instant now = Instant.now();

            repository.issueReset(
                account.id(),
                Passwords.digest(token),
                now,
                now.plusSeconds(900)
            );

            delivery.deliver(account.email(), token);
        }
    }

    // 비밀번호 재설정
    public void reset(String token, String password) {
        Passwords.validate(password);

        if (token == null || !token.matches("[A-Za-z0-9_-]{43}")) {
            throw new IllegalArgumentException(
                "재설정 코드가 만료되었거나 유효하지 않습니다."
            );
        }

        boolean success = repository.resetPassword(
            Passwords.digest(token),
            Passwords.hash(password),
            Instant.now()
        );

        if (!success) {
            throw new IllegalArgumentException(
                "재설정 코드가 만료되었거나 유효하지 않습니다."
            );
        }
    }

    public interface ResetDelivery {
        void deliver(String email, String token) throws Exception;
    }

    public RunningPreferences preferences(long memberId) {
        return repository.preferences(memberId);
    }

    public void savePreferences(long memberId, RunningPreferences preferences) {
        repository.savePreferences(memberId, preferences);
    }
}
