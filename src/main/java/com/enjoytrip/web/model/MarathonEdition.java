package com.enjoytrip.web.model;

import java.time.LocalDate;

public record MarathonEdition(long marathonId, String name, int year, LocalDate startDate) {}
