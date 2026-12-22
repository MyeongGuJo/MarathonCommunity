package com.enjoytrip.web.model;

import static org.assertj.core.api.Assertions.assertThat;

import java.time.LocalDate;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;

class MarathonStatusResolverTest {
    @ParameterizedTest
    @CsvSource({
        "2026-12-31,REGISTRATION_UPCOMING",
        "2027-01-01,REGISTRATION_OPEN",
        "2027-01-11,REGISTRATION_OPEN",
        "2027-01-12,REGISTRATION_CLOSING_SOON",
        "2027-01-15,REGISTRATION_LAST_DAY",
        "2027-01-16,REGISTRATION_CLOSED",
        "2027-04-03,RACE_DAY",
        "2027-04-04,FINISHED"
    })
    void resolvesBoundaries(LocalDate today, MarathonStatus expected) {
        assertThat(MarathonStatusResolver.resolve(MarathonStatusOverride.NORMAL,
                LocalDate.of(2027, 4, 3), null, LocalDate.of(2027, 1, 1),
                LocalDate.of(2027, 1, 15), today)).isEqualTo(expected);
    }

    @ParameterizedTest
    @CsvSource({
        "NORMAL,-1,REGISTRATION_UNKNOWN",
        "CANCELLED,3,CANCELLED",
        "POSTPONED,3,POSTPONED",
        "SOLD_OUT,-1,SOLD_OUT",
        "SOLD_OUT,1,IN_PROGRESS",
        "SOLD_OUT,2,FINISHED"
    })
    void honorsOverrides(MarathonStatusOverride override, int offset, MarathonStatus expected) {
        LocalDate start = LocalDate.of(2027, 4, 3);
        assertThat(MarathonStatusResolver.resolve(override, start, start.plusDays(1),
                null, null, start.plusDays(offset))).isEqualTo(expected);
    }
}
