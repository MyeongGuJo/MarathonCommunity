package com.enjoytrip.web.model;

import java.time.LocalDate;

public record MarathonEdition(long marathonId, String name, int year, LocalDate startDate,
        LocalDate endDate, MarathonStatusOverride statusOverride) {
    public boolean finishedOn(LocalDate today) {
        return MarathonStatusResolver.resolve(statusOverride, startDate, endDate, null, null, today)
                == MarathonStatus.FINISHED;
    }
}
