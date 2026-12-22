package com.enjoytrip.web.repository;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.*;

import java.util.List;
import org.junit.jupiter.api.Test;
import com.enjoytrip.web.dao.MarathonDao;
import com.enjoytrip.web.model.MarathonDetail;
import com.enjoytrip.web.model.MarathonEdition;

class MarathonSeriesTest {
    private final MarathonDao dao = mock(MarathonDao.class);
    private final MarathonRepository repository = new MarathonRepositoryImpl(dao);

    @Test
    void nearestEditionsSkipGapsAndExcludeCurrentYear() {
        var detail = new MarathonDetail();
        detail.setSeriesId("race");
        detail.setEditionYear(2026);
        var past = new MarathonEdition(1, "past", 2024, null);
        var future = new MarathonEdition(3, "future", 2027, null);
        when(dao.findDetailById(2)).thenReturn(detail);
        when(dao.findEditions("race")).thenReturn(List.of(future, past,
                new MarathonEdition(2, "current", 2026, null),
                new MarathonEdition(4, "later", 2028, null)));
        var result = repository.findDetailById(2);
        assertThat(result.getPreviousEdition()).isEqualTo(past);
        assertThat(result.getNextEdition()).isEqualTo(future);
    }

    @Test
    void unlinkedRaceDoesNotSearchByName() {
        when(dao.findDetailById(10)).thenReturn(new MarathonDetail());
        var result = repository.findDetailById(10);
        assertThat(result.getPreviousEdition()).isNull();
        assertThat(result.getNextEdition()).isNull();
        verify(dao, never()).findEditions(any());
    }
}
