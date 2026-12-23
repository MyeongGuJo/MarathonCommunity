-- MySQL 8. 기존 2026/2027 개발 데이터 적재 후 실행. 출처는 각 행의 마지막 열.
-- 2026-12-22 조사. 주최사 홈페이지와 연도별 근거 URL을 구분한다.
DROP TEMPORARY TABLE IF EXISTS history_input;
CREATE TEMPORARY TABLE history_input (
    external_id VARCHAR(255) PRIMARY KEY, name VARCHAR(200), race_date DATE,
    region VARCHAR(100), venue VARCHAR(150), official_site VARCHAR(500), source_url VARCHAR(700)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
INSERT INTO history_input VALUES
('2026-jecheon','제18회 제천 의림지 삼한초록길 알몸마라톤대회','2026-01-11','충북','제천 의림지',NULL,'https://www.news21tongsin.co.kr/news/288541'),
('2026-seoul-marathon','2026 서울마라톤','2026-03-15','서울',NULL,'https://seoul-marathon.com/','https://aims-worldrunning.org/races/677.html'),
('2026-daegu','2026 대구마라톤','2026-02-22','대구',NULL,'https://daegu.go.kr/daegumarathon/','https://aims-worldrunning.org/races/698.html'),
('2026-goguryeo','2026 고구려마라톤','2026-02-22','서울','뚝섬 한강 수변무대 광장',NULL,'https://www.photosports.co.kr/Community/View.aspx?idx=2956&type=C'),
('2026-jeju-mbc-peace','2026 제주MBC 국제평화마라톤','2026-02-22','제주','한림종합운동장','https://marathon.jejumbc.com/','https://jejumbc.com/NewsArticle/826046'),
('2026-hapcheon-cherry-blossom','제25회 합천벚꽃마라톤대회','2026-03-29','경남','합천공설운동장',NULL,'https://www.newsprime.co.kr/news/article/?no=728600'),
('2026-goyang-half','2026 고양특례시 하프마라톤','2026-03-08','경기','고양종합운동장',NULL,'https://www.goyang.go.kr/news/user/bbs/BD_selectBbs.do?q_bbsCode=1090&q_bbscttSn=20260309153116016&q_estnColumn1=All'),
('2026-icheon-ceramic','제27회 이천 도자기 마라톤대회','2026-04-05','경기','이천종합운동장',NULL,'https://www.viva100.com/article/20260406501323'),
('2026-yeonggwang','제2회 영광 광풍 마라톤대회','2026-03-22','전남','영광스포티움',NULL,'https://www.joongdo.co.kr/web/view.php?key=20260325010008167');

-- 2027년 신규 발표
INSERT INTO history_input VALUES
('2027-jecheon','제19회 제천 의림지 삼한초록길 알몸마라톤대회','2027-01-10','충북','제천시 의림지역사박물관','http://jcaaf.com','https://marathonplus.co.kr/schedule/view.php?idx=189&month=1&year=2027'),
('2027-gyeongju-cherry','제34회 경주벚꽃마라톤대회','2027-04-03','경북',NULL,'https://www.cherrymarathon.co.kr/','https://www.cherrymarathon.co.kr/');

-- 역대 개최 기록
INSERT INTO history_input VALUES
('2024-seoul-marathon','2024 서울마라톤','2024-03-17','서울',NULL,'https://seoul-marathon.com/','https://aims-worldrunning.org/races/677.html'),
('2025-seoul-marathon','2025 서울마라톤','2025-03-16','서울',NULL,'https://seoul-marathon.com/','https://aims-worldrunning.org/races/677.html'),
('2024-daegu','2024 대구마라톤','2024-04-07','대구',NULL,'https://daegu.go.kr/daegumarathon/','https://aims-worldrunning.org/races/698.html'),
('2025-daegu','2025 대구마라톤','2025-02-23','대구',NULL,'https://daegu.go.kr/daegumarathon/','https://aims-worldrunning.org/races/698.html');

START TRANSACTION;
-- 고정 ID가 있는 기존 개발 데이터보다 먼저 실행하여 키를 선점하지 않도록 한다.
SET @history_ready = EXISTS(SELECT 1 FROM marathons WHERE id=553 AND external_id='2027-incheon-march1');
INSERT INTO marathons (external_id,slug,name,type,start_date,end_date,region,venue,official_site,extra_info)
SELECT h.external_id,h.external_id,h.name,'마라톤',h.race_date,h.race_date,h.region,h.venue,h.official_site,
       JSON_OBJECT('country','KR','sourceUrl',h.source_url,'verifiedAt','2026-12-22')
FROM history_input h
WHERE @history_ready AND NOT EXISTS (
    SELECT 1 FROM marathons m WHERE m.external_id=h.external_id OR m.slug=h.external_id
       OR (m.start_date=h.race_date AND REGEXP_REPLACE(m.name,'[[:space:]]','')=REGEXP_REPLACE(h.name,'[[:space:]]',''))
)
ORDER BY h.race_date,h.external_id;
COMMIT;
SELECT h.external_id, CASE WHEN NOT @history_ready THEN 'LOAD_BASE_FIRST'
    WHEN m.id IS NULL OR NOT (m.start_date <=> h.race_date) OR m.name<>h.name THEN 'CHECK'
    ELSE 'OK' END AS history_status
FROM history_input h LEFT JOIN marathons m ON m.external_id=h.external_id;
DROP TEMPORARY TABLE history_input;
