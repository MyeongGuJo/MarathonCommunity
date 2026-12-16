package com.enjoytrip.web.service;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.verifyNoInteractions;

import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

import com.enjoytrip.web.repository.MarathonRepository;

class MarathonNameSearchTest {
    private final MarathonRepository repository = mock(MarathonRepository.class);
    private final MarathonService service = new MarathonService(repository);

    @Test
    void preservesKeywordBoundariesAndEmptyResults() {
        assertThat(service.searchMarathonsByName(" 경주　벚꽃\t마라톤 ")).isEmpty();
        verify(repository).searchByName("경주 벚꽃 마라톤");
    }

    @Test
    void rejectsInvalidNamesBeforeQuerying() {
        for (String name : new String[] { null, "   ", "가".repeat(201) }) {
            assertThatThrownBy(() -> service.searchMarathonsByName(name))
                .isInstanceOfSatisfying(ResponseStatusException.class,
                    error -> assertThat(error.getStatusCode()).isEqualTo(HttpStatus.BAD_REQUEST));
        }
        verifyNoInteractions(repository);
    }
}
