package com.enjoytrip.web.service;

import org.springframework.util.MimeType;

import com.enjoytrip.web.model.CertificateAnalysisResult;
import com.enjoytrip.web.model.MarathonDetail;

/** 마라톤 기록증 이미지를 분석해 구조화된 결과를 반환한다. */
public interface CertificateAnalyzer {

    CertificateAnalysisResult analyze(byte[] imageBytes, MimeType mimeType, MarathonDetail targetMarathon);
}
