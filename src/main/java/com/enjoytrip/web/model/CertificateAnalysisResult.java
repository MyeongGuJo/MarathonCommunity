package com.enjoytrip.web.model;

/** AI 기록증 이미지 분석 결과 DTO. */
public record CertificateAnalysisResult(
    boolean isRecordCertificate,
    boolean matchesTargetMarathon,
    String eventName,
    String eventDate,
    String courseType,
    String finishTime,
    String bibNumber,
    double confidence,
    String rejectReason
) {}
