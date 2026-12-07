package com.enjoytrip.web.service;
import java.nio.file.*;
import java.nio.file.attribute.PosixFilePermissions;

import org.springframework.stereotype.Component;

import java.nio.charset.StandardCharsets;
/** Local development delivery adapter. Never placed beneath the web root. */

@Component
public final class ResetOutbox implements MemberService.ResetDelivery {
    public void deliver(String email,String token) throws Exception {
//        String configured=System.getenv("RESET_OUTBOX_DIR");
    	String configured = "resetbox-dir";

        Path dir = Path.of(configured);
        Files.createDirectories(dir);

        Path file = Files.createTempFile(dir, "reset-", ".txt");

        Files.writeString(
            file,
            "수신자: " + email + "\n재설정 코드: " + token
                + "\n15분 안에 비밀번호 찾기 화면에 입력하세요.\n",
            StandardCharsets.UTF_8
        );

        System.out.println("저장 위치: " + file.toAbsolutePath());
    }
}
