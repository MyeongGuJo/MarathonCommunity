-- MySQL 8. schema.sql 및 대회 데이터 적재 후 실행. 이름 유사도만으로 연결하지 않는다.
-- 검토 후보: 연도, 회차, 공백, 주최사 접두어를 제거한 이름과 지역, 주최사, 장소를 대조한다.
WITH candidates AS (
    SELECT external_id, name, region, venue, official_site, start_date,
           extra_info->>'$.hosts.organizer' AS organizer,
           REGEXP_REPLACE(name, '20[0-9]{2}|제[0-9]+회|전마협|[[:space:]]|대회', '') AS normalized
    FROM marathons
)
SELECT a.external_id, b.external_id, a.region, b.region, a.venue, b.venue,
       a.organizer, b.organizer, a.official_site, b.official_site
FROM candidates a JOIN candidates b ON a.normalized = b.normalized
WHERE YEAR(a.start_date) < YEAR(b.start_date);

-- 반기문: 제20·21회, bankimoonmarathon.kr 일치. 무안: 지역, 낙지공원, 행사명 일치.
-- 서울마라톤, 금산, 월드런은 주최사 또는 행사명, 지역이 달라 보류.
DROP TEMPORARY TABLE IF EXISTS verified_editions;
CREATE TEMPORARY TABLE verified_editions (
    series_id VARCHAR(100), name VARCHAR(200), edition_year SMALLINT, external_id VARCHAR(255),
    PRIMARY KEY(series_id, edition_year), UNIQUE(external_id)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
INSERT INTO verified_editions VALUES
('ban-ki-moon','반기문 마라톤대회',2026,'ban-ki-moon-marathon-2026'),
('ban-ki-moon','반기문 마라톤대회',2027,'2027-ban-ki-moon'),
('muan-sunset','무안 해안 노을길 전국 걷기 및 마라톤대회',2026,'muan-sunset-coastal-walking-marathon-2026'),
('muan-sunset','무안 해안 노을길 전국 걷기 및 마라톤대회',2027,'2027-muan-sunset');

START TRANSACTION;
INSERT INTO marathon_series (series_id, name)
SELECT DISTINCT v.series_id, v.name FROM verified_editions v
JOIN marathons m ON m.external_id = v.external_id AND YEAR(m.start_date) = v.edition_year
LEFT JOIN marathon_series s ON s.series_id = v.series_id
WHERE s.series_id IS NULL;

INSERT INTO marathon_editions (marathon_id, series_id, edition_year)
SELECT m.id, v.series_id, v.edition_year
FROM verified_editions v
JOIN marathons m ON m.external_id = v.external_id AND YEAR(m.start_date) = v.edition_year
JOIN marathon_series s ON s.series_id = v.series_id AND s.name = v.name
LEFT JOIN marathon_editions e ON e.marathon_id = m.id
LEFT JOIN marathon_editions y ON y.series_id = v.series_id AND y.edition_year = v.edition_year
WHERE e.marathon_id IS NULL AND y.marathon_id IS NULL;
COMMIT;

SELECT v.external_id, CASE WHEN m.id IS NULL THEN 'MISSING'
    WHEN e.marathon_id IS NULL OR NOT (YEAR(m.start_date) <=> v.edition_year) THEN 'CHECK'
    ELSE 'OK' END AS mapping_status
FROM verified_editions v LEFT JOIN marathons m ON m.external_id = v.external_id
LEFT JOIN marathon_editions e ON e.marathon_id = m.id AND e.series_id = v.series_id
    AND e.edition_year = v.edition_year;
DROP TEMPORARY TABLE verified_editions;
