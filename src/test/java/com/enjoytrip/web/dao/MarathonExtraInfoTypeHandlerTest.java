package com.enjoytrip.web.dao;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;

import com.enjoytrip.web.model.MarathonExtraInfo;

class MarathonExtraInfoTypeHandlerTest {

    @Test
    void parsesValidExtraInfoJsonAndNormalizesBlankFieldsToNull() {
        String json = """
            {
              "park": null,
              "souvenir": "완주 기념 메달, 기능성 상하의 세트",
              "program": "   ",
              "memo": "",
              "hosts": {
                "organizer": "경인일보",
                "manager": "화성시체육회",
                "sponsor": null,
                "phone": "1600-3962",
                "email": "road42195@naver.com",
                "instagram": ""
              }
            }
            """;

        MarathonExtraInfo info = MarathonExtraInfoTypeHandler.parse(json);

        assertThat(info).isNotNull();
        assertThat(info.getPark()).isNull();
        assertThat(info.getSouvenir()).isEqualTo("완주 기념 메달, 기능성 상하의 세트");
        assertThat(info.getProgram()).isNull();
        assertThat(info.getMemo()).isNull();
        assertThat(info.getHosts()).isNotNull();
        assertThat(info.getHosts().getOrganizer()).isEqualTo("경인일보");
        assertThat(info.getHosts().getManager()).isEqualTo("화성시체육회");
        assertThat(info.getHosts().getPhone()).isEqualTo("1600-3962");
        assertThat(info.getHosts().getEmail()).isEqualTo("road42195@naver.com");
        assertThat(info.getHosts().getInstagram()).isNull();
    }

    @Test
    void returnsNullWhenAllFieldsAreEmptyOrNull() {
        String json = """
            {
              "park": null,
              "souvenir": "",
              "hosts": {
                "organizer": "  ",
                "phone": null
              }
            }
            """;

        assertThat(MarathonExtraInfoTypeHandler.parse(json)).isNull();
        assertThat(MarathonExtraInfoTypeHandler.parse(null)).isNull();
        assertThat(MarathonExtraInfoTypeHandler.parse("   ")).isNull();
    }

    @Test
    void returnsNullSafelyWhenJsonIsMalformed() {
        assertThat(MarathonExtraInfoTypeHandler.parse("{invalid-json")).isNull();
    }
}
