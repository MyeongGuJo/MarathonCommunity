package com.enjoytrip.web.model;

import static com.enjoytrip.web.model.MarathonStatus.*;

import java.time.LocalDate;

public final class MarathonStatusResolver {
    private MarathonStatusResolver() {}

    public static MarathonStatus resolve(MarathonStatusOverride override, LocalDate start,
            LocalDate end, LocalDate from, LocalDate until, LocalDate today) {
        if (override == MarathonStatusOverride.CANCELLED) return CANCELLED;
        if (override == MarathonStatusOverride.POSTPONED) return POSTPONED;

        LocalDate lastDay = end == null ? start : end;
        if (lastDay != null && today.isAfter(lastDay)) return FINISHED;
        if (start != null && !today.isBefore(start)) {
            return start.equals(lastDay) ? RACE_DAY : IN_PROGRESS;
        }
        if (override == MarathonStatusOverride.SOLD_OUT) return SOLD_OUT;
        if (until != null && today.isAfter(until)) return REGISTRATION_CLOSED;
        if (from == null) return REGISTRATION_UNKNOWN;
        if (today.isBefore(from)) return REGISTRATION_UPCOMING;
        if (today.equals(until)) return REGISTRATION_LAST_DAY;
        if (until != null && !until.isAfter(today.plusDays(3))) return REGISTRATION_CLOSING_SOON;
        return REGISTRATION_OPEN;
    }
}
