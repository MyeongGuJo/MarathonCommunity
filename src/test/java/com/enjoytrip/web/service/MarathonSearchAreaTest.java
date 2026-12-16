package com.enjoytrip.web.service;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

import com.enjoytrip.web.model.MarathonSearchArea;

class MarathonSearchAreaTest {
    @Test
    void distinguishesProvinceAndCity() {
        assertThat(MarathonSearchArea.parse("경상북도")).isEqualTo(MarathonSearchArea.parse("경북"));
        assertThat(MarathonSearchArea.parse("경주시")).isEqualTo(MarathonSearchArea.parse("경주"));
        var area = MarathonSearchArea.parse("경상북도  경주시");
        assertThat(area.regions()).contains("경북");
        assertThat(area.locality()).isEqualTo("경주");
        assertThat(MarathonSearchArea.parse("구미시").locality()).isEqualTo("구미");
        assertThat(MarathonSearchArea.parse("중구").locality()).isEqualTo("중구");
    }

    @Test
    void keepsGwangjuCityWithinRequestedProvince() {
        var city = MarathonSearchArea.parse("경기도 광주시");
        assertThat(city.regions()).contains("경기").doesNotContain("광주");
        assertThat(city.locality()).isEqualTo("광주");
        assertThat(MarathonSearchArea.parse("광주광역시").regions()).contains("광주");
    }

    @Test
    void includesKnownCityValuesAndSupportsNonRegionalSearch() {
        assertThat(MarathonSearchArea.parse("강원특별자치도").regions()).contains("강원", "강릉");
        assertThat(MarathonSearchArea.parse("전라북도").regions()).contains("전북", "무주");
        assertThat(MarathonSearchArea.parse("경기도").regions()).contains("경기", "용인");
        assertThat(MarathonSearchArea.parse(null).regions()).isEmpty();
        assertThat(MarathonSearchArea.parse(null).locality()).isNull();
    }
}
