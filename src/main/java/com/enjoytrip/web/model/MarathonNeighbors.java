package com.enjoytrip.web.model;

import java.util.List;

/** 같은 시리즈에서 실제로 등록된 가장 가까운 두 회차를 선택한다. */
public record MarathonNeighbors(MarathonEdition previous, MarathonEdition next) {
    public static MarathonNeighbors around(List<MarathonEdition> editions, int year) {
        MarathonEdition previous = null;
        MarathonEdition next = null;
        for (MarathonEdition edition : editions) {
            if (edition.year() < year && (previous == null || previous.year() < edition.year())) {
                previous = edition;
            }
            if (edition.year() > year && (next == null || next.year() > edition.year())) {
                next = edition;
            }
        }
        return new MarathonNeighbors(previous, next);
    }
}
