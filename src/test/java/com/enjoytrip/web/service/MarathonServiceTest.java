package com.enjoytrip.web.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;
import static org.mockito.Mockito.when;

import java.util.List;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonSummary;
import com.enjoytrip.web.repository.MarathonRepository;

@ExtendWith(MockitoExtension.class)
class MarathonServiceTest {

    @Mock
    private MarathonRepository repository;

    private MarathonService service;

    @BeforeEach
    void setUp() {
        service = new MarathonService(repository);
    }

    @Test
    void findOptionsReturnsRepositoryResults() {
        List<MarathonSummary> options = List.of(new MarathonSummary());
        when(repository.findOptions()).thenReturn(options);

        assertThat(service.findOptions()).isSameAs(options);
        verify(repository).findOptions();
    }

    @Test
    void nullMarathonIdIsAllowed() {
        service.validateOptionalMarathon(null);

        verifyNoInteractions(repository);
    }

    @Test
    void existingMarathonIdIsAllowed() {
        when(repository.existsById(10L)).thenReturn(true);

        service.validateOptionalMarathon(10L);

        verify(repository).existsById(10L);
    }

    @Test
    void unknownMarathonIdIsRejected() {
        when(repository.existsById(999L)).thenReturn(false);

        assertThatThrownBy(() -> service.validateOptionalMarathon(999L))
            .isInstanceOf(IllegalArgumentException.class)
            .hasMessageContaining("마라톤 대회를 찾을 수 없습니다");
    }

    @Test
    void nonPositiveMarathonIdIsRejectedWithoutDatabaseLookup() {
        assertThatThrownBy(() -> service.validateOptionalMarathon(0L))
            .isInstanceOf(IllegalArgumentException.class);

        verifyNoInteractions(repository);
    }

    @Test
    void findDetailReturnsRepositoryResultForPositiveId() {
        MarathonDetail detail = new MarathonDetail();
        detail.setMarathonId(3L);
        detail.setName("2026 화성 효 마라톤 대회");
        when(repository.findDetailById(3L)).thenReturn(detail);

        assertThat(service.findDetail(3L)).isSameAs(detail);
        verify(repository).findDetailById(3L);
    }

    @Test
    void findDetailReturnsNullForNonPositiveIdWithoutDatabaseLookup() {
        assertThat(service.findDetail(0L)).isNull();
        assertThat(service.findDetail(-5L)).isNull();

        verifyNoInteractions(repository);
    }

    @Test
    void findDetailReturnsNullWhenNotFound() {
        when(repository.findDetailById(999L)).thenReturn(null);

        assertThat(service.findDetail(999L)).isNull();
        verify(repository).findDetailById(999L);
    }
}
