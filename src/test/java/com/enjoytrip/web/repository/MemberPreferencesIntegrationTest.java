package com.enjoytrip.web.repository;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Properties;

import org.apache.ibatis.builder.xml.XMLMapperBuilder;
import org.apache.ibatis.datasource.unpooled.UnpooledDataSource;
import org.apache.ibatis.mapping.Environment;
import org.apache.ibatis.session.Configuration;
import org.apache.ibatis.session.SqlSessionFactoryBuilder;
import org.apache.ibatis.transaction.jdbc.JdbcTransactionFactory;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.condition.EnabledIfEnvironmentVariable;

import com.enjoytrip.web.dao.MemberDao;
import com.enjoytrip.web.model.RunningPreferences;
import com.enjoytrip.web.service.MemberService;

import static org.assertj.core.api.Assertions.assertThat;

// Only run on a disposable, fixture-loaded MySQL instance bound to loopback.
@EnabledIfEnvironmentVariable(named = "MEMBER_TEST_PORT", matches = "[0-9]{4,5}")
class MemberPreferencesIntegrationTest {
    @Test
    void savesAndResetsPreferencesForOneMember() throws Exception {
        Properties props = new Properties();
        props.setProperty("user", "root");
        props.setProperty("password", System.getenv("MYSQL_PWD"));
        var data = new UnpooledDataSource("com.mysql.cj.jdbc.Driver",
                "jdbc:mysql://127.0.0.1:" + System.getenv("MEMBER_TEST_PORT") + "/ssafy_gear", props);
        var config = new Configuration(new Environment("test", new JdbcTransactionFactory(), data));
        config.setMapUnderscoreToCamelCase(true);
        for (String name : new String[]{"UserMapper"}) {
            Path path = Path.of("src/main/resources/mappers/" + name + ".xml");
            try (var input = Files.newInputStream(path)) {
                new XMLMapperBuilder(input, config, name, config.getSqlFragments()).parse();
            }
        }
        try (var session = new SqlSessionFactoryBuilder().build(config).openSession(false)) {
            var repository = new MemberRepositoryImpl(session.getMapper(MemberDao.class));
            var service = new MemberService(repository);
            var prefs = new RunningPreferences("UNDER_YEAR", "HALF", "제주", "TRAVEL", false, true, true);
            var empty = RunningPreferences.from(java.util.Map.of());
            long a = service.register("runner1@example.org", "첫째", "TestOnly123", prefs).id();
            long b = service.register("runner2@example.org", "둘째", "TestOnly123", empty).id();
            assertThat(service.preferences(a)).isEqualTo(prefs);
            assertThat(service.preferences(b)).isNull();
            var updated = new RunningPreferences(null, "10K", null, null, true, false, false);
            service.savePreferences(a, updated);
            assertThat(service.preferences(a)).isEqualTo(updated);
            service.savePreferences(a, empty);
            assertThat(service.preferences(a)).isNull();
            service.savePreferences(b, prefs);
            service.delete(b);
            assertThat(service.preferences(b)).isNull();
            session.rollback();
        }
    }
}
