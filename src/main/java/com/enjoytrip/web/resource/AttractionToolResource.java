package com.enjoytrip.web.resource;

import tools.jackson.databind.JsonNode;

public record AttractionToolResource(JsonNode list, JsonNode detail) {
    public static AttractionToolResource empty() {
        return new AttractionToolResource(null, null);
    }
}
