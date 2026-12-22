package com.enjoytrip.web.model;

import java.time.LocalDate;
import java.time.ZoneId;

public interface MarathonSchedule {
    LocalDate raceStart();
    LocalDate getEndDate();
    LocalDate getRegStartDate();
    LocalDate getRegEndDate();
    MarathonStatusOverride getStatusOverride();

    static LocalDate today() { return LocalDate.now(ZoneId.of("Asia/Seoul")); }

    default MarathonStatus getStatus() {
        return MarathonStatusResolver.resolve(getStatusOverride(), raceStart(), getEndDate(),
                getRegStartDate(), getRegEndDate(), today());
    }
}
