package com.enjoytrip.web.dao;

import java.sql.CallableStatement;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;

import org.apache.ibatis.type.BaseTypeHandler;
import org.apache.ibatis.type.JdbcType;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import com.enjoytrip.web.model.MarathonExtraInfo;
import com.enjoytrip.web.model.MarathonHostInfo;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

/** marathons.extra_info JSON 컬럼을 MarathonExtraInfo DTO로 변환하는 MyBatis TypeHandler. */
public class MarathonExtraInfoTypeHandler extends BaseTypeHandler<MarathonExtraInfo> {

    private static final Logger log = LoggerFactory.getLogger(MarathonExtraInfoTypeHandler.class);
    private static final ObjectMapper OBJECT_MAPPER = new ObjectMapper();

    @Override
    public void setNonNullParameter(PreparedStatement ps, int i, MarathonExtraInfo parameter, JdbcType jdbcType)
        throws SQLException {
        ps.setString(i, OBJECT_MAPPER.writeValueAsString(parameter));
    }

    @Override
    public MarathonExtraInfo getNullableResult(ResultSet rs, String columnName) throws SQLException {
        return parse(rs.getString(columnName));
    }

    @Override
    public MarathonExtraInfo getNullableResult(ResultSet rs, int columnIndex) throws SQLException {
        return parse(rs.getString(columnIndex));
    }

    @Override
    public MarathonExtraInfo getNullableResult(CallableStatement cs, int columnIndex) throws SQLException {
        return parse(cs.getString(columnIndex));
    }

    static MarathonExtraInfo parse(String rawJson) {
        String json = trimToNull(rawJson);
        if (json == null) {
            return null;
        }
        try {
            JsonNode root = OBJECT_MAPPER.readTree(json);
            if (root == null || !root.isObject()) {
                return null;
            }

            MarathonExtraInfo info = new MarathonExtraInfo();
            info.setPark(readText(root, "park"));
            info.setSouvenir(readText(root, "souvenir"));
            info.setProgram(readText(root, "program"));
            info.setMemo(readText(root, "memo"));
            info.setHosts(parseHosts(root.get("hosts")));

            if (info.getPark() == null
                && info.getSouvenir() == null
                && info.getProgram() == null
                && info.getMemo() == null
                && info.getHosts() == null) {
                return null;
            }
            return info;
        } catch (RuntimeException exception) {
            log.warn("marathons.extra_info JSON 파싱에 실패했습니다: {}", exception.getMessage());
            return null;
        }
    }

    private static MarathonHostInfo parseHosts(JsonNode node) {
        if (node == null || !node.isObject()) {
            return null;
        }

        MarathonHostInfo hosts = new MarathonHostInfo();
        hosts.setOrganizer(readText(node, "organizer"));
        hosts.setManager(readText(node, "manager"));
        hosts.setSponsor(readText(node, "sponsor"));
        hosts.setPhone(readText(node, "phone"));
        hosts.setEmail(readText(node, "email"));
        hosts.setInstagram(readText(node, "instagram"));

        if (hosts.getOrganizer() == null
            && hosts.getManager() == null
            && hosts.getSponsor() == null
            && hosts.getPhone() == null
            && hosts.getEmail() == null
            && hosts.getInstagram() == null) {
            return null;
        }
        return hosts;
    }

    private static String readText(JsonNode node, String fieldName) {
        JsonNode value = node.get(fieldName);
        if (value == null || value.isNull() || value.isMissingNode() || !value.isValueNode()) {
            return null;
        }
        return trimToNull(value.asString());
    }

    private static String trimToNull(String value) {
        if (value == null) {
            return null;
        }
        String trimmed = value.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }
}
