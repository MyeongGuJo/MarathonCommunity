-- ============================================================================
-- 프로젝트 시연용 통합 테스트 데이터 적재 스크립트 (MySQL 8.0+)
-- ============================================================================
-- [전제 조건]
--   - src/main/resources/schema.sql 이 먼저 적용되어 있어야 합니다.
--     (Spring Boot 기동 시 spring.sql.init.mode=always 로 자동 적용됨)
--
-- [통합 포함 항목]
--   1. src/main/resources/calendar.sql       : marathon_bookmarks 테이블 생성
--   2. docs/free-board-migration.sql         : 자유게시판 region NULL 허용 및 기존 행 보정
--   3. docs/marathon-data-test.sql           : 기본 대회 280개, 종목 718개
--      (src/main/resources/marathonSampleData.sql 의 3개 대회/11개 종목 완전 포함)
--   4. docs/marathon-date-fix.sql            : 제33회 경주벚꽃마라톤 일시 교정
--   5. docs/marathon-data-2027.sql           : 2027년 대회 26개, 종목 66개
--   6. docs/marathon-history.sql             : 역대/누락 연도 대회 15개 (총 321개 대회)
--   7. docs/marathon-series.sql              : 12개 시리즈, 28개 연도별 에디션 매핑
--   8. docs/marathon-review-test.sql         : 지역/대회별 가상 후기 500건
--   9. docs/marathon-review-ratings-test.sql : 런슐랭 평점 가상 후기 72건
--  10. docs/marathon-history-check.sql       : 최종 정합성 검증
--
-- [제외 항목]
--   - src/main/resources/schema.sql             : 애플리케이션 기본 스키마
--   - docs/marathon-community-ddl.sql           : 구버전 설계 초안 DDL (현행 스키마와 불일치)
--   - src/main/resources/marathonSampleData.sql : marathon-data-test.sql (ID 1~3)과 중복
--
-- [멱등성 및 기존 DB 보호]
--   - DROP TABLE / TRUNCATE / 실테이블 DELETE 를 사용하지 않습니다.
--   - 이미 셋팅된 DB(기존 회원, 게시글, 댓글, 북마크, 인증, 일부 적재된 대회/후기)에서도
--     기존 데이터를 보존하면서 누락된 테스트 데이터만 중복 없이 안전하게 추가합니다.
--   - 여러 번 반복 실행해도 데이터가 중복 생성되지 않습니다.
-- ============================================================================

USE ssafy_gear;
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
SET @demo_old_sql_mode = @@SESSION.sql_mode;
SET @demo_old_safe_updates = @@SESSION.sql_safe_updates;
SET SESSION sql_mode = 'STRICT_TRANS_TABLES,NO_AUTO_VALUE_ON_ZERO';
SET SESSION sql_safe_updates = 0;

-- ============================================================================
-- STEP 1. 누락 테이블 보완 (calendar.sql)
-- ============================================================================
CREATE TABLE IF NOT EXISTS marathon_bookmarks (
    member_id BIGINT NOT NULL,
    marathon_id BIGINT NOT NULL,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (member_id, marathon_id),
    FOREIGN KEY (member_id) REFERENCES members(id) ON DELETE CASCADE,
    FOREIGN KEY (marathon_id) REFERENCES marathons(id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ============================================================================
-- STEP 2. 자유게시판 컬럼/데이터 보정 (free-board-migration.sql)
-- ============================================================================
ALTER TABLE board_posts
    MODIFY COLUMN region VARCHAR(20) NULL;

UPDATE board_posts
SET region = NULL
WHERE marathon_id IS NULL
  AND region IS NOT NULL;

-- ============================================================================
-- STEP 3. 기본 대회 280개 및 종목 718개 적재 (marathon-data-test.sql)
-- ============================================================================
DROP TEMPORARY TABLE IF EXISTS fixture_courses_718, fixture_races_280;
CREATE TEMPORARY TABLE fixture_races_280 LIKE marathons;
CREATE TEMPORARY TABLE fixture_courses_718 LIKE marathon_courses;

INSERT INTO fixture_races_280 (`id`, `external_id`, `slug`, `name`, `description`, `type`, `scale`, `official_site`, `start_date`, `end_date`, `start_time`, `end_time`, `reg_start_date`, `reg_end_date`, `region`, `venue`, `address`, `latitude`, `longitude`, `extra_info`) VALUES
(1,'seoul-life-marathon-2026','seoul-life-marathon-2026','2026 서울 라이프 마라톤','하남 미사경정공원에서 열리는 러닝 이벤트로, 10K와 5K 코스로 구성되어 다양한 참가자가 함께 즐길 수 있는 마라톤입니다. 그룹별 출발 방식으로 운영되며 기록 측정이 제공됩니다.','마라톤',NULL,'https://lifemarathon.co.kr/','2026-05-02','2026-05-02',NULL,NULL,NULL,NULL,'경기','하남 미사경정공원',NULL,37.5615480,127.2060260,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"1986@1986.co.kr\", \"phone\": null, \"manager\": \"1986프로덕션, 푸욱\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"1986프로덕션\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념티셔츠, 배번호표(기록칩 포함), 음료 및 간식\", \"registrationSite\": \"https://lifemarathon.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(2,'just-run10-namyangju-2026','just-run10-namyangju-2026','2026 JUST RUN10 남양주','남양주에서 펼쳐지는 JUST RUN10 시리즈 러닝 대회로, 10km 중심의 기록형 레이스를 즐길 수 있는 이벤트입니다. 도심과 자연이 어우러진 코스를 따라 빠르고 쾌적하게 달릴 수 있으며, 기록 도전과 러닝의 재미를 동시에 느낄 수 있는 스피드형 마라톤입니다.','마라톤',NULL,'https://runten.co.kr/competitions/d452648b-848e-4198-83b4-464b9dce838f','2026-05-02','2026-05-02',NULL,NULL,NULL,NULL,'경기','도농체육공원',NULL,37.6096200,127.1485880,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"runningbreaker@naver.com\", \"phone\": \"042-710-2058\", \"manager\": \"러닝브레이커\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"러닝브레이커\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 티셔츠, 배번호, 기록칩, 간식\", \"registrationSite\": \"https://runten.co.kr/competitions/d452648b-848e-4198-83b4-464b9dce838f\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(3,'2026-hwaseong-hyo-marathon','2026-hwaseong-hyo-marathon','2026 화성 효 마라톤 대회','가정의 달을 맞아 효(孝)의 의미를 되새기며 함께 달리는 화성 대표 마라톤 대회로, 화성종합경기타운 일원에서 펼쳐집니다. 가족·연인·친구와 함께 참여할 수 있는 다양한 코스가 마련되어 있으며, 따뜻한 분위기 속에서 건강과 나눔의 가치를 동시에 느낄 수 있는 지역 대표 러닝 이벤트입니다.','마라톤',10000,'https://hscity-marathon.com','2026-05-05','2026-05-05',NULL,NULL,NULL,NULL,'경기','화성종합경기타운',NULL,37.1375280,126.9247270,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"road42195@naver.com\", \"phone\": \"1600-3962\", \"manager\": \"화성시체육회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"경인일보\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주 기념 메달, 기능성 상하의 세트, 배번호, 온라인 기록증, 완주 간식\", \"registrationSite\": \"https://hscity-marathon.com\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(248,'gyeongju-cherry-marathon-2026','gyeongju-cherry-marathon-2026','제33회 경주 벚꽃 마라톤대회','경주시가 주최하는 국내 대표 벚꽃 마라톤으로, 보문관광단지 일대를 달리며 봄 벚꽃 풍경을 즐길 수 있는 대회입니다.','마라톤',15000,'https://www.cherrymarathon.co.kr/','2026-04-04','2026-04-04','08:00:00',NULL,NULL,NULL,'경북','보덕동 행정복지센터',NULL,35.8415220,129.2878570,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"admin@cherrymarathon.co.kr\", \"phone\": \"070-7725-6258\", \"manager\": null, \"sponsor\": null, \"instagram\": \"gj_cherry_marathon\", \"organizer\": \"경주시\"}, \"country\": \"KR\", \"program\": null, \"schedule\": {\"06:30\": \"참가자 집결 시작 및 안내 방송\", \"07:20\": \"참가자 스트레칭\", \"07:30\": \"참가자 출발지 이동\", \"07:45\": \"출발 세레모니\", \"08:00\": \"레이스 출발 (하프코스-10K-5K)\", \"09:20\": \"10K 시상식\", \"10:00\": \"하프코스 시상식\", \"11:00\": \"대회 종료\"}, \"souvenir\": null, \"registrationSite\": \"https://www.cherrymarathon.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(249,'d-news-run-2026','d-news-run-2026','제17회 대한경제 마라톤대회','대한경제신문사가 주최하는 시민 참여형 마라톤 대회로, 서울 상암 월드컵공원 일원에서 열리는 도심 러닝 이벤트입니다.','마라톤',7000,'https://dnewsrun.co.kr/ko/','2026-04-04','2026-04-04',NULL,NULL,NULL,NULL,'서울','평화의공원 평화광장',NULL,37.5652640,126.8961830,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"dnewsrun@dnews.co.kr\", \"phone\": \"02-3485-8434\", \"manager\": \"대한경제신문사\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"대한경제신문사\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"티셔츠, 번호표, 기록칩, 완주메달\", \"registrationSite\": \"https://dnewsrun.co.kr/ko/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(250,'mokpo-yudalsan-marathon-2025','mokpo-yudalsan-marathon-2025','2026 목포 유달산 마라톤','유달산과 해안길을 따라 달리며 목포의 자연과 도심 풍경을 함께 경험할 수 있는 마라톤으로, 항구도시 목포의 역사와 경관을 느낄 수 있는 코스로 구성된 대회입니다.','마라톤',NULL,'http://mokporun.com','2026-04-05','2026-04-05',NULL,NULL,NULL,NULL,'전남','목포 종합경기장',NULL,34.8266070,126.3968140,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"choihwaa@naver.com\", \"phone\": \"070-4797-2135\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"목포 유달산 마라톤 조직위원회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"http://mokporun.com\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(251,'2026-chuncheon-hoban-marathon','2026-chuncheon-hoban-marathon','2026 춘천 호반 마라톤','춘천 호반 마라톤은 아름다운 호반 도시 춘천의 자연 풍경을 배경으로 달릴 수 있는 대표적인 지역 마라톤 대회입니다. 송암스포츠타운을 중심으로 하프, 10km, 5km 코스로 운영되며, 비교적 완만한 코스와 쾌적한 환경으로 초보자부터 숙련된 러너까지 모두 참여하기 좋은 대회입니다. 지역 특유의 여유로운 분위기 속에서 러닝의 즐거움을 경험할 수 있습니다.','마라톤',5000,'http://kw-marathon.com','2026-04-18','2026-04-18',NULL,'03:00:00',NULL,NULL,'강원','춘천송암스포츠타운',NULL,37.8545070,127.6912180,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"033-264-1365\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"강원특별자치도 육상연맹, 비알씨\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념티셔츠, 배번호, 완주메달, 기능성 양말, 간식\", \"registrationSite\": \"http://kw-marathon.com\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(252,'asan-yi-sunshin-marathon-2026','asan-yi-sunshin-marathon-2026','제4회 아산 이순신 백의종군길 마라톤대회','아산 현충사 일원에서 열리는 마라톤 대회로, 이순신 장군의 백의종군길을 따라 달리며 역사와 자연을 함께 경험할 수 있는 러닝 이벤트입니다.','마라톤',7300,'https://mara1080.com/event/e40f1082-eb59-40b3-9fbe-b05afe6bf741','2026-04-25','2026-04-25','23:00:00',NULL,NULL,NULL,'충남','아산 현충사 앞 은행나무길',NULL,36.8049250,127.0266290,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"jeonmahyeop@naver.com\", \"phone\": \"042-638-1080\", \"manager\": \"아신시육상연맹, 전국마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"아산시육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념 티셔츠, 렌즈 고글\", \"registrationSite\": \"https://mara1080.com/event/e40f1082-eb59-40b3-9fbe-b05afe6bf741\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(253,'2026-seoul-half-marathon','2026-seoul-half-marathon','2026 서울 하프 마라톤','서울 하프 마라톤은 광화문을 출발해 한강을 따라 달리는 대표적인 도심 러닝 대회로, 서울의 주요 랜드마크와 한강 풍경을 동시에 즐길 수 있는 것이 특징입니다. 하프와 10km 코스로 구성되어 초보자부터 숙련된 러너까지 모두 참여할 수 있으며, 안정적인 운영과 높은 참여도로 매년 많은 러너들이 찾는 인기 대회입니다.','마라톤',10000,'https://www.seoulhalfmarathon.com/','2026-04-25','2026-04-26','22:30:00','03:00:00',NULL,NULL,'서울','광화문광장',NULL,37.5726020,126.9768900,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"seoulhalf@chosun.com\", \"phone\": \"02-724-6336\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"조선일보, 서울특별시, 서울특별시체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념티셔츠, 완주메달, 링티제로, 에너지젤, 선 스프레이, 토너패드 파우치, 유산균, 누룽지차\", \"registrationSite\": \"https://www.seoulhalfmarathon.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(254,'give-run-naju-2026','give-run-naju-2026','2026 기브런 in 나주','국제 구호개발 NGO 굿피플이 주최하는 기부형 러닝 이벤트로, 달리기를 통해 나눔을 실천하고 기부 문화를 확산하기 위한 참여형 마라톤입니다.','마라톤',4000,'https://giverun.co.kr/','2026-04-25','2026-04-25',NULL,NULL,NULL,NULL,'전남','영산강정원',NULL,35.0013140,126.7223810,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"namdotour89@naver.com\", \"phone\": \"061-921-9902\", \"manager\": \"남도기획\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"굿피플\"}, \"country\": \"KR\", \"program\": \"기부 캠페인, 경품 이벤트\", \"schedule\": null, \"souvenir\": \"완주메달, 티셔츠, 배번호, 기념품\", \"registrationSite\": \"https://giverun.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(255,'pohang-unification-marathon-2026','pohang-unification-marathon-2026','제24회 통일기원 포항 마라톤대회','다양한 지역에서 개최되는 러닝 페스티벌 형태의 이벤트로, 참가자 중심의 체험형 프로그램과 러닝 문화를 결합한 참여형 러닝 행사입니다.','마라톤',10000,'https://phrun.co.kr/','2026-04-25','2026-04-25','23:00:00',NULL,NULL,NULL,'경북','포항 종합운동장',NULL,36.0083060,129.3610610,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"054-241-0855\", \"manager\": \"포항시육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"민주평화통일자문회의 포항시협의회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://phrun.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(256,'samcheok-hwang-youngjo-marathon-2026','samcheok-hwang-youngjo-marathon-2026','제30회 삼척 황영조 국제 마라톤대회','삼척 엑스포광장을 중심으로 펼쳐지는 국제 마라톤 대회로, 다양한 거리 코스를 통해 누구나 참여할 수 있는 시민 참여형 러닝 이벤트입니다.','마라톤',5000,'https://mara1080.com/event/8921cdef-67fc-4e1c-9237-763520b90c80','2026-04-25','2026-04-25',NULL,NULL,NULL,NULL,'강원','삼척 엑스포광장',NULL,37.4385870,129.1602870,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"jeonmahyeop@naver.com\", \"phone\": \"042-638-1080\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"강원일보\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 런닝화, 티셔츠, 양말, 쌀\", \"registrationSite\": \"https://mara1080.com/event/8921cdef-67fc-4e1c-9237-763520b90c80\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(257,'ban-ki-moon-marathon-2026','ban-ki-moon-marathon-2026','제20회 반기문 마라톤대회','충북 음성에서 열리는 대표 마라톤 대회로, 반기문 전 UN 사무총장의 고향에서 개최되는 시민 참여형 러닝 이벤트입니다.','마라톤',8000,'http://www.bankimoonmarathon.kr/marathon/code/8044/','2026-04-26','2026-04-26',NULL,NULL,NULL,NULL,'충북','음성종합운동장',NULL,NULL,NULL,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"emara@daum.net\", \"phone\": \"1566-1936\", \"manager\": \"음성군체육회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"음성군\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념 티셔츠, 배번호, 완주 메달, 간식 패키지\", \"registrationSite\": \"http://www.bankimoonmarathon.kr/marathon/code/8044/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(259,'save-the-children-seoul-2026','save-the-children-seoul-2026','2026 세이브더칠드런 국제어린마라톤 서울','세이브더칠드런이 주최하는 국제 어린이 마라톤으로, 서울 여의도공원에서 열리는 참여형 러닝 이벤트입니다. 아이들과 가족이 함께 달리며 아동 권리와 나눔의 가치를 실천할 수 있는 공익형 마라톤입니다.','마라톤',3000,'https://www.sc.or.kr/marathon/main.do','2026-05-02','2026-05-02',NULL,NULL,NULL,NULL,'서울','여의도공원',NULL,37.5264620,126.9227600,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"marathon@sc.or.kr\", \"phone\": \"02-6900-4400\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"세이브더칠드런\"}, \"country\": \"KR\", \"program\": \"개회식, 스트레칭, 체험활동\", \"schedule\": null, \"souvenir\": \"완주메달, 스트링백\", \"registrationSite\": \"https://www.sc.or.kr/marathon/main.do\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(260,'womens-marathon-26th-2026','womens-marathon-26th-2026','제26회 여성마라톤대회','여성 러너들을 위한 대표 마라톤 대회로, 건강과 아름다움을 함께 나누는 러닝 축제입니다. 다양한 거리 코스를 통해 초보자부터 경험자까지 누구나 참여 가능하며, 도심 속에서 즐기는 밝고 활기찬 분위기의 참여형 마라톤 이벤트입니다.','마라톤',7000,'https://www.womenmarathon.co.kr/dorun/','2026-05-02','2026-05-02',NULL,NULL,NULL,NULL,'서울','평화의공원 평화광장',NULL,37.5653470,126.8961630,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"wincb@womennews.co.kr\", \"phone\": \"02-2036-9264\", \"manager\": \"여성문화네트워크\", \"sponsor\": null, \"instagram\": \"womenmarathon\", \"organizer\": \"서울특별시, 여성신문\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념티셔츠, 완주메달, 배번호, 선크림, 생리대, 멀티비타민, 감자칩, 토너패드, 일회용 수건, 여성신문, 치약\", \"registrationSite\": \"https://www.womenmarathon.co.kr/dorun/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(261,'save-the-children-iksan-2026','save-the-children-iksan-2026','2026 세이브더칠드런 국제어린마라톤 익산','세이브더칠드런이 주최하는 국제 어린이 마라톤으로, 익산 원광대학교에서 열리는 참여형 러닝 이벤트입니다. 아이들과 가족이 함께 달리며 아동 권리와 나눔의 가치를 실천할 수 있는 공익형 마라톤입니다.','마라톤',2000,'https://www.sc.or.kr/marathon/main.do','2026-05-02','2026-05-02',NULL,NULL,NULL,NULL,'전북','원광대학교',NULL,35.9708640,126.9537940,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"marathon@sc.or.kr\", \"phone\": \"02-6900-4400\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"세이브더칠드런\"}, \"country\": \"KR\", \"program\": \"개회식, 스트레칭, 체험활동\", \"schedule\": null, \"souvenir\": \"완주메달, 스트링백\", \"registrationSite\": \"https://www.sc.or.kr/marathon/main.do\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(262,'national-righteous-army-marathon-2026','national-righteous-army-marathon-2026','2026 전국 의병 마라톤대회','의병 정신을 기리고 나라 사랑의 의미를 되새기기 위해 열리는 전국 단위 마라톤 대회로, 역사와 러닝이 결합된 기념형 이벤트입니다. 다양한 거리 코스로 구성되어 초보자부터 동호인까지 누구나 참여 가능하며, 지역 문화와 함께 의미 있는 시간을 보낼 수 있는 참여형 마라톤입니다.','마라톤',5000,'https://urmarathon.com/ko/index.html','2026-05-02','2026-05-02','23:00:00',NULL,NULL,NULL,'경남','의령공설운동장',NULL,35.3163650,128.2674540,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"경남일보\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"경남일보\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://urmarathon.com/ko/index.html\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(264,'save-the-children-busan-2026','save-the-children-busan-2026','2026 세이브더칠드런 국제어린마라톤 부산','세이브더칠드런이 주최하는 국제 어린이 마라톤으로, 부산시민공원에서 열리는 참여형 러닝 이벤트입니다. 아이들과 가족이 함께 달리며 아동 권리와 나눔의 가치를 실천할 수 있는 공익형 마라톤입니다.','마라톤',2000,'https://www.sc.or.kr/marathon/main.do','2026-05-02','2026-05-02',NULL,NULL,NULL,NULL,'부산','부산시민공원',NULL,35.1683540,129.0574280,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"marathon@sc.or.kr\", \"phone\": \"02-6900-4400\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"세이브더칠드런\"}, \"country\": \"KR\", \"program\": \"개회식, 스트레칭, 체험활동\", \"schedule\": null, \"souvenir\": \"완주메달, 스트링백\", \"registrationSite\": \"https://www.sc.or.kr/marathon/main.do\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(265,'gurye-jirisan-spring-trail-marathon-1st-2026','gurye-jirisan-spring-trail-marathon-1st-2026','제1회 구례지리산 봄길 마라톤대회','지리산 자락과 섬진강 봄 풍경을 따라 달리는 구례 지역 마라톤으로, 자연 속에서 여유롭게 러닝을 즐길 수 있는 힐링형 대회입니다. 벚꽃과 신록이 어우러진 봄길 코스를 배경으로 초보자부터 동호인까지 누구나 참여 가능하며, 관광과 러닝을 함께 즐길 수 있는 지역 축제형 마라톤입니다.','마라톤',4000,'http://grrun.kr','2026-05-02','2026-05-02',NULL,NULL,NULL,NULL,'전남','구례공설운동장',NULL,35.2186190,127.4669130,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"061-921-6600\", \"manager\": \"오마이뉴스 광주전라본부, 구례군육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"오마이뉴스 광주전라본부, 구례군육상연맹\"}, \"country\": \"KR\", \"program\": \"식전공연, 준비운동, 개회식, 종목별 시상, 폐회식\", \"schedule\": null, \"souvenir\": \"기념 티셔츠, 완주메달, 간식\", \"registrationSite\": \"http://grrun.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(266,'namhae-terraced-rice-field-marathon-3rd-2026','namhae-terraced-rice-field-marathon-3rd-2026','제3회 남해다랑논 마라톤대회','남해의 아름다운 다랑논 풍경을 따라 달리는 지역 특색 마라톤으로, 바다와 계단식 논이 어우러진 이색 코스를 경험할 수 있는 대회입니다. 자연 속에서 힐링과 러닝을 동시에 즐길 수 있으며, 초보자부터 동호인까지 모두 참여 가능한 관광형 마라톤 이벤트입니다.','마라톤',700,'https://2026darangrun.org/','2026-05-02','2026-05-02','06:00:00',NULL,NULL,NULL,'경남','회룡농촌체험마을',NULL,34.8755090,127.8279090,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"nh8005@naver.com\", \"phone\": \"010-5503-8005\", \"manager\": \"회룡농촌 체험 휴양마을\", \"sponsor\": null, \"instagram\": \"darangrun\", \"organizer\": \"회룡농촌 체험 휴양마을\"}, \"country\": \"KR\", \"program\": \"층층마켓, 개획식, 준비운동, 다랑논 페스타, 회룡마을 밥상, 버스킹\", \"schedule\": null, \"souvenir\": \"완주메달, 기념 티셔츠. 지역 농산물\", \"registrationSite\": \"https://2026darangrun.org/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(267,'save-the-children-incheon-2026','save-the-children-incheon-2026','2026 세이브더칠드런 국제어린마라톤 인천','세이브더칠드런이 주최하는 국제 어린이 마라톤으로, 인천 아시아드경기장에서 열리는 참여형 러닝 이벤트입니다. 아이들과 가족이 함께 달리며 아동 권리와 나눔의 가치를 실천할 수 있는 공익형 마라톤입니다.','마라톤',1500,'https://www.sc.or.kr/marathon/main.do','2026-05-02','2026-05-02',NULL,NULL,NULL,NULL,'인천','인천아시아드경기장',NULL,37.5478280,126.6666070,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"marathon@sc.or.kr\", \"phone\": \"02-6900-4400\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"세이브더칠드런\"}, \"country\": \"KR\", \"program\": \"개회식, 스트레칭, 체험활동\", \"schedule\": null, \"souvenir\": \"완주메달, 스트링백\", \"registrationSite\": \"https://www.sc.or.kr/marathon/main.do\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(268,'2026-heart-signal-running-festa','2026-heart-signal-running-festa','2026 하트시그널 러닝 페스타','연애 예능 ‘하트시그널’의 설렘을 담아낸 특별한 러닝 페스타로, 서울 마포구 문화비축기지 일대에서 펼쳐집니다. 10km 코스를 따라 달리며 다양한 미션과 프로그램을 즐기고, 러닝 이후에는 자연스러운 교류와 여운이 이어지는 체험형 이벤트로 색다른 즐거움을 선사합니다.','마라톤',7000,'https://heartsignalrunfesta.com/','2026-05-03','2026-05-03','07:30:00',NULL,NULL,NULL,'서울','문화비축기지',NULL,37.5707450,126.8943020,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"heartsignalrunfesta@gmail.com\", \"phone\": null, \"manager\": \"BauneiComms & MINAMCOMPANY\", \"sponsor\": null, \"instagram\": \"heartsignal.runningfesta\", \"organizer\": \"채널A\"}, \"country\": \"KR\", \"program\": \"러닝, 미니 운동회, 로테이션 소개팅, 참여형 부스 이벤트\", \"schedule\": null, \"souvenir\": \"반팔티셔츠, 배번호, 배번호 스티커, 베로카 멀티비타민, 프로틴 쉐이크, 아미노바이탈, 바티스트, 메디힐 토너패드, 일동제약 케어리브, 마스크팩, 케토레이, 박카스맛 젤리, 왕실초코, 빵\", \"registrationSite\": \"https://heartsignalrunfesta.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(269,'save-the-children-daejeon-2026','save-the-children-daejeon-2026','2026 세이브더칠드런 국제어린마라톤 대전','세이브더칠드런이 주최하는 국제 어린이 마라톤으로, 대전 갑천생태호수공원에서 열리는 참여형 러닝 이벤트입니다. 아이들과 가족이 함께 달리며 아동 권리와 나눔의 가치를 실천할 수 있는 공익형 마라톤입니다.','마라톤',2000,'https://www.sc.or.kr/marathon/main.do','2026-05-02','2026-05-02',NULL,NULL,NULL,NULL,'대전','갑천생태호수공원',NULL,36.3350490,127.3513210,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"marathon@sc.or.kr\", \"phone\": \"02-6900-4400\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"세이브더칠드런\"}, \"country\": \"KR\", \"program\": \"개회식, 스트레칭, 체험활동\", \"schedule\": null, \"souvenir\": \"완주메달, 스트링백\", \"registrationSite\": \"https://www.sc.or.kr/marathon/main.do\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(270,'518-marathon-26th-2026','518-marathon-26th-2026','제26회 5·18 마라톤대회','5·18 민주화운동의 정신을 기리기 위해 열리는 의미 있는 마라톤 대회로, 광주 일원에서 진행되는 역사·기념형 러닝 이벤트입니다. 참가자들은 달리며 희생과 민주주의의 가치를 되새길 수 있으며, 다양한 거리 구성으로 시민 누구나 참여 가능한 상징적인 마라톤입니다.','마라톤',1500,'https://518run.com','2026-05-02','2026-05-02','08:00:00',NULL,NULL,NULL,'광주','국립5.18민주묘지',NULL,35.2354550,126.9401240,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"전남매일\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"5·18기념재단, 전남매일\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 간식\", \"registrationSite\": \"https://518run.com\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(271,'21st-boseong-green-tea-marathon','21st-boseong-green-tea-marathon','제21회 보성녹차 마라톤대회','보성의 푸른 녹차밭과 남해의 자연 풍경을 따라 달리는 지역 대표 마라톤으로, 보성공설운동장을 중심으로 펼쳐지는 다양한 코스를 통해 봄의 여유와 상쾌함을 느낄 수 있는 힐링형 러닝 대회입니다.','마라톤',9000,'https://mara1080.com/event/6c02d9f8-cbe9-4a7b-ba9d-6e1f93a18b1a','2026-05-02','2026-05-02',NULL,NULL,NULL,NULL,'전남','보성공설운동장',NULL,34.7733990,127.0945390,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"042-638-1080\", \"manager\": \"보성녹차마라톤연합회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"보성군체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 공식티셔츠, 참가키트\", \"registrationSite\": \"https://mara1080.com/event/6c02d9f8-cbe9-4a7b-ba9d-6e1f93a18b1a\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(272,'2026-goobne-oven-run-busan','2026-goobne-oven-run-busan','2026 굽네 오븐런 부산','부산의 해안 풍경을 배경으로 펼쳐지는 이색 러닝 이벤트로, 굽네 브랜드와 함께하는 즐거운 분위기 속에서 누구나 부담 없이 참여할 수 있는 체험형 러닝 대회입니다. 비교적 짧은 거리 구성으로 러닝 초보자도 쉽게 도전할 수 있으며, 참가자들에게 다양한 즐길 거리와 특별한 경험을 제공하는 축제형 마라톤입니다.','마라톤',4000,'https://goobne-ovenrun.com/','2026-05-03','2026-05-03',NULL,NULL,NULL,NULL,'부산','대저생태공원',NULL,35.2051190,128.9826680,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"070-7613-6119\", \"manager\": \"조이플로우, 무브네이션\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"지앤푸드, KNN\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://goobne-ovenrun.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(273,'very-berry-run-2026','very-berry-run-2026','2026 베리베리런','거창한 딸기 축제와 함께 열리는 이색 테마 러닝 행사로, 참가자들이 딸기 콘셉트로 달리며 다양한 체험과 완주 혜택을 즐길 수 있는 가족형 러닝 페스티벌입니다.','마라톤',400,'https://www.lccl.co.kr/veryberryrun','2026-05-03','2026-05-03',NULL,'19:00:00',NULL,NULL,'경남','거창 스포츠파크','경상남도 거창군 거창읍 심소정길39-36',35.6924680,127.9279850,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"dy.gorani@gmail.com\", \"phone\": \"010-4945-9556\", \"manager\": \"LCCL\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"거창한 딸기 축제\"}, \"country\": \"KR\", \"program\": \"딸기 테마 러닝, 체험형 코스, 축제 프로그램, 완주 이벤트\", \"schedule\": null, \"souvenir\": \"반다나(손수건), 배번호 스티커, 딸기 간식 키트, 딸기 500g, 완주 메달\", \"registrationSite\": \"https://www.lccl.co.kr/veryberryrun\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(275,'2026-i-am-solo-run','2026-i-am-solo-run','2026 나는 솔로런','연애 리얼리티 프로그램 ‘나는 SOLO’의 세계관을 접목한 이색 마라톤으로, 참가자들이 캐릭터 배번호를 선택해 달리며 다양한 미션과 이벤트를 체험하는 참여형 러닝 이벤트입니다. 단순한 기록 경쟁을 넘어 자기소개, 교류, 선택 이벤트 등 프로그램 요소를 반영해 재미와 경험을 동시에 제공하는 축제형 마라톤입니다.','마라톤',9000,'https://solorun.kr','2026-05-09','2026-05-09',NULL,NULL,NULL,NULL,'서울','여의도공원 문화의마당',NULL,37.5248390,126.9204650,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"emara@hanmail.net\", \"phone\": \"1566-1936\", \"manager\": null, \"sponsor\": null, \"instagram\": \"iamsolo_run\", \"organizer\": \"런코리아\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://solorun.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(276,'busan-50k-2026','busan-50k-2026','2026 BUSAN 50K','부산의 산과 바다를 아우르는 장거리 트레일 러닝 이벤트로, 50km 코스를 중심으로 한 도전형 대회입니다. 다양한 지형을 넘나드는 코스로 체력과 전략이 요구되며, 울트라 러너들에게 매력적인 코스를 제공합니다. 부산의 자연 풍경을 만끽하며 한계를 시험할 수 있는 트레일 러닝 대회입니다.','트레일러닝',NULL,'https://www.busan-50k.com','2026-05-09','2026-05-09',NULL,NULL,NULL,NULL,'부산','신라대학교',NULL,35.1681480,128.9970470,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"info@bprideofficial.com\", \"phone\": \"010-6635-4199\", \"manager\": \"비프라이드\", \"sponsor\": null, \"instagram\": \"busan50k_official\", \"organizer\": \"비프라이드\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 배번, 보관백, 에너지젤, 액티브 아미노산, 할인권, 백스삭스\", \"registrationSite\": \"https://www.busan-50k.com\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(277,'save-the-children-ansan-2026','save-the-children-ansan-2026','2026 세이브더칠드런 국제어린마라톤 안산','세이브더칠드런이 주최하는 국제 어린이 마라톤으로, 안산 호수공원에서 열리는 참여형 러닝 이벤트입니다. 아이들과 가족이 함께 달리며 아동 권리와 나눔의 가치를 실천할 수 있는 공익형 마라톤입니다.','마라톤',2000,'https://www.sc.or.kr/marathon/main.do','2026-05-09','2026-05-09',NULL,NULL,NULL,NULL,'경기','안산호수공원',NULL,37.2979190,126.8275750,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"marathon@sc.or.kr\", \"phone\": \"02-6900-4400\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"세이브더칠드런\"}, \"country\": \"KR\", \"program\": \"개회식, 스트레칭, 체험활동\", \"schedule\": null, \"souvenir\": \"완주메달, 스트링백\", \"registrationSite\": \"https://www.sc.or.kr/marathon/main.do\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(278,'2026-yongin-marathon','2026-yongin-marathon','2026 용인 마라톤대회','2026 용인 마라톤대회는 도심과 자연이 어우러진 코스를 따라 달리며 용인의 매력을 온전히 느낄 수 있는 러닝 이벤트입니다. 체계적인 운영과 다양한 거리 구성으로 초보자부터 숙련 러너까지 모두 참여할 수 있으며, 지역의 활기와 함께하는 건강한 러닝 경험을 제공합니다.','마라톤',5000,'https://yonginmarathon.net/','2026-05-09','2026-05-09','23:30:00',NULL,NULL,NULL,'용인','용인시청',NULL,37.2414430,127.1806480,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"1600-3962\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"용인신문사\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://yonginmarathon.net/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(279,'save-the-children-changwon-2026','save-the-children-changwon-2026','2026 세이브더칠드런 국제어린마라톤 창원','세이브더칠드런이 주최하는 국제 어린이 마라톤으로, 창원 마산 315해양누리공원에서 열리는 참여형 러닝 이벤트입니다. 아이들과 가족이 함께 달리며 아동 권리와 나눔의 가치를 실천할 수 있는 공익형 마라톤입니다.','마라톤',1500,'https://www.sc.or.kr/marathon/main.do','2026-05-09','2026-05-09',NULL,NULL,NULL,NULL,'경남','3.15해양누리공원',NULL,35.1867700,128.5640030,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"marathon@sc.or.kr\", \"phone\": \"02-6900-4400\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"세이브더칠드런\"}, \"country\": \"KR\", \"program\": \"개회식, 스트레칭, 체험활동\", \"schedule\": null, \"souvenir\": \"완주메달, 스트링백\", \"registrationSite\": \"https://www.sc.or.kr/marathon/main.do\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(280,'boryeong-mud-beach-marathon-23rd','boryeong-mud-beach-marathon-23rd','제23회 보령머드임해 마라톤','보령 대천해수욕장을 배경으로 열리는 해변 마라톤으로, 바다와 머드 축제의 분위기를 함께 즐길 수 있는 이색 러닝 대회입니다. 해안 도로를 따라 시원한 바닷바람을 느끼며 달릴 수 있으며, 다양한 거리 코스로 초보자부터 동호인까지 모두 참여 가능한 관광형 마라톤입니다.','마라톤',5000,'https://brrun.co.kr/','2026-05-09','2026-05-09',NULL,NULL,NULL,NULL,'충남','대천해수욕장',NULL,36.3062560,129.5159720,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"brmarathon@naver.com\", \"phone\": \"02-785-0583\", \"manager\": \"보령시 육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"보령시 육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 티셔츠\", \"registrationSite\": \"https://brrun.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(281,'seoul-stroller-run-2026','seoul-stroller-run-2026','2026 서울 유아차 레이스','광화문광장에서 여의도공원까지 서울 도심을 달리는 가족 참여형 유아차 러닝 행사로, 부모와 아이가 함께 특별한 추억을 만들 수 있는 서울 대표 패밀리 러닝 이벤트입니다.','마라톤',NULL,'https://seoulstrollerrun.co.kr/','2026-05-09','2026-05-10','22:30:00','02:30:00',NULL,NULL,'서울','서울어린이대공원','서울특별시 종로구 세종대로 175',37.5495860,127.0825670,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"strollerrun25@gmail.com\", \"phone\": \"02-338-0344\", \"manager\": \"runable\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"atalante\"}, \"country\": \"KR\", \"program\": \"출발지 행사, 유아차 런, 도착지 행사, 가족 체험 프로그램\", \"schedule\": null, \"souvenir\": \"배번호, 기념품, 완주 메달, 가족 체험 프로그램\", \"registrationSite\": \"https://seoulstrollerrun.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(282,'coffee-bbangbbang-run-2026','coffee-bbangbbang-run-2026','커피 빵빵런 2026','커피와 빵을 테마로 한 이색 러닝 이벤트로, 달리기와 함께 다양한 먹거리와 여유로운 분위기를 즐길 수 있는 체험형 러닝 대회입니다. 비교적 짧은 거리로 구성되어 누구나 부담 없이 참여할 수 있으며, 러닝과 미식, 휴식을 함께 경험할 수 있는 축제형 러닝 프로그램입니다.','마라톤',NULL,'https://coffeebbangrun.com/','2026-05-09','2026-05-10',NULL,NULL,NULL,NULL,'강원','경포호수광장',NULL,37.7980800,128.9086450,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"1986프로덕션\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"1986프로덕션\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 공식티셔츠, 배번호표, 기록칩, 멜론빵, 노티드 케이크바, 캇예스 사우어, 링크제로, 풀무원샘풀\", \"registrationSite\": \"https://coffeebbangrun.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(283,'haha-hoho-marathon-2026','haha-hoho-marathon-2026','2026 하하호호 마라톤대회','즐거움과 웃음을 테마로 한 참여형 마라톤 대회로, 기록 경쟁보다는 함께 달리며 행복을 나누는 러닝 이벤트입니다. 다양한 거리 코스로 구성되어 가족·친구와 함께 부담 없이 참여할 수 있으며, 밝고 유쾌한 분위기 속에서 러닝의 재미를 경험할 수 있는 축제형 마라톤입니다.','마라톤',NULL,'http://xn--o39a84ke5dgxc710an6as16b.kr','2026-05-10','2026-05-10',NULL,NULL,NULL,NULL,'서울','신정교하부육상트랙구장',NULL,37.5186240,126.8805360,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"km4219@daum.net\", \"phone\": \"1644-4219\", \"manager\": \"대한생활체육마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"대한생활체육마라톤협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품티셔츠, 배번호, 기록칩, 간식, 모바일 기록증\", \"registrationSite\": \"http://xn--o39a84ke5dgxc710an6as16b.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(284,'daejeon-three-rivers-marathon-22nd-2026','daejeon-three-rivers-marathon-22nd-2026','제22회 대전 3대하천 마라톤대회','대전의 대표 하천인 갑천·유등천·대전천을 따라 달리는 지역 대표 마라톤으로, 도심 속 자연을 느끼며 러닝을 즐길 수 있는 대회입니다. 비교적 평탄한 코스로 기록 도전에도 적합하며, 다양한 거리 구성으로 초보자부터 동호인까지 누구나 참여 가능한 시민 참여형 마라톤입니다.','마라톤',5000,'https://www.tjrace.net','2026-05-10','2026-05-10',NULL,NULL,NULL,NULL,'대전','대전엑스포 시민광장',NULL,36.3683740,127.3884980,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"djib3311@gmail.com\", \"phone\": null, \"manager\": \"대전일보사, 대전광역시체육회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"대전일보사, 대전광역시체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://www.tjrace.net\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(285,'hyrox-incheon-2026','hyrox-incheon-2026','2026 하이록스 인천','하이록스 인천은 러닝과 기능성 운동을 결합한 글로벌 피트니스 레이스로, 송도 컨벤시아에서 개최되는 대형 실내 스포츠 이벤트입니다. 참가자는 1km 러닝과 8개의 운동 스테이션을 반복 수행하며 개인, 더블, 릴레이 등 다양한 방식으로 경쟁할 수 있습니다. 전 세계 동일한 규격으로 진행되어 기록 비교가 가능한 것이 특징이며, 초보자부터 상급자까지 모두 참여할 수 있는 체력 기반 레이스입니다.','하이록스',3000,'https://hyroxsouthkorea.com','2026-05-15','2026-05-17',NULL,NULL,NULL,NULL,'인천','송도 컨벤시아',NULL,37.3889540,126.6465320,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"info@hyrox.kr\", \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"HYROX World GmbH\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"피니셔 패치, 완주 기록\", \"registrationSite\": \"https://hyroxsouthkorea.com\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(286,'galaxy-watch-run-everland-2026','galaxy-watch-run-everland-2026','갤럭시 워치런 @사파리','삼성 헬스와 함께 에버랜드 전역을 달리는 이색 러닝 이벤트로, 사파리와 로스트밸리를 포함한 약 4.82km 코스를 경험할 수 있는 체험형 러닝 프로그램입니다.','마라톤',400,'https://www.samsung.com/sec/event/galaxywatchrun2026/','2026-05-16','2026-05-16','21:00:00',NULL,NULL,NULL,'경기','에버랜드',NULL,37.2940990,127.2025460,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"galaxys26_studio@naver.com\", \"phone\": \"02-2088-3989\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"삼성 헬스\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"추후 공개\", \"registrationSite\": \"https://www.samsung.com/sec/event/galaxywatchrun2026/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(287,'biodiversity-dadadarun-2026','biodiversity-dadadarun-2026','2026 연구단지 생물다양성 마라톤 다다다런','국립중앙과학관과 갑천변 일대에서 열리는 생물다양성 마라톤으로, 자연 속 코스를 달리며 우리 주변 생명과 환경의 소중함을 함께 느낄 수 있는 러닝 행사입니다.','마라톤',NULL,'https://www.science.go.kr/mps/0/bbs/431/moveBbsNttDetail.do?nttSn=49006','2026-05-16','2026-05-16',NULL,'03:00:00',NULL,NULL,'대전','국립중앙과학관','대전광역시 유성구 대덕대로 481',36.3760580,127.3767040,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"070-4112-6298\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"국립중앙과학관\"}, \"country\": \"KR\", \"program\": \"개회식 및 준비운동, 5km·10km 마라톤, 시상식\", \"schedule\": null, \"souvenir\": \"배번, 기념 티셔츠, 음료 및 간식, 완주 기념 메달\", \"registrationSite\": \"https://www.science.go.kr/mps/0/bbs/431/moveBbsNttDetail.do?nttSn=49006\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(288,'1st-gyeonggi-sinmun-seaside-marathon','1st-gyeonggi-sinmun-seaside-marathon','제1회 경기신문 씨사이드 마라톤대회','서해 바다를 따라 시원한 풍경 속에서 달릴 수 있는 제1회 씨사이드 마라톤 대회로, 경기신문이 주최하는 새로운 해안 러닝 이벤트입니다. 바다와 자연이 어우러진 코스를 배경으로 초보자부터 러너까지 누구나 참여할 수 있으며, 탁 트인 풍경 속에서 특별한 러닝 경험을 선사합니다.','마라톤',5000,'https://kgseasiderun.co.kr/','2026-05-16','2026-05-16',NULL,NULL,NULL,NULL,'인천','씨사이드파크',NULL,37.4827140,126.5691380,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"경기신문\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"티셔츠, 배번호, 기록칩, 완주메달, 간식, 온라인기록증\", \"registrationSite\": \"https://kgseasiderun.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(289,'2026-seoul-shinmun-half-marathon','2026-seoul-shinmun-half-marathon','2026 서울신문 하프마라톤 대회','2026 서울신문 하프마라톤 대회는 상암 평화의공원을 출발해 한강시민공원을 따라 달리는 대표 도심 러닝 이벤트입니다. 하프, 10km, 5km 코스로 구성되어 다양한 수준의 러너들이 참여할 수 있으며, 평탄한 코스와 한강 풍경 속에서 기록과 즐거움을 동시에 경험할 수 있는 대회입니다.','마라톤',NULL,'https://run.seoul.co.kr/','2026-05-16','2026-05-16',NULL,NULL,NULL,NULL,'서울','평화의공원',NULL,37.5625670,126.8950620,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"help@sportlink.co.kr\", \"phone\": \"02-785-1915\", \"manager\": \"서울신문\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"서울신문\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"필라 기능성 티셔츠, 필라 스포츠 장목 양말, 필라 헤어밴드, 쟈뎅 페이스메이트 버닝, 뉴니스 수분, 진정 마스크\", \"registrationSite\": \"https://run.seoul.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(290,'2006-gold-rush','2006-gold-rush','2026 골드 러시 마라톤','황금빛 자연과 도심을 배경으로 달리는 이색 테마 마라톤으로, 참가자들이 ‘골드 러시’ 콘셉트를 즐기며 레이스를 완주하는 체험형 러닝 이벤트입니다. 다양한 코스와 이벤트가 함께 운영되며 기록뿐 아니라 즐거움과 추억을 동시에 제공하는 축제형 마라톤입니다. 가족과 친구, 러너 모두가 함께 참여하기 좋은 대회입니다.','마라톤',6000,'https://runable.me','2026-05-16','2026-05-17','23:00:00','02:00:00',NULL,NULL,'경기','하남미사경정공원',NULL,37.5615630,127.2063200,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"러너블\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"러너블\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://runable.me\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(291,'518-marathon-2026','518-marathon-2026','2026 RUN5·18 도청가는 길','5·18 민주화운동을 기념하는 의미 있는 마라톤 대회로, 광주 도심을 달리며 민주·인권·평화의 가치를 되새길 수 있는 시민 참여형 러닝 이벤트입니다. 다양한 코스로 구성되어 가족부터 러너까지 모두 함께 참여할 수 있는 광주 대표 기념 마라톤입니다.','마라톤',5000,'https://run518.com/','2026-05-16','2026-05-16','08:18:00',NULL,NULL,NULL,'광주','전남대학교',NULL,35.1756930,126.9070840,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"0728shinemkt@naver.com\", \"phone\": \"010-4071-0518\", \"manager\": \"광주광역시\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"광주광역시\"}, \"country\": \"KR\", \"program\": \"5·18 기념행사, 시민 참여 러닝 프로그램\", \"schedule\": null, \"souvenir\": \"기능성 티셔츠, 포카드, 스링 백, 기념메달, 양말\", \"registrationSite\": \"https://run518.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(292,'incheon-athletics-federation-presidents-marathon-2026','incheon-athletics-federation-presidents-marathon-2026','2026 인천광역시육상연맹회장배 마라톤대회','인천광역시육상연맹이 주최하는 공식 마라톤 대회로, 시민과 동호인이 함께 참여하는 지역 대표 러닝 이벤트입니다. 다양한 거리 코스를 통해 초보자부터 경험자까지 모두 참가 가능하며, 기록 측정과 함께 건강한 러닝 문화를 확산하는 데 의미를 둔 생활체육형 마라톤입니다.','마라톤',5000,'https://incheonafcup.co.kr/','2026-05-16','2026-05-16','23:30:00',NULL,NULL,NULL,'인천','경인아라뱃길여객터미널아라타워',NULL,37.5585710,126.6074570,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"1866-1718\", \"manager\": \"인천광역시육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"인천광역시육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품, 배번호, 온라인기록증\", \"registrationSite\": \"https://incheonafcup.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(293,'yangju-honey-run-2026','yangju-honey-run-2026','시골\'S런 - 양주 꿀런','양주 나리농원에서 열리는 이색 러닝 이벤트로, 자연 속에서 달리며 지역 특색을 즐길 수 있는 체험형 러닝 대회입니다.','마라톤',NULL,'https://www.sfinder.co.kr/contest/contest_info/390','2026-05-16','2026-05-16','01:30:00',NULL,NULL,NULL,'경기','양주 나리농원',NULL,37.7872170,127.0836790,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"스파인더, 플랜디\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"스파인더\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://www.sfinder.co.kr/contest/contest_info/390\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(294,'seocheon-hansan-ramie-marathon-2026','seocheon-hansan-ramie-marathon-2026','2026 서천한산모시 마라톤대회','서천 한산모시의 전통과 지역 문화를 배경으로 펼쳐지는 마라톤 대회로, 한산모시의 고장 서천 일대를 달리며 여유로운 풍경과 함께 러닝을 즐길 수 있습니다. 지역 축제와 연계되어 다양한 볼거리와 체험을 함께 경험할 수 있는 힐링형 마라톤 이벤트입니다.','마라톤',2000,'https://mosirun.co.kr/','2026-05-16','2026-05-16',NULL,NULL,NULL,NULL,'충남','한산모시체육관','충청남도 서천군 한산면 지현리 14-1',36.0814290,126.8071150,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"070-8224-6363\", \"manager\": \"서천군육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"서천군체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념품, 배번호, 완주메달, 온라인기록증, 기록칩\", \"registrationSite\": \"https://mosirun.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(295,'just-run10-yangsan-2026','just-run10-yangsan-2026','2026 JUST RUN10 양산','양산에서 열리는 JUST RUN10 시리즈 러닝 대회로, 10km 중심의 기록형 레이스를 즐길 수 있는 이벤트입니다. 비교적 빠른 코스로 구성되어 기록 도전에 적합하며, 초보자부터 러닝 경험자까지 누구나 참여할 수 있는 스피드형 마라톤입니다.','마라톤',NULL,'https://runten.co.kr/competitions/c626ed83-0e41-4830-9ce0-5b33659cc63b','2026-05-16','2026-05-16',NULL,NULL,NULL,NULL,'경남','가산수변공원',NULL,35.2953440,129.0180110,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"runningbreaker@naver.com\", \"phone\": \"042-710-2058\", \"manager\": \"전국러닝협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"러닝브레이커\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념 티셔츠, 배번호, 기록칩, 간식\", \"registrationSite\": \"https://runten.co.kr/competitions/c626ed83-0e41-4830-9ce0-5b33659cc63b\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(296,'the-north-face-100-korea-2026','the-north-face-100-korea-2026','2026 THE NORTH FACE 100 KOREA with VECTIV','노스페이스가 주최하는 글로벌 트레일러닝 대회 \'TNF 100\'의 한국 대회입니다. 강릉 경포호수광장을 중심으로 10K, 22K, 50K, 100K 4개 부문으로 나뉘어 진행됩니다.','트레일러닝',NULL,'https://www.thenorthfacekorea.co.kr/tnf100/info','2026-05-16','2026-05-16',NULL,NULL,NULL,NULL,'강원','강릉 경포호수광장','강원 강릉시 초당동 459-28',37.7980540,128.9086130,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"1661-3512\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"노스페이스\"}, \"country\": \"KR\", \"program\": \"10K, 22K, 50K, 100K 트레일러닝\", \"schedule\": null, \"souvenir\": \"참가 기념품, 완주 메달, 완주 기념품\", \"registrationSite\": \"https://www.thenorthfacekorea.co.kr/tnf100/info\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(297,'food-safety-marathon-2026','food-safety-marathon-2026','2026 식품안전 마라톤대회','식품안전의 중요성을 알리기 위해 개최되는 공익 마라톤 대회로, 건강한 식생활과 안전한 먹거리 문화를 주제로 한 참여형 러닝 이벤트입니다. 다양한 거리 코스를 통해 누구나 부담 없이 참여할 수 있으며, 캠페인과 함께 의미 있는 시간을 보낼 수 있는 공익형 마라톤입니다.','마라톤',5000,'https://mara1080.com/event/29a34ee9-32a9-4a3b-b92f-37b3772cc183','2026-05-16','2026-05-16','23:30:00',NULL,NULL,NULL,'대전','대전엑스포 시민광장',NULL,36.3684860,127.3881010,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"jeonmahyeop@naver.com\", \"phone\": \"042-638-1087\", \"manager\": \"식품의약품안전처, 전국마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"식품의약품안전처, 전국마라톤협회\"}, \"country\": \"KR\", \"program\": \"황영조 팬사인회, 이봉주 팬사인회\", \"schedule\": null, \"souvenir\": \"완주메달, 기능성 티셔츠, 빵, 음료, 간식\", \"registrationSite\": \"https://mara1080.com/event/29a34ee9-32a9-4a3b-b92f-37b3772cc183\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(298,'the-race-daejeon-10k-2026','the-race-daejeon-10k-2026','2026 더 레이스 대전 10K','대전 도심에서 펼쳐지는 10km 러닝 이벤트로, 비교적 평탄한 코스를 따라 기록 도전에 적합한 대회입니다. 도심 속 쾌적한 주로를 기반으로 초보자부터 숙련 러너까지 모두 참여 가능하며, 스피드와 러닝의 재미를 동시에 느낄 수 있는 참여형 마라톤입니다.','마라톤',5000,'https://daejeon.therace.co.kr/index.php','2026-05-16','2026-05-16','23:00:00',NULL,NULL,NULL,'대전','벚꽃한터',NULL,36.3545250,127.4979580,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"스포맥스코리아\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"헤럴드경제\"}, \"country\": \"KR\", \"program\": \"개획식, 시상식, 포토존, 물품보관소\", \"schedule\": null, \"souvenir\": \"완주메달, 기념 티셔츠\", \"registrationSite\": \"https://daejeon.therace.co.kr/index.php\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(299,'save-the-children-daegu-2026','save-the-children-daegu-2026','2026 세이브더칠드런 국제어린마라톤 대구','세이브더칠드런이 주최하는 국제 어린이 마라톤으로, 대구 코오롱야외음악당에서 열리는 참여형 러닝 이벤트입니다. 아이들과 가족이 함께 달리며 아동 권리와 나눔의 가치를 실천할 수 있는 공익형 마라톤입니다.','마라톤',2000,'https://www.sc.or.kr/marathon/main.do','2026-05-16','2026-05-16',NULL,NULL,NULL,NULL,'대구','코오롱야외음악당',NULL,35.8511970,128.5572760,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"marathon@sc.or.kr\", \"phone\": \"02-6900-4400\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"세이브더칠드런\"}, \"country\": \"KR\", \"program\": \"개회식, 스트레칭, 체험활동\", \"schedule\": null, \"souvenir\": \"완주메달, 스트링백\", \"registrationSite\": \"https://www.sc.or.kr/marathon/main.do\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(300,'hwacheon-dmz-rally-2026','hwacheon-dmz-rally-2026','2026 화천 DMZ 랠리','화천생활체육공원 주경기장에서 출발하는 자전거 랠리 대회로, MTB와 CYCLE 참가자가 화천 DMZ 일대 명품 코스를 달리는 장거리 라이딩 행사입니다.','사이클',5000,'https://dmzrally.wizrun.com/','2026-05-17','2026-05-17',NULL,NULL,NULL,NULL,'강원','화천생활체육공원','강원 화천군 하남면 위라리 514',38.0964270,127.7019090,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"dmzrally@gmail.com\", \"phone\": \"031-821-9940\", \"manager\": \"화천군자전거연맹, 위즈런솔루션\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"화천군\"}, \"country\": \"KR\", \"program\": \"화천DMZ랠리 명품코스 MTB·CYCLE\", \"schedule\": null, \"souvenir\": \"배번호, 기록측정용 일회용 칩, 기념품\", \"registrationSite\": \"https://dmzrally.wizrun.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(301,'save-the-children-pohang-2026','save-the-children-pohang-2026','2026 세이브더칠드런 국제어린마라톤 포항','세이브더칠드런이 주최하는 국제 어린이 마라톤으로, 포항 형산강체육공원에서 열리는 참여형 러닝 이벤트입니다. 아이들과 가족이 함께 달리며 아동 권리와 나눔의 가치를 실천할 수 있는 공익형 마라톤입니다.','마라톤',1500,'https://www.sc.or.kr/marathon/main.do','2026-05-23','2026-05-23','08:00:00',NULL,NULL,NULL,'경북','형산강체육공원',NULL,36.0148700,129.3735800,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"marathon@sc.or.kr\", \"phone\": \"02-6900-4400\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"세이브더칠드런\"}, \"country\": \"KR\", \"program\": \"개회식, 스트레칭, 체험활동\", \"schedule\": null, \"souvenir\": \"완주메달, 스트링백\", \"registrationSite\": \"https://www.sc.or.kr/marathon/main.do\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(302,'31-ocean-day-marathon','31-ocean-day-marathon','제31회 바다의날 마라톤대회','제31회 바다의날 마라톤대회는 바다의 소중함을 기념하며 해안 풍경 속에서 달릴 수 있는 특별한 러닝 이벤트입니다. 시원한 바닷바람과 함께하는 코스로 누구나 부담 없이 참여할 수 있으며, 자연과 러닝의 즐거움을 동시에 느낄 수 있는 의미 있는 마라톤 대회입니다.','마라톤',7000,'http://badamarathon.com/','2026-05-23','2026-05-23','08:00:00',NULL,NULL,NULL,'서울','평화의공원',NULL,37.5625240,93.8952330,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"badamarathoncs@gmail.com\", \"phone\": \"031-821-9950\", \"manager\": \"한국해운협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"한국해양산업총연합회 · 한국해운신문\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기능성티셔츠, 멸치세트, 완주메달, 마라톤양말(하프참가자)\", \"registrationSite\": \"http://badamarathon.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(303,'2026-harurun-marathon','2026-harurun-marathon','2026 하루런 마라톤','하루야채와 함께하는 하루런 마라톤은 건강한 라이프스타일을 주제로 기획된 러닝 이벤트입니다. 경기도 하남 미사경정공원에서 개최되며 5km와 10km 코스로 운영되어 다양한 수준의 참가자가 참여할 수 있습니다. 러닝과 함께 체험형 콘텐츠와 이벤트가 결합된 축제형 마라톤으로 구성되어 있습니다.','마라톤',3500,'https://www.harurun.co.kr','2026-05-23','2026-05-23','08:00:00','11:00:00',NULL,NULL,'경기','미사경정공원',NULL,37.5615670,127.2060200,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"hy-harurun@naver.com\", \"phone\": \"05-508-1102\", \"manager\": \"에치와이\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"에치와이\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념티셔츠, 배번호, 완주메달, 간식\", \"registrationSite\": \"https://www.harurun.co.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(304,'hanwha-life-signature-63-run-2026','hanwha-life-signature-63-run-2026','2026 한화생명 시그니처 63RUN','서울 여의도 63빌딩에서 1,251개 계단을 오르는 수직 마라톤 대회로, 기록 경쟁을 넘어 도전의 의미를 경험할 수 있는 이색 러닝 이벤트입니다.','마라톤',500,'https://www.ticketlink.co.kr/product/62816','2026-05-23','2026-05-23','07:30:00',NULL,NULL,NULL,'서울','63빌딩',NULL,37.5200290,126.9400620,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"2026.63run@gmail.com\", \"phone\": \"070-5154-0390\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"한화생명\"}, \"country\": \"KR\", \"program\": \"63빌딩 계단 오르기\", \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://www.ticketlink.co.kr/product/62816\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(305,'save-the-children-naju-2026','save-the-children-naju-2026','2026 세이브더칠드런 국제어린마라톤 나주','세이브더칠드런이 주최하는 국제 어린이 마라톤으로, 나주 빛가람호수공원에서 열리는 참여형 러닝 이벤트입니다. 아이들과 가족이 함께 달리며 아동 권리와 나눔의 가치를 실천할 수 있는 공익형 마라톤입니다.','마라톤',1500,'https://www.sc.or.kr/marathon/main.do','2026-05-23','2026-05-23','08:00:00',NULL,NULL,NULL,'전남','빛가람호수공원',NULL,35.0166620,126.7887960,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"marathon@sc.or.kr\", \"phone\": \"02-6900-4400\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"세이브더칠드런\"}, \"country\": \"KR\", \"program\": \"개회식, 스트레칭, 체험활동\", \"schedule\": null, \"souvenir\": \"완주메달, 스트링백\", \"registrationSite\": \"https://www.sc.or.kr/marathon/main.do\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(306,'dallyeoyongin-2026-run-festa','dallyeoyongin-2026-run-festa','달려용,인 2026 RUN FESTA','용인에서 펼쳐지는 ‘달려용,인 RUN FESTA’는 달리기와 지역의 매력을 함께 즐길 수 있는 특별한 러닝 축제입니다. 경안천로 일대를 따라 5K와 10K 코스로 구성되어 초보 러너부터 누구나 부담 없이 참여할 수 있으며, 먹거리와 다양한 현장 프로그램까지 어우러져 하루를 더욱 풍성하게 만들어줍니다.','마라톤',2000,'https://yonginrunfesta.com','2026-05-23','2026-05-23','08:30:00',NULL,NULL,NULL,'경기','용인종합운동장',NULL,37.2386110,127.2126080,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"yonginrunfesta@gmail.com\", \"phone\": \"010-4623-0845\", \"manager\": null, \"sponsor\": null, \"instagram\": \"yongin_runfesta\", \"organizer\": \"한국외국어대학교 글로벌스포츠산업학부\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"아이스크림 키드, 러닝 가방, 기록칩, 배번표, 완주메달, 약콩크래커, 슈가로로 이온 플러스, 몬스터 음료\", \"registrationSite\": \"https://yonginrunfesta.com\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(307,'the-fast-run-2026','the-fast-run-2026','2026 분노의 질주런','영화 ‘분노의 질주’ 25주년을 기념해 용인 스피드웨이에서 열리는 테마형 러닝 이벤트로, 실제 서킷을 달리며 스피드 감성을 체험할 수 있는 이색 마라톤입니다. 러닝뿐 아니라 공연, 차량 전시, 드래그 레이스 등 다양한 체험 프로그램이 결합된 페스티벌형 러닝입니다.','마라톤',NULL,'https://thefast.co.kr/','2026-05-23','2026-05-23','08:00:00','09:00:00',NULL,NULL,'경기','에버랜드 스피드웨이',NULL,37.2962560,127.2073070,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"thefast@bloomora.kr\", \"phone\": \"031-778-6955\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"분노의 질주런 운영사무국\"}, \"country\": \"KR\", \"program\": \"러닝(서킷), 라이브 공연, 차량 전시, 드래그 레이스, 짐카나 체험\", \"schedule\": null, \"souvenir\": \"완주 메달, 참가 키트 제공\", \"registrationSite\": \"https://thefast.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(308,'2026-anyangcheon-rose-festival-marathon','2026-anyangcheon-rose-festival-marathon','2026 안양천 장미꽃 축제 마라톤','안양천을 따라 만개한 장미꽃 길을 달리며 봄의 정취를 온전히 느낄 수 있는 이색 마라톤 대회입니다. 장미꽃 축제와 함께 열려 화사한 풍경 속에서 러닝을 즐길 수 있으며, 가족·연인과 함께 걷고 달리기 좋은 코스로 구성되어 누구나 부담 없이 참여할 수 있는 힐링형 러닝 이벤트입니다.','마라톤',NULL,'https://roserun.kr','2026-05-23','2026-05-23','08:00:00',NULL,NULL,NULL,'서울','신정교하부육상트랙구장',NULL,37.5213650,126.8813660,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"02-2636-7775\", \"manager\": \"대한생활체육연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"대한생활체육연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념티셔츠, 기념메달, 완주간식\", \"registrationSite\": \"https://roserun.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(309,'burning-run-2026','burning-run-2026','버닝런 2026','여의도 한강공원 물빛무대에서 열리는 도심형 러닝 이벤트로, 한강의 풍경을 따라 달리며 기록과 축제를 함께 즐길 수 있는 서울 대표 러닝 페스티벌입니다.','마라톤',5000,'http://www.burningrun.co.kr/','2026-05-25','2026-05-25','08:30:00',NULL,NULL,NULL,'서울','여의도 한강공원 물빛무대','서울특별시 영등포구 여의동로 330',37.5324660,126.9285140,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"dmzrally@gmail.com\", \"phone\": \"070-7706-1011\", \"manager\": \"런앤런\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"비즈한국\"}, \"country\": \"KR\", \"program\": \"개회식, 애프터파티, 시상식, 이벤트 부스 운영\", \"schedule\": null, \"souvenir\": \"러닝조끼, 러닝양말, 배번호, 완주메달, 기록칩(7km·10km), 간식 및 음료\", \"registrationSite\": \"http://www.burningrun.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(310,'just-run10-daegu-2026','just-run10-daegu-2026','2026 JUST RUN10 대구','대구 도심에서 펼쳐지는 JUST RUN10 시리즈 러닝 대회로, 10km 중심의 기록형 레이스를 즐길 수 있는 이벤트입니다. 비교적 평탄한 코스로 빠른 기록을 노릴 수 있으며, 초보자부터 숙련 러너까지 모두 참여 가능한 스피드형 마라톤입니다.','마라톤',NULL,'https://runten.co.kr/competitions/6b5ee82e-d28d-4a58-a51d-997087ddd8c3','2026-05-30','2026-05-30','08:00:00',NULL,NULL,NULL,'대구','노원체육공원축구장',NULL,35.9006650,128.5647520,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"runningbreaker@naver.com\", \"phone\": \"042-710-2058\", \"manager\": \"전국러닝협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"러닝브레이커\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"티셔츠, 완주메달, 배번호, 기록칩, 간식\", \"registrationSite\": \"https://runten.co.kr/competitions/6b5ee82e-d28d-4a58-a51d-997087ddd8c3\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(311,'busan-night-run-2026','busan-night-run-2026','2026 야반도주 in Busan','부산 북항의 야경을 따라 달리는 야간 러닝 이벤트로, 밤의 분위기 속에서 특별한 러닝 경험을 제공하는 나이트 레이스입니다.','마라톤',3000,'https://nightrun.busan.com/','2026-05-30','2026-05-30','19:30:00',NULL,NULL,NULL,'부산','북항친수공원',NULL,35.1153550,129.0469940,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"busannightrun@gmail.com\", \"phone\": \"031-821-9949\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"부산일보\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"배번호, 기록칩, 완주메달, 티셔츠, 양말, 야광 팔찌 등\", \"registrationSite\": \"https://nightrun.busan.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(312,'the-race-gwangju-10k-2026','the-race-gwangju-10k-2026','2026 더 레이스 광주 10K','전국 시리즈 러닝 이벤트 ‘THE RACE’의 광주 대회로, 광주월드컵경기장을 중심으로 진행되는 10km 단일 코스 러닝입니다. 선착순 5,000명이 참여하는 대규모 러닝 이벤트로, 건강한 러닝 문화를 목표로 하는 광주 대표 러닝 콘텐츠입니다.','마라톤',5000,'https://gwangju.therace.co.kr/','2026-05-30','2026-05-30','08:00:00',NULL,NULL,NULL,'광주','광주월드컵경기장',NULL,35.1338710,126.8750480,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"spomax_marathon@naver.com\", \"phone\": \"070-7727-1755\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"헤럴드경제, 스포맥스코리아\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념 티셔츠\", \"registrationSite\": \"https://gwangju.therace.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(313,'gangnam-half-race-2026','gangnam-half-race-2026','강남 하프 레이스 2026','강남 하프 레이스는 서울 강남 일대를 중심으로 도심 속 러닝을 즐길 수 있는 마라톤 대회로, 하프코스를 포함해 다양한 거리로 구성되어 많은 러너들이 참여하는 인기 행사입니다. 도심의 활기찬 분위기와 함께 달릴 수 있으며, 초보자부터 기록을 목표로 하는 러너까지 폭넓게 참여할 수 있도록 운영됩니다.','마라톤',2000,'https://gangnam-marathon.com','2026-05-30','2026-05-30','07:30:00','03:00:00',NULL,NULL,'서울','대치유수지체육공원',NULL,37.5044980,127.0680720,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"p474900@gmail.com\", \"phone\": \"010-6364-4749\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"강남구, 강남레이스 조직위원회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"싱글렛, 양말, 완주메달, 배번호\", \"registrationSite\": \"https://gangnam-marathon.com\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(314,'earth-run-marathon-2026','earth-run-marathon-2026','2026 지구런 : 더 아시안 하이웨이','환경 보호의 의미를 담아 진행되는 참여형 마라톤으로, 달리기를 통해 지구를 생각하는 특별한 경험을 제공합니다. 친환경 캠페인과 함께 운영되며, 참가자들은 러닝을 통해 탄소 절감과 환경 의식을 실천할 수 있습니다. 누구나 부담 없이 참여할 수 있는 코스로 구성된 의미 있는 러닝 이벤트입니다.','마라톤',NULL,'https://earthrun.kr/','2026-05-30','2026-05-30','08:00:00',NULL,NULL,NULL,'서울','여의도공원 문화의마당',NULL,37.5247970,126.9208510,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"earth_run@naver.com\", \"phone\": \"070-7954-8393\", \"manager\": \"피스런\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"피스런\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 배번호표, 밴드, 다운핏, 콜라겐, 에너지젤, 티셔츠\", \"registrationSite\": \"https://earthrun.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(315,'2026-jeju-bbangbbang-run','2026-jeju-bbangbbang-run','2026 제주 김녕 빵빵런','제주의 아름다운 자연을 배경으로 펼쳐지는 이색 러닝 이벤트로, 지역 베이커리와 함께하는 먹거리 콘셉트가 더해진 체험형 러닝 대회입니다. 비교적 짧은 거리로 구성되어 러닝 초보자도 부담 없이 참여할 수 있으며, 달리기와 함께 제주만의 여유로운 분위기와 다양한 먹거리를 즐길 수 있는 축제형 러닝입니다.','마라톤',NULL,'https://jejubbangrun.com','2026-05-30','2026-05-30','08:00:00','12:00:00',NULL,NULL,'제주','구좌체육공원',NULL,33.5564850,126.7624900,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"1986프로덕션 · 구좌마을여행사협동조합\", \"sponsor\": null, \"instagram\": \"bbangbbangrun\", \"organizer\": \"1986프로덕션\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://jejubbangrun.com\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(316,'yeomyung-international-marathon-18th','yeomyung-international-marathon-18th','제18회 여명국제 마라톤','제18회를 맞이한 여명국제마라톤은 새벽의 상쾌한 공기 속에서 출발하는 대표 러닝 대회로, 도심과 자연을 아우르는 코스를 따라 달리며 건강과 도전의 가치를 함께 느낄 수 있는 행사입니다. 다양한 거리 구성으로 초보 러너부터 숙련자까지 모두가 참여할 수 있으며, 활기찬 분위기 속에서 특별한 러닝 경험을 제공합니다.','마라톤',NULL,'https://www.dawnmarathon.com','2026-05-30','2026-05-30','09:00:00',NULL,NULL,NULL,'서울','뚝섬한강공원 수변무대',NULL,37.5297850,127.0684810,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"runct@naver.com\", \"phone\": \"02-3210-1666\", \"manager\": \"스포테인\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"여명국제마라톤조직위\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://www.dawnmarathon.com\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(317,'hanbat-run-and-walk-2026','hanbat-run-and-walk-2026','제2회 한밭 런앤워크','시민과 전 세대가 함께 걷고 달리며 건강한 지역 문화를 만들고 선한 영향력을 확산하는 공익 스포츠 페스티벌입니다.','마라톤',3500,'https://www.hrun.co.kr/','2026-05-30','2026-05-30','07:30:00','03:00:00',NULL,NULL,'대전','대전엑스포 시민광장',NULL,36.3684600,127.3880270,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"레거시바통\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"사단법인 등불\"}, \"country\": \"KR\", \"program\": \"걷기 및 러닝을 통한 공익 스포츠 페스티벌\", \"schedule\": null, \"souvenir\": \"완주메달, 기념티셔츠, 스포츠양말, 무릎보호대, 배번표, 기록칩, 완주간식\", \"registrationSite\": \"https://www.hrun.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(318,'geoje-100k-2026','geoje-100k-2026','제13회 거제 100K','거제 파노라마케이블카와 거제 지맥 일원에서 펼쳐지는 국내 정통 트레일러닝 대회로, 산과 바다를 아우르는 거제의 대표 장거리 트레일 레이스입니다.','트레일러닝',1500,'https://geoje100.creatorlink.net/','2026-05-30','2026-05-30','04:00:00',NULL,NULL,NULL,'경남','거제 파노라마 케이블카','경상남도 거제시 동부면 거제중앙로 288',34.7845010,128.6336830,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"jj700430@naver.com\", \"phone\": \"010-6449-5073\", \"manager\": \"BLUETRAIL\", \"sponsor\": null, \"instagram\": \"geoje100k\", \"organizer\": \"BLUETRAIL\"}, \"country\": \"KR\", \"program\": \"트레일러닝 레이스\", \"schedule\": null, \"souvenir\": \"배번호, 기념품, 완주 메달\", \"registrationSite\": \"https://geoje100.creatorlink.net/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(319,'gwangju-university-vertical-marathon-2026','gwangju-university-vertical-marathon-2026','제1회 광주대학교 수직마라톤','광주대학교 캠퍼스에서 열리는 광주 최초의 수직 마라톤 대회로, 2.1km 러닝과 호심관 21층 412계단을 완주하는 이색 러닝 이벤트입니다.','마라톤',1000,'https://forms.gle/UBq49fLuxJsKtCPX7','2026-05-30','2026-05-30','08:30:00',NULL,NULL,NULL,'광주','광주대학교','광주광역시 남구 효덕로 277',35.1076740,126.8956260,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"HARANG 너랑나랑하랑, 청뜰, 마라톤세상, 광주남구자원봉사센터\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"광주대학교\"}, \"country\": \"KR\", \"program\": \"2.1km 캠퍼스 러닝, 21층 계단 오르기, 개회식, 시상식\", \"schedule\": null, \"souvenir\": \"배번호, 완주메달, 러닝베스트\", \"registrationSite\": \"https://forms.gle/UBq49fLuxJsKtCPX7\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(320,'samsam-trailrun-2026','samsam-trailrun-2026','2026 삼삼 트레일런','의정부 예총광장에서 출발해 의정부 둘레길 33km를 달리는 도심형 트레일 러닝 대회로, 가족·친구·동료와 함께 자연과 도심을 동시에 경험할 수 있는 특별한 장거리 트레일 이벤트입니다.','트레일러닝',NULL,'https://samsamis.com/47','2026-05-30','2026-05-30','08:00:00',NULL,NULL,NULL,'경기','의정부 예총광장','경기도 의정부시 의정부동 예총광장',37.7401180,127.0367420,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"samsamis@naver.com\", \"phone\": \"010-2116-0148\", \"manager\": \"삼삼이즈\", \"sponsor\": null, \"instagram\": \"samsam.is\", \"organizer\": \"삼삼이즈\"}, \"country\": \"KR\", \"program\": \"33km 트레일런, 의정부 둘레길 코스, 완주 이벤트 및 커뮤니티 프로그램\", \"schedule\": null, \"souvenir\": \"배번호, 기념품, 완주 메달\", \"registrationSite\": \"https://samsamis.com/47\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(321,'run-for-islands','run-for-islands','2026 런포 아일랜드','아름다운 섬의 자연과 지역 문화를 함께 경험할 수 있도록 기획된 특별한 아일랜드 러닝 이벤트로, 참가자들은 단순한 기록 경쟁을 넘어 여행과 모험이 어우러진 색다른 러닝의 즐거움을 만날 수 있습니다. 바다와 해안, 섬 고유의 풍경 속에서 달리며 자연과 하나 되는 특별한 레이스 경험을 제공합니다.','마라톤',NULL,'https://runforislands.com/','2026-05-30','2026-05-30','10:30:00',NULL,NULL,NULL,'전남','여산 노인정 앞 공터','전라남도 여수시 화정면 여산길 45-1',34.6082890,127.5407200,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": null}, \"country\": \"KR\", \"program\": \"플리마켓, 포토존, 퀴즈 이벤트, 축하공연\", \"schedule\": null, \"souvenir\": \"완주메달, 더스트 백팩, 여수세계섬 박람회 티켓, 쫀득이, 선 스틱\", \"registrationSite\": \"https://runforislands.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(322,'4th-bamseom-marathon','4th-bamseom-marathon','제4회 밤섬 마라톤','한강과 도심 풍경이 어우러진 밤섬 일대를 달리는 도심형 마라톤으로, 자연과 도시가 공존하는 코스를 경험할 수 있는 러닝 이벤트입니다. 단순한 기록 경쟁을 넘어 건강과 환경을 생각하는 취지를 담고 있으며, 다양한 종목과 누구나 참여 가능한 구성으로 초보자부터 러너까지 함께 즐길 수 있는 대회입니다.','마라톤',3000,'http://bamseom.com','2026-05-31','2026-05-31','07:30:00',NULL,NULL,NULL,'서울','여의도공원 문화의마당',NULL,37.5248050,126.9204330,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"02-569-5551\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"대한생활체육연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념티셔츠 · 완주메달 · 기록증 · 빵과 음료수\", \"registrationSite\": \"http://bamseom.com\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(323,'whale-marathon-2026','whale-marathon-2026','2026 고래 마라톤','2026 고래 마라톤은 바다와 자연을 배경으로 펼쳐지는 이색 러닝 이벤트로, 고래의 도시 이미지를 담아 특별한 러닝 경험을 제공합니다. 해안선을 따라 달리는 코스에서 시원한 바다 풍경을 즐기며 기록 도전과 힐링을 동시에 느낄 수 있는 대회로, 가족과 친구 모두가 함께 즐길 수 있는 축제형 마라톤입니다.','마라톤',3000,'https://modern-infinity-9e6.notion.site/2026-317918810cc2809f8ca2d834ac9b549f','2026-05-31','2026-05-31','08:00:00',NULL,NULL,NULL,'울산','태화강둔치',NULL,35.5514390,129.2869250,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"010-9360-0113\", \"manager\": \"울산광역시 남구육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"울산광역시 남구육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념 티셔츠, 완주메달, 기록칩\", \"registrationSite\": \"https://modern-infinity-9e6.notion.site/2026-317918810cc2809f8ca2d834ac9b549f\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(324,'namhae-250k-run-to-sea-2026','namhae-250k-run-to-sea-2026','2026 남해 250K - RUN TO SEA','2026 NAMHAE 250K – RUN TO SEA는 남해의 해안선을 따라 달리는 초장거리 울트라 트레일 러닝 대회로, 자연과 바다를 동시에 경험할 수 있는 도전형 이벤트입니다. 250km 코스를 중심으로 극한의 체력과 정신력을 요구하며, 국내외 울트라 러너들이 참여하는 대표 장거리 트레일 러닝 대회입니다.','트레일러닝',NULL,'https://www.namhae250k.com/','2026-06-06','2026-06-06','08:00:00',NULL,NULL,NULL,'경남','송정솔바람해변',NULL,34.7220990,128.0239840,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"namhae250k@gmail.com\", \"phone\": \"070-7755-5532\", \"manager\": \"팜프라\", \"sponsor\": null, \"instagram\": \"namhae250k\", \"organizer\": \"팜프라\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 레이스팩\", \"registrationSite\": \"https://www.namhae250k.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(325,'28-yangpyeong-lee-bong-ju-marathon-namhangang-marathon','28-yangpyeong-lee-bong-ju-marathon-namhangang-marathon','제28회 양평 이봉주 마라톤대회','양평강상체육공원을 출발점으로 남한강 일원의 자연 풍경을 달릴 수 있는 지역 대표 마라톤 대회입니다. 하프, 10km, 커플런, 4km 등 다양한 부문으로 운영되며 가족 단위 참가자도 함께 즐길 수 있는 대회입니다.','마라톤',4000,'https://www.hangangmarathon.net','2026-06-06','2026-06-06','08:00:00',NULL,NULL,NULL,'경기','강상체육공원',NULL,37.4980150,127.4133960,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"road42195@naver.com\", \"phone\": \"1600-3962\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": null}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://www.hangangmarathon.net\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(326,'2026-blue-sky-run','2026-blue-sky-run','2026 푸른하늘런','상암 월드컵공원 평화광장에서 열리는 도심 러닝 이벤트로, 푸른 하늘 아래 함께 달리며 건강한 스포츠 문화를 즐길 수 있는 마라톤 대회입니다. 5km, 10km, 하프 코스로 운영되어 초보자부터 러닝 경험자까지 폭넓게 참여할 수 있습니다.','마라톤',NULL,'https://blueskyrun.kr/?utm_source=marathongo&utm_medium=referral','2026-06-06','2026-06-06','08:00:00',NULL,NULL,NULL,'서울','상암 월드컵공원 평화광장',NULL,37.5652540,126.8962370,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"run@blueskyrun.kr\", \"phone\": \"02-2606-8187\", \"manager\": \"(사)대한이에스지협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"(사)대한이에스지협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://blueskyrun.kr/?utm_source=marathongo&utm_medium=referral\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(327,'2026-chuncheon-bomnae-marathon','2026-chuncheon-bomnae-marathon','2026 춘천봄내 마라톤대회','춘천 호반광장을 중심으로 열리는 대표 봄 마라톤으로, 아름다운 호수와 도심 풍경을 함께 즐길 수 있는 코스가 특징입니다. 대면·비대면 방식으로 운영되어 누구나 참여 가능한 지역 대표 러닝 이벤트입니다.','마라톤',5000,'https://ccpmarathon.kr/math/index.php','2026-06-06','2026-06-06','08:30:00',NULL,NULL,NULL,'강원','춘천시청',NULL,37.8817070,127.7300950,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"ccpmarathon@daum.net\", \"phone\": \"033-260-9351\", \"manager\": \"강원도민일보, 춘천시육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"강원도민일보\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 티셔츠, 완주증, 기념품\", \"registrationSite\": \"https://ccpmarathon.kr/math/index.php\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(328,'hallasan-100-trail-run-2026','hallasan-100-trail-run-2026','2026 한라산 100 트레일런','제주의 상징 한라산을 배경으로 펼쳐지는 장거리 트레일 러닝 대회로, 오름과 숲길, 거친 산악 지형을 넘나드는 코스를 통해 극한의 도전과 자연의 웅장함을 동시에 경험할 수 있습니다. 참가자들은 자신의 한계를 시험하며 제주 자연 속에서 진정한 트레일 러닝의 매력을 느낄 수 있는 하드코어 러닝 이벤트입니다.','트레일러닝',NULL,'https://ktra.kr/69','2026-06-06','2026-06-06','05:00:00','15:00:00',NULL,NULL,'제주','돈내코 캠핑장','제주 서귀포시 상효동 1460',33.3019800,126.5837960,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": \"ktra.kr\", \"organizer\": \"대한트레일러닝협회, 중국록키스포츠\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 완주자켓, 티셔츠, 에너지젤\", \"registrationSite\": \"https://ktra.kr/69\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(329,'citygas-trail-on-run-gangwon-2026','citygas-trail-on-run-gangwon-2026','2026 도시가스 트레일 온 런 강원','2026 도시가스 트레일 온 런 강원은 강원도 강릉 경포호수광장에서 열리는 트레일 러닝 대회로, 2026년 6월 6일 개최됩니다. 24K, 12K 트레일 코스와 4.4K 걷기 코스로 구성되어 초보자부터 트레일 러너까지 모두 참여할 수 있으며, 자연 속에서 달리는 경험 중심 러닝을 즐길 수 있는 것이 특징입니다.','트레일러닝',NULL,'https://citygasonrun.com/','2026-06-06','2026-06-06','09:00:00',NULL,NULL,NULL,'강원','경포호수광장',NULL,37.7980800,128.9086560,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"02-3012-0187\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"한국도시가스협회, 동아일보\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://citygasonrun.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(330,'baeksansu-simsim-run-2026','baeksansu-simsim-run-2026','2026 백산수 심심런','일상 속 ‘심심함’을 재미로 바꾸는 이색 러닝 이벤트, 백산수 심심런! 물과 함께하는 가벼운 러닝을 콘셉트로 누구나 부담 없이 참여할 수 있는 체험형 러닝 행사입니다. 다양한 이벤트와 포토존, 브랜드 체험까지 더해져 친구·연인·가족과 함께 즐기기 좋은 축제형 러닝으로 특별한 하루를 만들어보세요.','마라톤',NULL,'https://simsimrun.com/','2026-06-06','2026-06-06','08:00:00',NULL,NULL,NULL,'서울','여의도한강공원 물빛무대',NULL,37.5323330,126.9284850,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"bigwalk\", \"sponsor\": null, \"instagram\": \"soaamhope\", \"organizer\": \"한국백혈병소아암협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"티셔츠, 배번호, 기록칩, 완주메달, 백산수, 농심 파워오투, 농심 누룽지 팝, 아이브 마스크팩\", \"registrationSite\": \"https://simsimrun.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(331,'infinite-challenge-run-with-coupangplay-2026','infinite-challenge-run-with-coupangplay-2026','2026 무한도전 Run with 쿠팡플레이','서울 상암 문화비축기지에서 열리는 이색 러닝 이벤트로, 예능 ‘무한도전’ 콘셉트를 결합한 체험형 마라톤입니다. 10km 코스로 진행되며 참가자들은 ‘경찰과 도둑’ 팀으로 나뉘어 도심 추격전을 펼치는 것이 특징입니다. 단순한 기록 경쟁을 넘어 엔터테인먼트 요소가 결합된 참여형 러닝 축제입니다.','마라톤',NULL,'https://www.coupangplay.com/promotion/2026MudorunSeoul/','2026-06-07','2026-06-07','07:00:00',NULL,NULL,NULL,'서울','문화비축기지',NULL,37.5707800,126.8942270,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"playrepresent@coupang.com\", \"phone\": \"1600–9800\", \"manager\": \"쿠팡플레이\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"쿠팡플레이\"}, \"country\": \"KR\", \"program\": \"박명수, 정준하, 하하 출연\", \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"https://www.coupangplay.com/promotion/2026MudorunSeoul/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(332,'2026-im-bank-korea-open-marathon','2026-im-bank-korea-open-marathon','2026 iM뱅크 코리아오픈 마라톤','여의도공원 문화의마당에서 열리는 도심형 마라톤으로, 접근성이 뛰어나고 평탄한 코스를 통해 초보자부터 기록 도전 러너까지 모두 참여하기 좋은 대회입니다.','마라톤',8000,'https://www.imrun.kr/marathon/code/8046/index.php','2026-06-07','2026-06-07','07:30:00',NULL,NULL,NULL,'서울','여의도공원 문화의마당',NULL,37.5248310,126.9210120,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"emara@hanmail.net\", \"phone\": \"1566-1936\", \"manager\": \"런코리아\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"im뱅크, 런코리아\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 프로스펙스 러닝 경량 하네스\", \"registrationSite\": \"https://www.imrun.kr/marathon/code/8046/index.php\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(333,'30th-jeju-international-tourism-marathon','30th-jeju-international-tourism-marathon','제30회 제주 국제 관광 마라톤축제','제주 해안 절경을 따라 달리는 국내 대표 관광형 마라톤으로, 성산·구좌 일대에서 펼쳐지는 제주 특유의 자연 풍경을 즐길 수 있는 대회입니다. 풀·하프·10km 코스를 통해 관광과 러닝을 동시에 경험할 수 있는 국제 마라톤 축제입니다.','마라톤',15000,'https://jejumarathon.com/','2026-06-07','2026-06-07','07:30:00',NULL,NULL,NULL,'제주','일출고성운동장',NULL,33.4496490,126.9114040,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"jejumarathon@jta.or.kr\", \"phone\": \"064-741-8739\", \"manager\": \"제주특별자치도관광협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"제주특별자치도\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://jejumarathon.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(334,'2026-mind-marathon','2026-mind-marathon','2026 마인드 마라톤','아동·청소년의 마음건강을 응원하는 기부형 마라톤으로, 서울 도심에서 약 1만 명이 함께 달리는 시민 참여형 캠페인입니다. 하프·10K·5K 코스로 구성되며 참가비 전액이 관련 NGO에 기부되는 의미 있는 대회입니다. 기록 경쟁보다 공감과 나눔의 가치를 중시하며 가족과 친구가 함께 참여하기 좋은 러닝 이벤트입니다.','마라톤',10000,'https://runable.me','2026-06-07','2026-06-07','07:30:00',NULL,NULL,NULL,'서울','서울광장',NULL,37.5657970,126.9780350,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"러너블\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념 티셔츠, 비타500\", \"registrationSite\": \"https://runable.me\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(335,'the-race-daegu-10k-2026','the-race-daegu-10k-2026','2026 더 레이스 대구 10K','대구 도심에서 펼쳐지는 10km 러닝 이벤트로, 기록 도전에 적합한 비교적 평탄한 코스가 특징인 대회입니다. 스피드한 레이스를 즐기고 싶은 러너들에게 적합하며, 도심 풍경 속에서 짜임새 있는 코스를 따라 달릴 수 있는 참여형 마라톤입니다.','마라톤',5000,'https://daegu.therace.co.kr','2026-06-07','2026-06-07','08:00:00',NULL,NULL,NULL,'대구','미정',NULL,NULL,NULL,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"스포맥스코리아\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"해럴드경제\"}, \"country\": \"KR\", \"program\": \"포토존 운영, 개회식, 스트레칭, 시상식\", \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://daegu.therace.co.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(336,'mediterranean-village-light-run-2026','mediterranean-village-light-run-2026','2026 지중해마을 라이트런','2026 지중해마을 라이트런은 아산 지중해마을 일원에서 열리는 야간 러닝 이벤트로, 빛과 음악이 어우러진 특별한 분위기 속에서 달릴 수 있는 이색 마라톤입니다. 도심 속 유럽풍 거리와 조명이 만들어내는 색다른 코스를 경험하며, 누구나 부담 없이 참여할 수 있는 러닝 행사입니다.','마라톤',700,'https://bluecrystalmarathon.imweb.me/','2026-06-13','2026-06-13','20:00:00','22:00:00','2026-05-10',NULL,'충남','지중해마을',NULL,36.7971830,127.0614740,'{\"memo\": \"부대행사 : 먹거리 존 운영, 타투 스티커 부스, 야광 페이스 페인팅, 화분 꾸미기&미니 꽃 심기, 나만의 야광 화관&LED 네온 팔찌 만들기\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"doc333@naver.com\", \"phone\": \"010-4985-5878\", \"manager\": \"지중해마을상가번영회, 지중해마을회, 구공스테이\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"지중해마을상가번영회, 지중해마을회, 구공스테이\"}, \"country\": \"KR\", \"program\": \"디제잉 파티\", \"schedule\": null, \"souvenir\": \"완주메달, 야광 물품, 트레이더 조 에코백\", \"registrationSite\": \"https://bluecrystalmarathon.imweb.me/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(337,'2026-seongnam-marathon','2026-seongnam-marathon','2026 성남마라톤','성남 탄천 일대를 따라 달리는 도심형 마라톤으로, 비교적 평탄한 코스와 쾌적한 러닝 환경이 특징인 대회입니다. 초보자부터 기록 도전 러너까지 모두 참가 가능한 대표 지역 마라톤입니다.','마라톤',6000,'https://ktra.kr/33','2026-06-13','2026-06-13','07:00:00',NULL,NULL,NULL,'경기','탄천종합운동장',NULL,37.4102710,127.1209350,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"(사)대한트레일러닝협회\", \"sponsor\": null, \"instagram\": \"ktra.kr\", \"organizer\": \"(사)대한트레일러닝협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 티셔츠, 완주증\", \"registrationSite\": \"https://ktra.kr/33\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(338,'harmony-marathon-12th','harmony-marathon-12th','제12회 어울림 마라톤','제12회 어울림 마라톤은 모두가 함께 달리며 소통과 화합의 가치를 나누는 생활체육 마라톤 대회입니다. 다양한 연령과 수준의 참가자가 부담 없이 참여할 수 있는 코스로 구성되어 있으며, 건강한 러닝과 함께 따뜻한 공동체의 의미를 느낄 수 있는 행사입니다.','마라톤',NULL,'https://www.sbsa.or.kr','2026-06-13','2026-06-13','08:00:00',NULL,NULL,NULL,'서울','평화의공원',NULL,37.5626460,126.8951750,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"kbu0011@kbuseoul.org\", \"phone\": \"02-780-0432\", \"manager\": \"서울시각장애인스포츠연맹, 실명퇴치본부, Daum, 데상트코리아, 주한독일상공회의소\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"서울특별시장애인체육회, 서울시각장애인스포츠연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://www.sbsa.or.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(339,'gangneung-okgye-heonhwa-ro-11k-run-2026','gangneung-okgye-heonhwa-ro-11k-run-2026','2026 강릉 옥계헌화로11K RUN','강릉 옥계 헌화로를 따라 펼쳐지는 해안 러닝 대회로, 동해의 푸른 바다와 절벽 풍경을 동시에 즐길 수 있는 코스가 특징입니다. 비교적 완만한 11K 구성으로 초보 러너부터 경험자까지 부담 없이 참여 가능하며, 자연과 함께 달리는 힐링형 러닝 이벤트입니다.','마라톤',NULL,'https://www.xn--11k-9o7l940cuub9v9gd5a.com/','2026-06-13','2026-06-13','08:30:00',NULL,NULL,NULL,'강릉','옥계해변',NULL,37.6297510,129.0496050,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"kadogn@naver.com\", \"phone\": \"033-651-0112\", \"manager\": \"강원도민일보\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"강원도민일보, 옥계면번영회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 프로 스펙스 마라톤 티셔츠\", \"registrationSite\": \"https://www.xn--11k-9o7l940cuub9v9gd5a.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(340,'just-run10-daejeon-2026','just-run10-daejeon-2026','2026 JUST RUN10 대전','2026 JUST RUN10 대전은 대전에서 열리는 10km 중심 러닝 이벤트로, 기록과 완주를 목표로 누구나 참여할 수 있는 생활체육 마라톤입니다. 비교적 부담 없는 거리 구성으로 초보 러너부터 숙련자까지 함께 즐길 수 있으며, 도심 코스를 따라 달리며 건강한 러닝 문화를 경험할 수 있는 대회입니다.','마라톤',3500,'https://runten.co.kr/competitions/9a3136da-306a-463f-9fe9-01a6af5a9dc3','2026-06-13','2026-06-13','08:00:00',NULL,NULL,NULL,'대전','대전엑스포 시민광장',NULL,36.3684420,127.3880790,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"runningbreaker@naver.com\", \"phone\": \"042-710-2058\", \"manager\": \"전국러닝협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"러닝브레이커\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념 티셔츠, 배번호, 기록칩, 각종 간식\", \"registrationSite\": \"https://runten.co.kr/competitions/9a3136da-306a-463f-9fe9-01a6af5a9dc3\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(341,'untangodo-skyrace-2026','untangodo-skyrace-2026','2026 운탄고도 스카이레이스','2026 운탄고도 스카이레이스는 대한민국 대표 고산지대인 운탄고도의 웅장한 능선과 자연을 배경으로 펼쳐지는 도전형 트레일 러닝 대회입니다. 참가자들은 하늘과 맞닿은 고원 지형을 따라 달리며 압도적인 풍경과 함께 자신의 한계를 시험하는 특별한 스카이 레이스를 경험할 수 있습니다.','트레일러닝',2200,'https://www.goodrunner.co.kr/race/info.html?id=97','2026-06-13','2026-06-14','10:00:00',NULL,NULL,NULL,'강원','하이원리조트','하이원 리조트 강원도 정선군 고한읍 하이원길 265-1',NULL,NULL,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"굿러너컴퍼니\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"굿러너컴퍼니\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://www.goodrunner.co.kr/race/info.html?id=97\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(342,'dc-super-hero-run','dc-super-hero-run','DC 슈퍼 히어로 런 서울(대회취소)','DC 슈퍼히어로 런 서울은 여의도공원 문화의마당에서 열리는 공익형 러닝 이벤트입니다. 시민과 사회 안전을 지키는 영웅들이 함께 달리며, 러닝을 통해 일상 속 정의와 공동체의 의미를 나누는 특별한 도심 러닝 캠페인입니다.','마라톤',7000,'https://gift.kakao.com/product/13590072?input_channel_id=2630','2026-06-13','2026-06-13','07:30:00',NULL,NULL,NULL,'서울','여의도공원 문화의마당',NULL,37.5248650,126.9204110,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"MBN\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://gift.kakao.com/product/13590072?input_channel_id=2630\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(343,'culture-run-2026','culture-run-2026','2026 문화마라톤 컬처런','문화와 러닝이 결합된 이색 스포츠 이벤트, 문화마라톤 컬처런! 다양한 연령층이 함께 참여할 수 있는 생활체육형 마라톤으로, 도심 속에서 즐기는 건강한 러닝과 문화 체험을 동시에 경험할 수 있는 행사입니다. 가족, 친구와 함께 즐기며 특별한 하루를 만들어보세요.','마라톤',5000,'https://culturerun.net','2026-06-13','2026-06-13','08:30:00',NULL,NULL,NULL,'인천','씨사이드파크',NULL,37.4830550,126.5694810,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"road42195@naver.com\", \"phone\": \"1600-3962\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": null}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기능성 상하의 세트, 배번호, 온라인 기록증, 완주 간식\", \"registrationSite\": \"https://culturerun.net\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(344,'salomon-jeju-oreum-trail-run-2026','salomon-jeju-oreum-trail-run-2026','2026 제주오름 트레일런','제주의 아름다운 오름과 자연을 배경으로 펼쳐지는 살로몬 트레일 러닝 대회로, 숲길과 능선을 따라 달리며 제주만의 특별한 풍경과 러닝의 짜릿함을 동시에 경험할 수 있는 이벤트입니다. 다양한 난이도의 코스와 감성적인 제주 자연이 어우러져 트레일 러너들에게 잊지 못할 도전과 추억을 선사합니다.','트레일러닝',NULL,'https://www.jejuoreumtrailrunning.com/','2026-06-13','2026-06-13',NULL,NULL,'2026-02-11',NULL,'제주','유채꽃 프라자','제주특별자치도 서귀포시 표선면 녹산로 464-65',33.3937970,126.7319060,'{\"memo\": \"무료 셔틀버스 운영\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": \"jeju_oreum_trailrun\", \"organizer\": null}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 살로몬 트레일 탱크, 완주 밥상, 다양한 간식\", \"registrationSite\": \"https://www.jejuoreumtrailrunning.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"12:00\"}'),
(345,'yeongdeok-beach-national-marathon-22nd','yeongdeok-beach-national-marathon-22nd','제22회 영덕해변 전국 마라톤대회','제22회 영덕해변 전국 마라톤대회는 경북 영덕 고래불해수욕장 일원에서 열리는 해안도로 마라톤으로, 탁 트인 동해 바다를 따라 달릴 수 있는 대표 해변 러닝 대회입니다. 하프, 10km, 5km 코스로 운영되며, 아름다운 해변 풍경과 함께 시원한 바닷바람을 느끼며 달릴 수 있는 것이 특징입니다.','마라톤',4000,'http://www.runmp.kr','2026-06-13','2026-06-13','14:30:00',NULL,NULL,NULL,'경북','고래불해수욕장',NULL,36.6016940,129.4117680,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"pwr2020@daum.net\", \"phone\": \"010-5944-2686\", \"manager\": \"영덕군육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"영덕군육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"http://www.runmp.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(346,'ulleungdo-national-marathon-21st','ulleungdo-national-marathon-21st','제21회 울릉도 전국 마라톤대회','제21회 울릉도 전국 마라톤대회는 경북 울릉도에서 열리는 전국 규모의 마라톤으로, 천혜의 자연경관을 배경으로 달릴 수 있는 특별한 대회입니다. 사동항 여객터미널을 중심으로 풀, 하프, 10km, 5km 코스로 운영되며, 아름다운 해안선을 따라 울릉도의 매력을 온몸으로 느낄 수 있는 러닝 이벤트입니다.','마라톤',NULL,'http://ulmarathon.co.kr','2026-06-13','2026-06-13','11:00:00',NULL,NULL,NULL,'경북','울릉예술문화체험장',NULL,37.4852290,130.9087020,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"km4219@hanmail.net\", \"phone\": \"1644-4219\", \"manager\": \"울릉도타리클럽, 한국마라톤TV\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"세계일보\"}, \"country\": \"KR\", \"program\": \"잔치국수 및 식사 대접\", \"schedule\": null, \"souvenir\": \"완주메달, 기능성 티셔츠, 배번호, 기록칩, 국수, 울릉도 특산품\", \"registrationSite\": \"http://ulmarathon.co.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(347,'2026-pohang-steel-marathon','2026-pohang-steel-marathon','2026 제10회 포항철강 마라톤대회','포항 영일대 해변과 해상누각을 따라 달리는 해안형 마라톤으로, 시원한 바다 풍경과 함께 달릴 수 있는 것이 특징인 대회입니다. 비교적 부담 없는 거리 구성으로 누구나 참가하기 좋은 지역 대표 러닝 이벤트입니다.','마라톤',10000,'http://phsteelrun.com/home/introduce/outline/pageView.ubs','2026-06-13','2026-06-13','09:00:00',NULL,NULL,NULL,'경북','포항수협송도활어회센터',NULL,36.0463320,129.3784720,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"1600-3949\", \"manager\": \"경북매일신문, 포항시육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"포항시\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 티셔츠, 완주증, 기념품\", \"registrationSite\": \"http://phsteelrun.com/home/introduce/outline/pageView.ubs\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(348,'daejeon-worldrun-marathon-festival-2026','daejeon-worldrun-marathon-festival-2026','2026 대전 월드런 마라톤 축제','대전 도심에서 펼쳐지는 월드런 마라톤 축제로, 다양한 거리 코스와 함께 누구나 즐길 수 있는 러닝 이벤트입니다. 기록 도전부터 가족 단위 참여까지 가능한 축제형 대회로, 활기찬 분위기 속에서 건강한 러닝 문화를 경험할 수 있습니다.','마라톤',3000,'https://mara1080.com/event/cc73d8d1-a3d1-410c-9246-5d2eb76dd95e','2026-06-14','2026-06-14','07:30:00',NULL,NULL,NULL,'대전','대전엑스포 시민광장',NULL,36.3684600,127.3880580,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"042-638-1080\", \"manager\": \"전국마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"전국마라톤협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"월드런 스카이 카본 마라톤화, 싱글렛, 완주 메달\", \"registrationSite\": \"https://mara1080.com/event/cc73d8d1-a3d1-410c-9246-5d2eb76dd95e\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(349,'incheon-mayors-cup-healthy-run-2026','incheon-mayors-cup-healthy-run-2026','제22회 인천광역시장기 건강달리기 대회','인천대공원 문화마당에서 열리는 10km 단일 코스 건강달리기 대회로, 선착순 700명이 참가하는 인천 지역 러닝 이벤트입니다.','마라톤',700,'https://healthyrun.co.kr/outline.php','2026-06-14','2026-06-14','08:00:00',NULL,NULL,NULL,'인천','인천대공원 문화마당','인천 남동구 무네미로 238',37.4607230,126.7526570,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"isang102@naver.com\", \"phone\": \"1866-1718\", \"manager\": \"인천광역시육상연맹, 이상커뮤니케이션즈\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"인천광역시육상연맹, 이상커뮤니케이션즈\"}, \"country\": \"KR\", \"program\": \"10km 단일 코스, 개회식, 시상식\", \"schedule\": null, \"souvenir\": \"기념품, 배번호, 완주메달, 온라인기록증, 기록칩\", \"registrationSite\": \"https://healthyrun.co.kr/outline.php\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(350,'gwangjin-athletics-championship-21st-2026','gwangjin-athletics-championship-21st-2026','제21회 광진구연맹회장배 육상대회','광진구 육상연맹이 주최하는 지역 생활체육 육상대회로, 러닝과 트랙 종목을 중심으로 다양한 연령층이 함께 참여하는 행사입니다. 기록 경쟁뿐 아니라 건강과 화합을 목표로 한 대회로, 초보자부터 동호인까지 누구나 부담 없이 참가할 수 있는 지역 대표 육상 이벤트입니다.','마라톤',600,'https://ksgaaf.co.kr/','2026-06-14','2026-06-14','08:30:00',NULL,NULL,NULL,'서울','중랑천 체육공원',NULL,37.6044180,127.0745890,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"02-457-0121\", \"manager\": \"광진구육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"광진구체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 포카리, 생수\", \"registrationSite\": \"https://ksgaaf.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(351,'gimhae-forest-trail-marathon-2026','gimhae-forest-trail-marathon-2026','2026 김해숲길 마라톤 대회','김해의 자연을 따라 달리는 김해숲길마라톤은 숲길과 산책로를 중심으로 구성된 힐링형 러닝 대회입니다. 도심을 벗어나 자연 속에서 상쾌한 공기와 함께 달릴 수 있으며, 트레일과 러닝의 매력을 동시에 경험할 수 있는 행사로 초보자부터 숙련자까지 모두가 즐길 수 있는 대회입니다.','마라톤',4000,'https://www.supgil.com/','2026-06-14','2026-06-14','08:30:00',NULL,NULL,NULL,'경남','김해종합운동장',NULL,35.2577140,128.8745130,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"aiky1794@naver.com\", \"phone\": \"055-762-1793\", \"manager\": \"김해시육상연맹, 김해시체육회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"김해시육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념품, 기록칩, 배번호, 완주메달\", \"registrationSite\": \"https://www.supgil.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(352,'wellmade-run-2026','wellmade-run-2026','2026 웰메이드 런','건강한 라이프스타일을 지향하는 러너들을 위한 참여형 러닝 이벤트로, 도심 속에서 부담 없이 즐길 수 있는 코스로 구성된 대회입니다. 기록 경쟁보다는 즐거움과 경험에 초점을 맞춰 누구나 편하게 참여할 수 있으며, 다양한 프로그램과 함께 러닝의 가치를 공유하는 라이프스타일 러닝 페스티벌입니다.','마라톤',2000,'https://wellmaderun.com/','2026-06-20','2026-06-20','08:00:00',NULL,NULL,NULL,'경기','남양주한강공원 삼패지구','남양주시 고산로 254-2',37.5915870,127.1983570,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"010-8017-1833\", \"manager\": \"유러닝페스타운영위원회\", \"sponsor\": null, \"instagram\": \"urfesta.official\", \"organizer\": \"유러닝페스타운영위원회\"}, \"country\": \"KR\", \"program\": \"김보건, 허드슨, 박유진, 이병도 참석\", \"schedule\": null, \"souvenir\": \"완주메달, 기능성 티셔츠, 수건, 에너지젤, 양말, 간식\", \"registrationSite\": \"https://wellmaderun.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(353,'healing-barebody-marathon-2026','healing-barebody-marathon-2026','2026 힐링 알몸 마라톤 대회','자연과 교감하며 자유로운 분위기 속에서 달리는 이색 러닝 이벤트로, 간소한 복장으로 참가해 색다른 경험을 즐길 수 있는 힐링형 마라톤입니다. 기록 경쟁보다는 체험과 즐거움에 초점을 맞춘 행사로, 참가자들에게 색다른 추억을 선사하는 특별한 러닝 대회입니다.','마라톤',700,'https://mara1080.com/event/cfa1bea4-b545-4df9-8ae1-5ce280ca0e3d','2026-06-20','2026-06-20','22:50:00',NULL,NULL,NULL,'충북','충청북도 보은군 속리산면 갈목리 산19-6',NULL,36.4991820,127.7908640,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"02-638-1080\", \"manager\": \"보은마라톤클럽\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"전국마라톤협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 유황크림 핫 쿨 세트, 양말, 기록증\", \"registrationSite\": \"https://mara1080.com/event/cfa1bea4-b545-4df9-8ae1-5ce280ca0e3d\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(354,'global-6k-marathon-seoul-2026','global-6k-marathon-seoul-2026','2026 글로벌 6K 마라톤 서울','서울 도심에서 열리는 글로벌 6K 마라톤으로, 비교적 짧은 거리로 누구나 부담 없이 참여할 수 있는 러닝 이벤트입니다. 외국인과 내국인이 함께 어우러지는 국제형 대회로, 건강과 즐거움을 동시에 느낄 수 있는 도심 러닝 경험을 제공합니다.','마라톤',5000,'https://global6kforwater.com/','2026-06-20','2026-06-20','08:00:00',NULL,NULL,NULL,'서울','평화의공원 평화광장',NULL,37.5623780,126.8951500,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"global6k@worldvision.or.kr\", \"phone\": \"070-4154-2561\", \"manager\": \"월드비전\", \"sponsor\": null, \"instagram\": \"global6k_korea\", \"organizer\": \"월드비전\"}, \"country\": \"KR\", \"program\": \"개회식, 레이스, 쿨다운, 공연, 체험부스운영\", \"schedule\": null, \"souvenir\": \"완주메달, 티셔츠, 배번호, 파워에이드, 생수, 간식, 에너지젤\", \"registrationSite\": \"https://global6kforwater.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(355,'hope-seoul-marathon-2nd-2026','hope-seoul-marathon-2nd-2026','제2회 희망 서울 마라톤','서울에서 열리는 희망 메시지를 담은 러닝 이벤트로, 시민들이 함께 달리며 건강과 나눔의 가치를 실천하는 마라톤 대회입니다. 다양한 거리 구성으로 초보자부터 러너까지 누구나 참여 가능하며, 도심 속에서 의미 있는 시간을 보낼 수 있는 참여형 러닝 행사입니다.','마라톤',NULL,'https://hoperun.kr','2026-06-20','2026-06-20','08:00:00',NULL,NULL,NULL,'서울','여의도공원 문화의마당',NULL,37.5248390,126.9204330,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"hope@hoperun.kr\", \"phone\": \"02-888-8875\", \"manager\": \"대한민국 육군학사장교 강남지구회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"대한민국 육군학사장교 강남지구회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념 티셔츠, 기록증, 빵과 음료수\", \"registrationSite\": \"https://hoperun.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(356,'ice-bucket-challenge-run-seoul-2026','ice-bucket-challenge-run-seoul-2026','2026 아이스버킷 챌린지 RUN in Seoul','루게릭병 환우와 가족을 응원하기 위한 승일희망재단의 기부 러닝 캠페인으로, 참가자들이 함께 달리고 아이스버킷 챌린지에 참여하는 의미 있는 러닝 이벤트입니다.','마라톤',2500,'https://withice.or.kr/shop_view?idx=162','2026-06-20','2026-06-20','08:30:00',NULL,NULL,NULL,'서울','반포한강시민공원 달빛광장',NULL,37.5119280,126.9974660,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"02-3453-6865\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"승일희망재단\"}, \"country\": \"KR\", \"program\": \"오프닝 콘서트, 아이스버킷 챌린지\", \"schedule\": null, \"souvenir\": \"정품 티셔츠, 파워에이드, 바스 탈취제, 생수, 기념 팔찌, 비닐백팩\", \"registrationSite\": \"https://withice.or.kr/shop_view?idx=162\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(357,'chungju-marathon-25th-2026','chungju-marathon-25th-2026','제25회 충주마라톤대회','2026 제25회 충주마라톤대회는 충북 충주종합운동장에서 출발하는 지역 대표 마라톤 행사로, 2026년 6월 20일 개최됩니다. 하프, 10km, 5km 코스로 구성되어 다양한 수준의 러너들이 참여할 수 있으며, 선착순 모집으로 운영되는 전국 규모 러닝 대회입니다. 자연과 함께 달리는 코스와 함께 완주 메달 및 기념품이 제공됩니다.','마라톤',4000,'https://cjapplemarathon.com/','2026-06-20','2026-06-20','07:30:00',NULL,NULL,NULL,'충북','충주종합운동장',NULL,36.9584760,127.9158050,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"qhrch2229@naver.com\", \"phone\": \"043-851-7330\", \"manager\": \"충주시체육회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"충주시\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"충추지 키링, 스포츠 타월, 완주메달\", \"registrationSite\": \"https://cjapplemarathon.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(358,'true-happiness-marathon-2026','true-happiness-marathon-2026','2026 참행복 마라톤','참행복의 가치를 주제로 열리는 마라톤 대회로, 기록 경쟁보다는 함께 달리며 건강과 행복을 나누는 데 의미를 둔 러닝 이벤트입니다. 다양한 거리 구성으로 누구나 참여 가능하며, 가족·친구와 함께 즐기는 따뜻한 분위기의 참여형 마라톤입니다.','마라톤',NULL,'https://realhappyrun.kr','2026-06-21','2026-06-21','08:00:00',NULL,NULL,NULL,'서울','평화의공원 평화광장',NULL,37.5654020,126.8967570,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"run@realhappyrun.kr\", \"phone\": \"02-3285-5556\", \"manager\": \"참행복나눔운동\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"참행복나눔운동\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 티셔츠, 간식\", \"registrationSite\": \"https://realhappyrun.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(359,'bamseom-ramsar-wetland-run-2026','bamseom-ramsar-wetland-run-2026','2026 람사르습지 밤섬런','2026 람사르습지 밤섬런은 서울 한강 밤섬 일대에서 열리는 러닝 이벤트로, 도심 속 자연 보호의 가치를 알리는 환경 테마 러닝 행사입니다. 람사르습지로 지정된 밤섬 주변을 달리며 생태 보전의 의미를 되새길 수 있으며, 누구나 참여 가능한 코스로 구성된 친환경 러닝 프로그램입니다.','마라톤',NULL,'https://bamseomrun.kr/','2026-06-21','2026-06-21','08:00:00',NULL,NULL,NULL,'서울','여의도한강공원 물빛무대',NULL,37.5324140,126.9281690,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"run4me@mapofm.net\", \"phone\": \"02-852-0911\", \"manager\": \"공동체라디오 마포FM\", \"sponsor\": null, \"instagram\": \"bamseomrun\", \"organizer\": \"공동체라디오 마포FM\"}, \"country\": \"KR\", \"program\": \"메달 각인, 기록 포토존 운영\", \"schedule\": null, \"souvenir\": \"공식 티셔츠, 밤섬런 공식 모자, 배번호, 완주메달, 소보로빵, 그린비아\", \"registrationSite\": \"https://bamseomrun.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(360,'wally-run-seoul-2026','wally-run-seoul-2026','월리를 찾아라! 런 in Seoul','전원 월리 복장으로 도심을 함께 달리는 국내 대표 테마형 러닝 이벤트로, 서울 여의도공원에서 펼쳐지는 축제형 마라톤입니다. 기록 경쟁보다 즐거움과 추억에 초점을 맞춘 특별한 러닝 경험을 제공합니다.','마라톤',NULL,'https://wallyrun.kr/','2026-06-21','2026-06-21','07:30:00',NULL,NULL,NULL,'서울','여의도공원 문화의마당',NULL,37.5248730,126.9203790,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": null}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://wallyrun.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(361,'spindle-trail-run-2026','spindle-trail-run-2026','2026 스핀들 트레일 런','SPINDLE TRAIL RUN 2026은 자연 속 다양한 지형을 달리며 도전과 성취를 경험할 수 있는 트레일 러닝 이벤트입니다. 참가자들은 산과 숲길이 어우러진 코스를 따라 자신의 한계를 시험하고, 역동적인 러닝과 자연의 매력을 동시에 즐길 수 있는 특별한 트레일 레이스를 경험하게 됩니다.','트레일러닝',NULL,'https://sqnc.global/','2026-06-21','2026-06-21','09:00:00','14:40:00','2026-05-15',NULL,'강원','상양라운드힐',NULL,37.7239220,128.7226650,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"FRIP\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"스핀들\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 스핀들 제품, 물, 음료, 삼양라운드힐 시그니처 제품, 평창 로컬 특산물\", \"registrationSite\": \"https://sqnc.global/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"14:00\"}'),
(362,'big-star-half-marathon-2026','big-star-half-marathon-2026','2026 큰별 하프 마라톤','큰별을 테마로 펼쳐지는 하프 마라톤 대회로, 도전과 성취의 의미를 담은 러닝 이벤트입니다. 하프 코스를 중심으로 다양한 거리 구성이 마련되어 초보자부터 경험자까지 모두 참여 가능하며, 기록 도전과 함께 특별한 러닝 경험을 즐길 수 있는 참여형 마라톤입니다.','마라톤',NULL,'https://bigstarrun.kr','2026-06-27','2026-06-27','08:00:00',NULL,NULL,NULL,'서울','평화의공원 평화광장',NULL,37.5625160,126.8951900,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"star@bigstarrun.kr\", \"phone\": \"02-336-1588\", \"manager\": \"큰별나눔봉사회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"큰별나눔봉사회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"티셔츠, 간식, 완주메달,\", \"registrationSite\": \"https://bigstarrun.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(363,'suncheon-healing-gourmet-trailrun-2026','suncheon-healing-gourmet-trailrun-2026','2026 순천 치유 미식 트레일런','순천의 아름다운 자연 속에서 펼쳐지는 순천 치유 미식 트레일런은 건강한 러닝과 지역 미식 문화를 함께 즐길 수 있는 특별한 힐링형 트레일 이벤트입니다. 참가자들은 자연을 따라 달리며 순천의 풍경을 만끽하고, 지역 특색이 담긴 먹거리와 함께 몸과 마음을 모두 채우는 특별한 경험을 누릴 수 있습니다.','트레일러닝',NULL,'https://projectruntrip.com/','2026-06-27','2026-06-27','08:30:00',NULL,'2026-05-01','2026-06-17','전남','선암사길 450','전남 순천시 승주읍  선암사길 450',34.9967780,127.3309380,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"프로젝트 런트립, 로컬앤컴퍼니\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"순천시 관광과\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 산채 비빔밥 세트, 배번, 등산 매트, 구호용품, 신발주머니\", \"registrationSite\": \"https://projectruntrip.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(364,'berry-road-trail-2026','berry-road-trail-2026','2026 베리 로드 트레일','푸른 숲길과 자연의 흐름을 따라 달리는 트레일 러닝 대회로, 산과 계곡, 숲이 어우러진 코스에서 특별한 러닝 경험을 즐길 수 있는 아웃도어 레이스입니다. 도전적인 오르막과 시원한 내리막, 자연 속 풍경이 함께하며 트레일 러너들에게 색다른 즐거움과 성취감을 선사합니다.','트레일러닝',NULL,'https://rocknrun.kr/program/?idx=248','2026-06-27','2026-06-28',NULL,NULL,'2026-06-01',NULL,'무주','덕유산국립공원다목적광장','전북 무주군 설천면 백련사길 21',35.8965420,127.7765900,'{\"memo\": \"26. 6. 12.(금) 23:59까지 : 전액 환불\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"info@rocknrun.kr\", \"phone\": null, \"manager\": \"락앤런\", \"sponsor\": null, \"instagram\": \"rocknrun.kr\", \"organizer\": \"락앤런\"}, \"country\": \"KR\", \"program\": \"버스킹, 와인시음, 트레일러닝\", \"schedule\": null, \"souvenir\": \"완주메달, 티셔츠, 반다나, 식사쿠폰, 베리류 간식\", \"registrationSite\": \"https://rocknrun.kr/program/?idx=248\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"14:00\"}'),
(365,'the-pacer-series-2026','the-pacer-series-2026','제1회 더 페이서 시리즈','THE PACER SERIES는 러너들의 페이스 향상과 기록 도전을 중심으로 기획된 새로운 러닝 이벤트 시리즈로, 체계적인 코스 운영과 다양한 참가 프로그램을 통해 초보자부터 기록 향상을 목표로 하는 러너까지 모두가 자신의 페이스에 맞춰 도전할 수 있는 특별한 대회입니다. 경쟁뿐 아니라 꾸준한 성장과 러닝 문화를 함께 경험할 수 있는 신개념 러닝 시리즈로 주목받고 있습니다.','마라톤',3500,'https://thepacerseries.com/','2026-06-28','2026-06-28','08:00:00',NULL,NULL,NULL,'대전','대청호',NULL,36.4777070,127.4808670,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"runcode.kr@gmail.com\", \"phone\": \"010-7734-1481\", \"manager\": \"행정TV, 한국 사회복지 진흥원\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"런코드코리아\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://thepacerseries.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(366,'songdo-lee-bongju-marathon-2026','songdo-lee-bongju-marathon-2026','2026 송도 이봉주 마라톤','2026 송도 이봉주 마라톤은 인천 송도 일원에서 열리는 러닝 이벤트로, 국민 마라토너 이봉주의 이름을 내건 대회입니다. 도심과 해안이 어우러진 코스를 따라 달리며 다양한 거리로 구성되어 초보자부터 숙련자까지 누구나 참여할 수 있는 생활체육형 마라톤 행사입니다.','마라톤',10000,'https://runsongdo.co.kr/','2026-06-28','2026-06-28','08:00:00',NULL,NULL,NULL,'인천','인천대학교 송도캠퍼스',NULL,37.3751190,126.6332540,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"1866-1718\", \"manager\": \"이상커뮤니케이션즈\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"인천광역시육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 배번호, 기록칩, 온라인 기록증, 기념품\", \"registrationSite\": \"https://runsongdo.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(367,'refresh-run-2026','refresh-run-2026','제1회 리프레시런','하남 미사경정공원에서 개최되는 도심형 힐링 러닝 이벤트로, 자연 속에서 리프레시하며 5K와 10K 코스를 즐길 수 있는 마라톤 축제입니다.','마라톤',NULL,'https://refreshrun.kr/','2026-06-28','2026-06-28','08:00:00',NULL,NULL,NULL,'경기','미사경정공원','경기도 하남시 미사동 15',37.5616010,127.2060300,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"refreshrun@gmail.com\", \"phone\": \"02-3141-7745\", \"manager\": \"크리에이트모어\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"시사저널\"}, \"country\": \"KR\", \"program\": \"브랜드 부스 체험, 러닝 용품 교환, 격파 체험, 스포츠 테이핑 서비스\", \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://refreshrun.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(368,'seoul-run-2026','seoul-run-2026','2026 서울런','서울 도심에서 열리는 러닝 이벤트로, 다양한 거리 코스를 통해 누구나 참여할 수 있는 생활체육 마라톤입니다. 기록 도전과 건강한 러닝 문화를 동시에 경험할 수 있는 대회입니다.','마라톤',NULL,'https://seoulrun.kr/','2026-06-28','2026-06-28','08:00:00',NULL,NULL,NULL,'서울','여의도공원 문화의마당',NULL,37.5219000,126.9189000,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"start@seoulrun.kr\", \"phone\": \"02-2636-6543\", \"manager\": \"서울런(주)\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"서울런(주)\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념티셔츠, 완주메달, 기록증, 빵 및 음료\", \"registrationSite\": \"https://seoulrun.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(369,'iron-run-2026','iron-run-2026','아이언런 2026','포항 영일대 해수욕장 일원에서 열리는 이색 러닝 이벤트로, 철강의 상징성과 도전 정신을 담은 코스를 경험할 수 있는 대회입니다. 짧고 강렬한 거리 구성으로 누구나 부담 없이 참여할 수 있는 체험형 러닝입니다.','마라톤',5000,'https://ironrun.kr/ko/','2026-07-04','2026-07-04','08:00:00',NULL,NULL,NULL,'경북','포항 영일대 해수욕장 장미원광장 일원',NULL,36.0567400,129.3785150,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"sf8844@naver.com\", \"phone\": \"070-7718-7577\", \"manager\": \"아이언런 사무국\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"포스코노동조합\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념티셔츠, 대회기념품, 배번표, 완주메달, 기록증, 음료 및 간식\", \"registrationSite\": \"https://ironrun.kr/ko/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(370,'korea-jungle-trail-2026','korea-jungle-trail-2026','2026 코리아 정글 트레일','강원도 인제 방태산 원시림의 뛰어난 자연 경관 속에서 펼쳐지는 트레일러닝 대회입니다. 17.5km의 코스로 구성되어 있으며, 인제 산채비빔밥 등 지역 특색이 담긴 보급과 골인 푸드를 제공하는 프리미엄 트레일 이벤트입니다.','트레일러닝',300,'https://osk.run/139/?idx=1333','2026-07-04','2026-07-04','09:00:00','06:00:00','2026-05-01',NULL,'강원','인제 방태산 원시림 및 상남면 일대','강원특별자치도 인제군 상남면',37.8905700,128.2670150,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"osk@osk.run\", \"phone\": \"010-7325-9060\", \"manager\": \"OSK 아웃도어\", \"sponsor\": null, \"instagram\": \"osk_kr\", \"organizer\": \"OSK 아웃도어\"}, \"country\": \"KR\", \"program\": \"17.5km 트레일러닝 (제한시간 6시간)\", \"schedule\": null, \"souvenir\": \"오리지널버프, 웻타올, 모바일기록증, 완주메달, 골인 푸드(비빔밥)\", \"registrationSite\": \"https://osk.run/139/?idx=1333\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(371,'runtrip-180k-vivaldi-park-2026','runtrip-180k-vivaldi-park-2026','2026 런트립 180K in 비발디파크','비발디파크의 아름다운 자연과 리조트 감성을 함께 즐길 수 있는 특별한 러닝 이벤트로, 숲길과 산책로를 따라 달리며 여행 같은 러닝 경험을 만끽할 수 있는 대회입니다. 가족, 친구와 함께 힐링과 도전을 동시에 즐길 수 있으며, 자연 속에서 여유로운 추억을 만들 수 있는 감성 러닝 페스티벌입니다.','마라톤',NULL,'https://www.sonohotelsresorts.com/main/event/detail/73961','2026-07-05','2026-07-05','07:30:00',NULL,'2026-05-22','2026-07-04','강원','비발디파크',NULL,37.6480320,127.6813320,'{\"memo\": \"제한시간 : 2시간 30분\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"소노벨\", \"sponsor\": null, \"instagram\": \"sonohotels\", \"organizer\": \"소노벨\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 오션월드 무료이용권, 간식\", \"registrationSite\": \"https://www.sonohotelsresorts.com/main/event/detail/73961\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(372,'kma-muju-full-course-marathon-2026','kma-muju-full-course-marathon-2026','2026 전마협 무주 풀코스 마라톤','2026 전마협 무주 풀코스 마라톤은 2026년 7월 11일 무주 소이나루 공원에서 열리는 전국마라톤협회 주최 마라톤 대회입니다. Full, 24km, 12km, 8km, 4km까지 다양한 거리로 구성되어 장거리 러너부터 가볍게 참여하고 싶은 참가자까지 폭넓게 선택할 수 있습니다.','마라톤',800,'https://mara1080.com/event/48dc9d78-292d-4851-9cc9-bbebcfad0a45','2026-07-11','2026-07-11','06:30:00',NULL,'2026-06-01',NULL,'전북','소이나루 공원','전북 무주군 무주읍 대차리 1584-17',36.0043240,127.6218690,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"전국마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"전국마라톤협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"https://mara1080.com/event/48dc9d78-292d-4851-9cc9-bbebcfad0a45\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(373,'lotte-aquathlon-2026','lotte-aquathlon-2026','2026 롯데 아쿠아슬론 대회','맑고 아름다운 석촌호수의 수영과 롯데월드타워를 향한 설레는 러닝이 어우러진 특별한 하루. 도심 속에서 자연과 도전을 동시에 만끽할 수 있는 2026 롯데 아쿠아슬론 대회가 여러분을 기다립니다. 시원한 물길을 가르고, 탑을 오르며 느끼는 짜릿한 성취감으로 여름을 빛내 보세요. 부담 없이 즐기는 건강한 레이스로 초대합니다','철인3종',950,'https://triathlon.or.kr/events/tour/overview/?mode=overview&tourcd=2043&page=1&sYear=2026&vType=list&field=&keyword=','2026-07-11','2026-07-12','07:00:00',NULL,'2026-05-28','2026-06-11','서울','석촌호수 및 롯데월드타워','서울특별시 송파구 올림픽로 300 롯데월드타워',37.5126080,127.1025610,'{\"memo\": \"협회 선수등록을 마친 자 등록 가능, 수영 테스트 통과\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"대한철인3종협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"대한철인3종협회\"}, \"country\": \"KR\", \"program\": \"석촌호수 수영(swim) 1.5km, 롯데월드타워(run) 123층\", \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"https://triathlon.or.kr/events/tour/overview/?mode=overview&tourcd=2043&page=1&sYear=2026&vType=list&field=&keyword=\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"14:00\"}'),
(374,'ulleungdo-international-trail-running-2026','ulleungdo-international-trail-running-2026','2026 울릉도 국제 트레일러닝 대회','울릉도의 웅장한 해안 절경과 자연 속 산길을 배경으로 펼쳐지는 국제 트레일러닝 대회로, 섬 특유의 아름다운 풍경과 도전적인 코스를 함께 경험할 수 있는 특별한 러닝 이벤트입니다. 바다와 산이 어우러진 코스를 달리며 트레일 러닝의 짜릿한 매력과 잊지 못할 완주의 감동을 선사합니다.','트레일러닝',400,'https://osk.run/46','2026-07-12','2026-07-12','07:00:00',NULL,'2026-05-07',NULL,'경북','울릉도 해담길 일대','경상북도 울릉군 서면 태하리 272-6',37.5113110,130.8132110,'{\"memo\": \"제한시간 : 27KM(9시간), 40KM(11시간), 크루즈 숙소 포함\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"osk@osk.run\", \"phone\": \"010-7325-9060\", \"manager\": \"OSK 아웃도어\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"OSK 아웃도어\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://osk.run/46\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(375,'gwangjesan-trail-run-2026','gwangjesan-trail-run-2026','2026 광제산 트레일 런(대회 취소)','2026 진주시육상연맹회장배 광제산 트레일 런은 2026년 7월 12일 홍지소류지에서 열리는 트레일 러닝 대회입니다. 하프코스, 10km, 5km 3개 종목으로 진행됩니다.','트레일러닝',1500,'https://www.trailrun.kr/ko/','2026-07-12','2026-07-12','08:30:00','13:00:00','2026-06-12','2026-06-25','경남','홍지소류지','경상남도 진주시 명석면 광제산로 783',35.2786400,128.0366290,'{\"memo\": \"대한육상연맹 미등록자만 참가 가능.\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"gjmtrail@gmail.com\", \"phone\": \"070-4443-4392\", \"manager\": \"진주시육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"진주시육상연맹\"}, \"country\": \"KR\", \"program\": \"개회식, 준비운동, 시상식\", \"schedule\": null, \"souvenir\": \"소정의 기념품, 완주메달\", \"registrationSite\": \"https://www.trailrun.kr/ko/\", \"registrationStatus\": \"\", \"registrationEndTime\": \"17:00\", \"registrationStartTime\": \"09:00\"}'),
(376,'cool-valley-trail-race-2026','cool-valley-trail-race-2026','2026 쿨밸리 트레일 레이스','자연 속에서 진짜 러닝의 매력을 느낄 수 있는 트레일 러닝 대회로, 숲길과 계곡을 따라 이어지는 코스를 통해 색다른 도전을 경험할 수 있습니다. 도심을 벗어나 청량한 공기와 함께 달리며 힐링과 성취감을 동시에 즐길 수 있는 이색 러닝 이벤트입니다.','트레일러닝',NULL,'https://rocknrun.kr/coolvalleytrailrace','2026-07-18','2026-07-19','08:00:00',NULL,'2026-04-27',NULL,'전북','장수종합경기장',NULL,35.6405010,127.5206700,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"락앤런\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"락앤런\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 완주타올, 사과즙, 배번, 에너지젤, 타투스티커\", \"registrationSite\": \"https://rocknrun.kr/coolvalleytrailrace\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"14:00\"}'),
(377,'korea-night-run-taebaek-2026','korea-night-run-taebaek-2026','2026 코리아 나이트 런 태백','시원한 태백의 여름 밤하늘 아래 펼쳐지는 특별한 나이트 러닝 축제로, 야경과 함께 달리는 이색적인 분위기를 경험할 수 있는 대회입니다. 무더위를 피해 즐기는 야간 레이스와 다양한 즐길 거리로 러너들에게 색다른 추억과 활력을 선사합니다.','트레일러닝',2100,'https://koreanightrun.imweb.me','2026-07-18','2026-07-19','16:00:00','12:00:00','2026-05-01',NULL,'강원','오투리조트 스키장','강원도 태백시 오투로 266',37.1775110,128.9480830,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": null}, \"country\": \"KR\", \"program\": \"나이트 러닝, DJ 파티, 플리마켓\", \"schedule\": null, \"souvenir\": \"공식 티셔츠, 메달랜터, 저녁식사\", \"registrationSite\": \"https://koreanightrun.imweb.me\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(378,'hangang-night-walk-42k-2026','hangang-night-walk-42k-2026','2026 한강 나이트 워크 42K','서울 한강을 따라 밤새 걷는 도심형 장거리 워킹 이벤트로, 야경 속에서 색다른 도전을 즐길 수 있는 이색 프로그램입니다. 참가자들은 각자의 페이스로 42K 완주에 도전하며, 한강의 다리와 공원을 잇는 코스를 통해 밤의 서울을 새롭게 경험하게 됩니다. 친구·가족과 함께하거나 혼자서도 의미 있는 시간을 보낼 수 있는 힐링형 야간 워킹 축제입니다.','걷기',10000,'https://urbansports.kr/shop_view/?idx=127','2026-08-01','2026-08-01','18:00:00','06:00:00',NULL,NULL,'서울','한강공원 녹음수광장',NULL,37.5248600,126.9383290,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"070-4705-2008\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"URBAN SPORTS\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 배번호, 양말, 티셔츠, 물품보관백\", \"registrationSite\": \"https://urbansports.kr/shop_view/?idx=127\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(379,'2026-inside-run-s','2026-inside-run-s','2026 인사이드런 S','도심 속에서 특별한 러닝 경험을 즐길 수 있는 인사이드런 S는 초보자부터 러닝을 사랑하는 참가자까지 누구나 부담 없이 참여할 수 있는 러닝 이벤트입니다. 쾌적한 코스와 함께 달리며 건강과 즐거움을 동시에 느낄 수 있으며, 참가자 간 소통과 활기찬 분위기를 경험할 수 있도록 구성되어 있습니다.','마라톤',7000,'https://runable.me','2026-08-01','2026-08-02','09:30:00','13:30:00',NULL,NULL,'경기','킨텍스',NULL,37.6692510,78.7458470,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"러너블\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 리유저블 백, 헤어밴드, 배번호\", \"registrationSite\": \"https://runable.me\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(380,'busan-night-race-2026','busan-night-race-2026','2026 나이트 레이스 인 부산','광안리 해변을 배경으로 야간에 진행되는 러닝 이벤트로, 시원한 밤바다와 함께 달릴 수 있는 부산 대표 나이트 마라톤입니다.','마라톤',20000,'http://www.nightracebusan.co.kr/','2026-08-01','2026-08-01','17:00:00',NULL,'2026-06-23',NULL,'부산','광안리 해수욕장',NULL,35.1540110,129.1188380,'{\"memo\": \"2026년 기준 16세 이상 (2010년생) 가능, 전구간 유모차∙ 반려동물 동반 불가\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": \"nightraceinbusan\", \"organizer\": \"부산광역시\"}, \"country\": \"KR\", \"program\": \"나이트 러닝 이벤트, 공연 및 이벤트 프로그램\", \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"http://www.nightracebusan.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"11:00\"}'),
(381,'yangsan-uphill-race-2026','yangsan-uphill-race-2026','2026 양산 어필레이스','2026 양산 어필(UP-HILL) 레이스는 양산 에덴밸리 리조트 루지장에서 열리는 업힐 러닝 챌린지입니다. 누적고도 174m, 경사각 4.5도, 경사율 7.91%의 루지 코스를 역주행하는 색다른 레이스입니다.','마라톤',1000,'https://www.yangsanuphillrace.kr/ko/index.html','2026-08-08','2026-08-08','17:30:00',NULL,'2026-06-08','2026-07-23','경남','양산 에덴밸리 리조트 루지장',NULL,35.4293020,128.9844520,'{\"memo\": \"대회일 기준 만 19세 이상 참가 가능. 참가연령은 2007년 8월 8일 이전 출생자. 단체 참가는 2인 동일성별 팀만 가능하며 혼성 참가 불가. 대회 관련 물품은 현장 수령만 가능.\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"help@sportlink.co.kr\", \"phone\": \"1522-4897\", \"manager\": \"경남일보\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"양산시, 부산MBC\"}, \"country\": \"KR\", \"program\": \"개인 1.7Km UP-HILL 코스 / 단체 2Km + 1.7Km UP-HILL 코스\", \"schedule\": null, \"souvenir\": \"기념품 준비중\", \"registrationSite\": \"https://www.yangsanuphillrace.kr/ko/index.html\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(382,'incheon-night-race-2026','incheon-night-race-2026','2026 인천 나이트 레이스','2026 인천 나이트 레이스는 아름다운 인천의 밤을 배경으로 펼쳐지는 특별한 야간 러닝 축제입니다. 화려한 야경과 시원한 바닷바람을 느끼며 도심을 달리는 이색 코스로, 기록 경쟁을 넘어 러닝의 즐거움과 축제의 분위기를 함께 만끽할 수 있습니다. 가족, 친구, 동료와 함께 빛나는 밤을 달리며 잊지 못할 추억을 만들 수 있는 인천 대표 나이트 마라톤입니다.','마라톤',NULL,'http://icnr.kr/','2026-08-15','2026-08-15',NULL,NULL,'2026-07-15','2026-08-08','인천','청라하늘대교 영종진광장로','인천 영종구 중산동 1946-22',37.4964056,126.5792365,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"070-4098-1114\", \"manager\": \"국민건강진흥원\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"국민건강진흥원\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념 티셔츠, 기념 타투, 간식\", \"registrationSite\": \"http://icnr.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(383,'2026-815-run','2026-815-run','2026 815런','광복 81주년을 기념해 열리는 2026 815런은 독립과 자유의 의미를 되새기며 도심을 달리는 역사 테마 러닝 이벤트입니다. 참가자들은 러닝을 통해 광복절의 가치를 함께 나누고, 건강한 도전과 기념의 의미를 동시에 경험할 수 있는 특별한 마라톤 행사입니다.','마라톤',NULL,'https://happybean.naver.com/campaign/2026815run?fbclid=IwY2xjawR0petleHRuA2FlbQIxMABicmlkETFQRDR2b1lOY0lRaWpDRlhQc3J0YwZhcHBfaWQQMjIyMDM5MTc4ODIwMDg5MgABHhyQ09yLfd6C9DtSgx7bUSNvVVDF_KERwYJ28_W1OSq2GYkLJZJ8DhcxVzb4_aem_d3XUwkQPsBniZivi7JbijQ','2026-08-15','2026-08-15','17:00:00',NULL,NULL,NULL,'서울','상암월드컵공원',NULL,37.5640350,126.8935010,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"한국해비타트, 해피빈\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"815런 티셔츠, 815런 모자, 완주 메달, 배번호, 에너지 간식\", \"registrationSite\": \"https://happybean.naver.com/campaign/2026815run?fbclid=IwY2xjawR0petleHRuA2FlbQIxMABicmlkETFQRDR2b1lOY0lRaWpDRlhQc3J0YwZhcHBfaWQQMjIyMDM5MTc4ODIwMDg5MgABHhyQ09yLfd6C9DtSgx7bUSNvVVDF_KERwYJ28_W1OSq2GYkLJZJ8DhcxVzb4_aem_d3XUwkQPsBniZivi7JbijQ\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(384,'anyangcheon-moon-night-run-2026','anyangcheon-moon-night-run-2026','2026 안양천 달빛 나이트 런','2026 안양천 달빛 나이트 런은 2026년 8월 15일 신정교 하부 영롱이 억새구장에서 열리는 야간 러닝 축제입니다. 5km, 10km 종목으로 진행되며 전 종목 기록측정이 제공됩니다.','마라톤',NULL,'https://moonnightrun.kr/','2026-08-15','2026-08-15','18:30:00',NULL,'2026-06-01','2026-08-05','서울','신정교 하부 영롱이 억새구장',NULL,37.5213220,126.8807370,'{\"memo\": \"전 종목 기록측정. 접수는 2026년 8월 6일까지이며 조기 마감될 수 있습니다. 참가취소 및 환불은 2026년 7월 26일까지 신청자에 한해 가능합니다. 기념품과 경품은 변경될 수 있습니다.\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"start@moonnightrun.kr\", \"phone\": \"02-2606-8187\", \"manager\": \"대한이에스지협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"대한이에스지협회\"}, \"country\": \"KR\", \"program\": \"5km, 10km 야간 러닝 레이스\", \"schedule\": null, \"souvenir\": \"기념티셔츠, 메달, 간식, 모바일 기록증\", \"registrationSite\": \"https://moonnightrun.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": \"15:00\", \"registrationStartTime\": null}'),
(385,'yeongnam-alps-9peaks-trail-race-2026','yeongnam-alps-9peaks-trail-race-2026','2026 영남알프스9봉 트레일레이스','영남알프스의 웅장한 산세와 아름다운 자연을 배경으로 펼쳐지는 트레일 러닝 대회로, 9개의 봉우리를 넘나드는 도전적인 코스를 통해 극한의 성취감과 짜릿한 러닝 경험을 선사합니다. 가을 산악 풍경과 함께 진정한 트레일 러닝의 매력을 느낄 수 있는 대표 산악 레이스입니다.','트레일러닝',NULL,'https://jyd.creatorlink.net','2026-08-15','2026-08-15','14:00:00',NULL,'2026-05-01',NULL,'울산','청운산장','울산광역시 울주군 상북면 등억알프스로 497',35.5595230,129.0660150,'{\"memo\": \"컷오프 9봉 : 25시간, 5봉 : 12시간\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": null}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 피니셔 바람막이, 기념티셔츠, 뉴트리션 파워젤, 식사권\", \"registrationSite\": \"https://jyd.creatorlink.net\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(386,'jangsu-night-trail-2026','jangsu-night-trail-2026','2026 장수 나이트 트레일','장수의 시원한 밤공기와 자연 속에서 펼쳐지는 특별한 나이트 트레일 러닝 대회로, 어둠 속 숲길과 산길을 달리며 색다른 긴장감과 짜릿한 러닝 경험을 즐길 수 있는 이벤트입니다. 별빛 아래 이어지는 코스와 감성적인 분위기가 어우러져 트레일 러너들에게 잊지 못할 추억을 선사합니다.','트레일러닝',NULL,'https://rocknrun.kr/jangsunighttrail-info','2026-08-15','2026-08-16','19:00:00',NULL,'2026-05-15',NULL,'전북','논개 사당','전북특별자치도 장수군 장수읍 논개사당길 41',35.6439840,127.5227450,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"락앤런\", \"sponsor\": null, \"instagram\": \"jangsutrailrace\", \"organizer\": \"락앤런\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 점멸등, 다회용 그릇, 국밥\", \"registrationSite\": \"https://rocknrun.kr/jangsunighttrail-info\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(387,'happy700-pyeongchang-2026','happy700-pyeongchang-2026','2026 HAPPY700 평창 대관령 전국 하프마라톤 대회','2026 HAPPY700 평창 대관령 전국 하프마라톤대회는 해발 700m 고원의 청정 자연 속에서 펼쳐지는 국내 대표 여름 러닝 축제입니다. 시원한 대관령의 바람과 아름다운 초원 풍경을 따라 달리며 하프와 10km 코스를 즐길 수 있으며, 평창의 자연과 스포츠가 어우러진 특별한 레이스 경험을 제공합니다. 전국 러너들이 함께하는 건강한 도전과 축제의 장입니다.','마라톤',NULL,'http://www.ifunrunkorea.co.kr','2026-08-16','2026-08-16','08:00:00',NULL,'2026-06-10','2026-07-26','강원','2018 평창 동계올림픽대회 및 동계패럴림픽대회 기념관',NULL,37.6668620,128.7041195,'{\"memo\": \"10km / HALF 남·여 트로피 및 시상금\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"1600-3949\", \"manager\": \"평창군육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"한국실업육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념티, 완주메달, 기록증\", \"registrationSite\": \"http://www.ifunrunkorea.co.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(388,'geumsusan-mountain-marathon-2026','geumsusan-mountain-marathon-2026','제27회 금수산 전국 산악 마라톤대회','금수산의 아름다운 자연과 산세를 배경으로 펼쳐지는 전국 산악 마라톤 대회로, 숲길과 능선을 따라 달리며 짜릿한 도전과 성취감을 경험할 수 있는 전통 있는 러닝 이벤트입니다. 자연 속에서 건강한 에너지와 산악 러닝의 매력을 동시에 느낄 수 있는 특별한 축제입니다.','트레일러닝',NULL,'https://www.runnerking.com/geumsusantrailinfo','2026-08-23','2026-08-23','08:00:00',NULL,'2026-05-13',NULL,'충북','청풍리조트 힐하우스 운동장','충청북도 제천시 청풍면 교리 33 1798',37.0198100,128.1796940,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": \"runnerking.official\", \"organizer\": \"제천시산악연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념 티셔츠, 기념 양말, 완주간식, 청풍리조트 사우나할인\", \"registrationSite\": \"https://www.runnerking.com/geumsusantrailinfo\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(389,'danyang-moonlight-race-2026','danyang-moonlight-race-2026','2026 단양 달빛레이스','2026 단양 달빛레이스는 2026년 8월 29일 단양생태체육공원에서 열리는 야간 러닝 대회입니다. 오후 7시에 출발하며 5km, 10km 종목으로 진행됩니다.','마라톤',5000,'http://danyangmarathon.kr/','2026-08-29','2026-08-29','10:00:00',NULL,'2026-06-10',NULL,'충북','단양생태체육공원','충북 단양군 단양읍 별곡리 117',36.9923290,128.3614320,'{\"memo\": \"2026년 6월 10일 오전 11시부터 선착순 5,000명 접수. 환불신청은 2026년 7월 17일 오후 5시까지 가능. 코스별 제한시간은 10km 2시간, 5km 1시간입니다.\", \"park\": \"단양생태체육공원 내 무료 주차장 이용 가능\", \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"1600-3949\", \"manager\": \"단양군육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"단양군육상연맹\"}, \"country\": \"KR\", \"program\": \"5km, 10km 야간 러닝 레이스\", \"schedule\": null, \"souvenir\": \"마라톤 전용 티셔츠, 완주메달, 모바일기록증, 간식, 번호표\", \"registrationSite\": \"http://danyangmarathon.kr/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"11:00\"}'),
(390,'go-daegwallyeong-trailrun-2026','go-daegwallyeong-trailrun-2026','제3회 Go대관령 트레일런','강원도 대관령의 시원한 고원 풍경과 자연 속 능선을 달리는 대표 여름 트레일러닝 대회입니다. 선자령과 대관령 일대의 아름다운 숲길·목장길을 배경으로 펼쳐지며, 초보자부터 숙련된 트레일 러너까지 함께 즐길 수 있는 특별한 러닝 경험을 제공합니다','트레일러닝',NULL,'https://daegwallyeongrun.com','2026-08-30','2026-08-30',NULL,NULL,'2026-05-22','2026-07-31','강원','2018 평창 동계올림픽대회 및 동계패럴림픽대회 기념관',NULL,37.6670360,128.7067270,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"대관련면체육회\", \"sponsor\": null, \"instagram\": \"go_dgl\", \"organizer\": \"국대레포츠\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주 메달, 기념 티셔츠, 지역특산물, 거리별 특별 굿즈\", \"registrationSite\": \"https://daegwallyeongrun.com\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"12:00\"}'),
(391,'good-morning-10k-starfied-suwon-2026','good-morning-10k-starfied-suwon-2026','굿몰닝 10K in 스타필드 수원','굿몰닝 10K in 스타필드 수원은 스타필드 수원을 배경으로 아침 러닝의 활기를 즐기는 10K 러닝 행사입니다. 쇼핑몰과 도심 공간이 어우러진 분위기 속에서 러너들이 함께 달리며 건강한 하루를 여는 대회입니다.','마라톤',1000,'https://creative-tour-front.vercel.app/ko/home','2026-08-30','2026-08-30','07:00:00',NULL,'2026-07-10',NULL,'경기','스타필드 수원',NULL,37.2873707,126.9886272,'{\"memo\": \"별마당도서관에서 출발해 스타필드 수원의 전 층을 넘나드는 색다른 코스!\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"스타필드\", \"sponsor\": null, \"instagram\": \"p\", \"organizer\": \"클투\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://creative-tour-front.vercel.app/ko/home\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"11:00\"}'),
(392,'suncheonman-ultra-marathon-2026','suncheonman-ultra-marathon-2026','제20회 순천만 울트라 마라톤 대회','대한민국 대표 생태 도시 순천에서 열리는 울트라마라톤 대회로, 아름다운 순천만과 도심, 자연 풍경을 함께 달릴 수 있는 특별한 러닝 이벤트입니다. 장거리 러너들에게 도전과 감동을 선사하며, 순천의 매력을 온몸으로 느낄 수 있는 대회입니다.','마라톤',NULL,'http://www.scultra100.net/','2026-09-05','2026-09-06','17:00:00',NULL,'2026-04-01','2026-08-24','전남','순천시 동천 천변공원','전라남도 순천시 동천서쪽자전거길 272',34.9631390,127.4888500,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"010-9023-3783\", \"manager\": \"대회 조직위원회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"순천만 울트라 마라톤 조직위원회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"http://www.scultra100.net/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(393,'cheorwon-dmz-peace-marathon-2026','cheorwon-dmz-peace-marathon-2026','제23회 철원DMZ 국제평화마라톤대회','철원 고석정과 DMZ 평화지역을 달리는 국내 대표 국제평화마라톤으로, 코스모스 십리길과 역사적 상징성을 함께 경험할 수 있는 철원 대표 러닝 축제입니다.','마라톤',NULL,'https://dmzrun.kr/','2026-09-05','2026-09-05','09:00:00',NULL,NULL,NULL,'강원','철원 고석정','강원특별자치도 철원군 동송읍 태봉로 1825',38.1854650,127.2879580,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"wizrunsol@naver.com\", \"phone\": \"031-821-9902\", \"manager\": \"철원군체육회\", \"sponsor\": null, \"instagram\": \"dmzrun\", \"organizer\": \"철원군, 한국일보\"}, \"country\": \"KR\", \"program\": \"개회식 및 시상식\", \"schedule\": null, \"souvenir\": \"공식 기념품, 철원오대쌀 3kg, 배번호, 완주 메달, 철원사랑상품권\", \"registrationSite\": \"https://dmzrun.kr/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(394,'dynafit-taebaek-trail-2026','dynafit-taebaek-trail-2026','2026 다이나핏 태백 트레일','태백의 고원 지형과 청정 자연을 배경으로 펼쳐지는 트레일 러닝 대회로, 숲길과 능선을 따라 이어지는 코스를 통해 시원한 기후 속에서 쾌적한 러닝을 즐길 수 있습니다. 다이나핏과 함께하는 브랜드 트레일 이벤트로, 초보부터 숙련 러너까지 모두가 도전할 수 있는 다양한 코스 구성과 함께 자연 속 러닝의 매력을 경험할 수 있습니다.','트레일러닝',NULL,'https://taebaektrail.com/','2026-09-05','2026-09-05','06:00:00',NULL,'2026-05-01',NULL,'강원','태백 소원지 오토 캠핑장','강원도 태백시 태백산로 4767',37.1337780,128.9614330,'{\"memo\": \"출발 시간, 50K: 06:00, 24K: 08:00, 32K-T: 08:30, 15K: 09:00, 32K-U: 10:00\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"ecoline2024@naver.com\", \"phone\": \"010-5605-9059\", \"manager\": \"에코라인\", \"sponsor\": null, \"instagram\": \"dynafit_taebaektrail\", \"organizer\": \"에코라인\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 대회 티셔츠, 배번, TPU컵, 완주자켓, 사우나 티켓, 식사쿠폰, 다이나핏 할인권\", \"registrationSite\": \"https://taebaektrail.com/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(395,'seolleim-run-2026','seolleim-run-2026','2026 설레임 RUN','설레임런은 가슴이 두근거리는 설렘을 느끼며 함께 뛰는 특별한 러닝 이벤트예요. 딱딱한 기록보다는, 부드러운 바람과 따스한 햇살, 그리고 소중한 사람들과 나누는 순간을 만끽하는 시간이 됩니다. 초보자도, 가족도, 연인도 모두가 편안하게 참여할 수 있도록 준비했어요. 작은 설렘 하나가 모여 큰 행복으로 이어지는, 마음이 따뜻해지는 러닝을 함께해요. 💕','마라톤',3000,'https://www.kottonseed.io/seoleimrun','2026-09-05','2026-09-05',NULL,NULL,'2026-07-13','2026-08-26','경기','하남 미사경정공원','경기 하남시 덕풍동 15',37.5593159,127.2070228,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"kottonseed_support@lotte.net\", \"phone\": null, \"manager\": \"대학내일ES\", \"sponsor\": null, \"instagram\": \"kottonseed\", \"organizer\": \"롯데웰푸드\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 레이스키트\", \"registrationSite\": \"https://www.kottonseed.io/seoleimrun\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(396,'just-run10-sejong-2026','just-run10-sejong-2026','2026 JUST RUN10 세종','2026 JUST RUN10 세종은 아름다운 세종시 도심과 자연을 배경으로 누구나 부담 없이 참여할 수 있는 러닝 축제입니다. 기록 경쟁보다 달리는 즐거움에 초점을 맞춘 대회로, 초보 러너부터 마라톤 애호가까지 함께 어우러져 건강한 에너지와 특별한 추억을 만들어가는 즐거운 러닝 이벤트입니다.','마라톤',3000,'https://runten.co.kr/competitions/741aa2b1-e4ef-440d-b631-cfcfcaa528fd','2026-09-05','2026-09-05','08:00:00',NULL,'2026-06-15',NULL,'세종','세종마루공원 밑 금강변 인근',NULL,36.4807912,127.2852870,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"runningbreaker@naver.com\", \"phone\": \"042-710-2058\", \"manager\": \"전국러닝협회\", \"sponsor\": null, \"instagram\": \"run10.official\", \"organizer\": \"러닝브레이커\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"https://runten.co.kr/competitions/741aa2b1-e4ef-440d-b631-cfcfcaa528fd\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(397,'v-run-marathon-2026','v-run-marathon-2026','2026 V런 마라톤 대회','도심과 자연을 함께 달리며 건강한 에너지와 러닝의 즐거움을 느낄 수 있는 마라톤 대회입니다. 다양한 코스 구성으로 초보 러너부터 마라톤 마니아까지 누구나 참여할 수 있으며, 함께 달리는 즐거움과 완주의 감동을 경험할 수 있는 특별한 러닝 축제입니다.','마라톤',NULL,'http://vrun.kr/run/9000.asp','2026-09-05','2026-09-05','09:00:00',NULL,'2026-05-01','2026-08-18','서울','신정교하부육상트랙구장','서울특별시 영등포구 영등포로2길 62',37.5186070,126.8805470,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"km4219@daum.net\", \"phone\": null, \"manager\": \"대한생활체육마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"대한생활체육마라톤협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"초경량 러닝 조끼, 완주 메달, 간식, 모바일 기록증\", \"registrationSite\": \"http://vrun.kr/run/9000.asp\", \"registrationStatus\": \"\", \"registrationEndTime\": \"12:00\", \"registrationStartTime\": null}'),
(398,'ytn-seoul-tour-marathon-2026','ytn-seoul-tour-marathon-2026','2026 YTN 서울 투어 마라톤','서울 도심의 대표 명소를 달리며 특별한 추억을 만들 수 있는 대규모 러닝 축제입니다. 다양한 코스와 함께 서울의 매력을 경험하며 초보자부터 숙련 러너까지 모두가 즐길 수 있는 마라톤 이벤트입니다.','마라톤',NULL,'https://run.ytn.co.kr/','2026-09-06','2026-09-06','07:30:00',NULL,'2026-06-17','2026-07-15','서울','서울광장','서울특별시 중구 세종대로 110',37.5657800,126.9780030,'{\"memo\": \"입금자 기준 선착순 조기 마감\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"run.ytn@gmail.com\", \"phone\": \"070-7725-6258\", \"manager\": null, \"sponsor\": null, \"instagram\": \"ytn_marathon\", \"organizer\": \"YTN\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://run.ytn.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": \"17:00\", \"registrationStartTime\": \"14:00\"}'),
(399,'kim-daejung-peace-marathon-2026','kim-daejung-peace-marathon-2026','2026 김대중 평화 마라톤 대회','2026 김대중 평화 마라톤 대회는 평화와 화합의 가치를 기념하며 펼쳐지는 의미 있는 시민 참여형 러닝 이벤트입니다. 참가자들은 김대중 대통령의 평화 정신을 되새기며 함께 달리고, 건강한 도전과 공동체의 가치를 나누는 특별한 마라톤 경험을 할 수 있습니다.','마라톤',NULL,'http://kdjrun.kr','2026-09-06','2026-09-06','08:00:00',NULL,'2026-08-01','2026-08-30','서울','뚝섬 한강공원 수변무대',NULL,37.5291370,127.0685310,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"02-569-5551\", \"manager\": \"김대중평화마라톤대회 조직위원회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"김대중재단\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"http://kdjrun.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(400,'dawn-riverside-marathon-2026','dawn-riverside-marathon-2026','제23회 새벽강변 국제마라톤대회','목동종합운동장에서 출발하는 서울 대표 가을 마라톤 대회로, 안양천과 강변 코스를 따라 달리며 기록과 건강, 가족 참여를 함께 즐길 수 있는 도심형 러닝 축제입니다.','마라톤',5000,'https://amarunsb.com/','2026-09-06','2026-09-06','07:30:00',NULL,NULL,NULL,'서울','목동종합운동장','서울특별시 양천구 안양천로 939',37.5307790,126.8830620,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"yck0423@hanmail.net\", \"phone\": \"02-2647-4488\", \"manager\": \"한국마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"세계일보, 한국마라톤협회\"}, \"country\": \"KR\", \"program\": \"하프, 10km, 5km, 3km 가족런, 개회식 및 시상식\", \"schedule\": null, \"souvenir\": \"기념품, 배번호, 완주 메달\", \"registrationSite\": \"https://amarunsb.com/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(401,'bonghwa-songi-marathon-2026','bonghwa-songi-marathon-2026','2026 봉화송이 전국마라톤대회','경북 봉화의 청정 자연 속에서 펼쳐지는 지역 대표 마라톤 대회로, 봉화공설운동장을 중심으로 송이버섯의 고장다운 자연 풍경을 따라 달릴 수 있는 힐링형 러닝 이벤트입니다. 하프, 10km, 5km 코스로 구성되어 초보부터 숙련 러너까지 모두 참여할 수 있으며, 봉화송이 축제와 연계되어 지역의 매력을 함께 경험할 수 있는 대회입니다.','마라톤',NULL,'http://bonghwarun.kr/home/main.ubs','2026-09-06','2026-09-06','10:00:00',NULL,NULL,NULL,'경북','봉화공설운동장','경북 봉화군 봉화읍 해저리 22',36.8953930,128.7303060,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"2192233@naver.com\", \"phone\": null, \"manager\": \"봉화군체육회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"봉화군체육회, 매일신문\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 건버섯 세트, 잡곡\", \"registrationSite\": \"http://bonghwarun.kr/home/main.ubs\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(402,'sandrun-yeongdeok-2026','sandrun-yeongdeok-2026','2026 제2회 샌드런 in 영덕','영덕 대진해수욕장에서 고래불해수욕장까지 이어지는 국내 대표 백사장 러닝 이벤트로, 모래사장을 달리며 바다와 함께 특별한 도전을 경험할 수 있는 이색 러닝 페스티벌입니다.','마라톤',2000,'https://sandrun.co.kr/','2026-09-06','2026-09-06','10:00:00',NULL,NULL,NULL,'경북','영덕 대진해수욕장','경상북도 영덕군 대진해수욕장',36.5654530,129.4268040,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"madeinpeople20@gmail.com\", \"phone\": \"010-2584-0474\", \"manager\": \"LG HelloVision\", \"sponsor\": null, \"instagram\": \"sandrun_\", \"organizer\": \"메이드인피플\"}, \"country\": \"KR\", \"program\": \"4km·8km 백사장 러닝, DJ 애프터파티, 로컬 브랜드 마켓, 시상식, 럭키드로우\", \"schedule\": null, \"souvenir\": \"기념 티셔츠, 배번호, 완주 메달, 협찬 기념품\", \"registrationSite\": \"https://sandrun.co.kr/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(403,'kma-cheongju-marathon-2026','kma-cheongju-marathon-2026','2026 청주 마라톤 대회','2026 전마협회장배 청주마라톤대회는 2026년 9월 6일 청주 무심천체육공원에서 열리는 전국마라톤협회 주최 러닝 대회입니다. 10km와 5km 두 종목으로 구성되어 기록 도전은 물론 부담 없는 도심 러닝을 함께 즐길 수 있습니다. 선착순 3,000명 규모로 운영되며, 참가 유형에 따라 기능성 티셔츠 또는 월드런 스카이 마라톤화를 기념품으로 선택할 수 있습니다.','마라톤',3000,'https://mara1080.com/event/a9780087-8fc3-4849-a234-7659978f6792','2026-09-06','2026-09-06','07:30:00',NULL,'2026-06-10',NULL,'충북','청주 무심천제육공원','충북 청주시 서원구 사직동 78-2',36.6392615,127.4806138,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"042-638-1080\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"전국마라톤협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"https://mara1080.com/event/a9780087-8fc3-4849-a234-7659978f6792\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(404,'2026-chuncheon-skyrace','2026-chuncheon-skyrace','2026 춘천 스카이레이스','춘천의 아름다운 산과 자연을 배경으로 펼쳐지는 트레일 러닝 대회로, 엘리시안 강촌 일대를 달리며 도전과 힐링을 동시에 경험할 수 있는 스카이레이스입니다. 다양한 난이도의 코스와 탁 트인 풍경이 어우러져 초보 러너부터 숙련된 트레일 러너까지 모두 즐길 수 있는 특별한 러닝 축제입니다.','트레일러닝',1600,'https://goodrunner.co.kr/race/race.html?id=103','2026-09-12','2026-09-13',NULL,NULL,'2026-05-28','2026-06-01','강원','엘리시안 강촌','강원도 춘천시 남산면 북한강변길 688 춘천 엘리시안 강촌',37.8226370,127.5902000,'{\"memo\": \"당첨자 발표 : 2026.6.2(화) 14:00\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"굿러너컴퍼니\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"춘천레저, 태권도조직위원회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품, 기념티셔츠\", \"registrationSite\": \"https://goodrunner.co.kr/race/race.html?id=103\", \"registrationStatus\": \"\", \"registrationEndTime\": \"18:00\", \"registrationStartTime\": \"12:00\"}'),
(405,'yangyang-yrun-marathon-2026','yangyang-yrun-marathon-2026','2026 양양 강변 전국 마라톤대회','강원도 양양 남대천과 웰컴센터 일원에서 열리는 전국 마라톤 대회로, 강변과 자연 풍경을 따라 달리며 양양의 매력을 함께 즐길 수 있는 대표 러닝 이벤트입니다.','마라톤',NULL,'https://www.yrun.co.kr/','2026-09-12','2026-09-12','09:00:00',NULL,NULL,NULL,'강원','양양웰컴센터','강원특별자치도 양양군 양양읍 남문리 210-36',38.0744580,128.6260810,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"yruncs@gmail.com\", \"phone\": \"033-248-5019\", \"manager\": \"G1방송\", \"sponsor\": null, \"instagram\": \"yangyang_marathon\", \"organizer\": \"G1방송, 양양군\"}, \"country\": \"KR\", \"program\": \"개회식, 하프, 10km, 5km 레이스, 시상식 및 부대행사\", \"schedule\": null, \"souvenir\": \"완주메달, 기념티셔츠, 완주증\", \"registrationSite\": \"https://www.yrun.co.kr/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(406,'seongnam-trail-race-2026','seongnam-trail-race-2026','2026 성남 트레일 레이스','성남의 자연과 산길을 배경으로 펼쳐지는 트레일 러닝 대회로, 도심 가까이에서 숲과 능선을 달리며 특별한 러닝 경험을 즐길 수 있는 이벤트입니다. 다양한 코스 구성과 아름다운 풍경이 어우러져 초보 러너부터 트레일 마니아까지 모두에게 도전과 즐거움을 선사합니다.','트레일러닝',NULL,'https://www.ktra.kr/46','2026-09-12','2026-09-13',NULL,NULL,'2026-04-15',NULL,'경기','동서울대학교','경기도 성남시 수정구 복정동 682',37.4601650,127.1271330,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"대한트레일러닝협회\", \"sponsor\": null, \"instagram\": \"ktra.kr\", \"organizer\": \"대한트레일러닝협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://www.ktra.kr/46\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(407,'green-umbrella-runway-marathon-2026','green-umbrella-runway-marathon-2026','제2회 초록우산 런웨이 마라톤','대전엑스포시민광장에서 열리는 기부형 러닝 이벤트로, 건강한 달리기와 나눔의 가치를 함께 실천하며 초록우산과 함께하는 특별한 사회공헌 마라톤입니다.','마라톤',5000,'https://mara1080.com/event/9443583f-6577-466c-ab2f-43d1dbd820d4','2026-09-12','2026-09-12','08:00:00',NULL,NULL,NULL,'대전','대전엑스포시민광장','대전광역시 유성구 엑스포로 107',36.3684430,127.3880800,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"jeonmahyeop@naver.com\", \"phone\": \"042-638-1080\", \"manager\": \"전국마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"초록우산 대전세종지역본부\"}, \"country\": \"KR\", \"program\": \"하프, 10km, 5km, 3km 걷기, 어린이 코스, 개회식 및 시상식\", \"schedule\": null, \"souvenir\": \"기능성 반팔 티셔츠, 배번호, 완주 기념품\", \"registrationSite\": \"https://mara1080.com/event/9443583f-6577-466c-ab2f-43d1dbd820d4\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(408,'energy-hero-race-2026','energy-hero-race-2026','2026 에너지 히어로 레이스','2026 에너지 히어로 레이스는 건강한 달리기와 지속 가능한 에너지의 가치를 함께 나누는 특별한 마라톤 행사입니다. 참가자들은 힘찬 레이스를 통해 도전과 성취의 기쁨을 느끼는 동시에 친환경 에너지와 탄소중립의 중요성을 자연스럽게 경험할 수 있습니다. 남녀노소 누구나 함께 즐길 수 있는 코스와 다양한 체험 프로그램이 마련되어 있어 건강과 환경을 함께 생각하는 의미 있는 하루를 선사합니다.','마라톤',4500,'https://herorace.kr/','2026-09-12','2026-09-12','08:00:00',NULL,'2026-07-27',NULL,'서울','서울 월드컵공원 평화광장',NULL,37.5650560,126.8962112,'{\"memo\": \"러너블에서 접수\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"runable@joins.com\", \"phone\": \"02-2031-1935\", \"manager\": \"러너블\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"굿피플\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"https://herorace.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(409,'forest-run-2026','forest-run-2026','포레스트런 2026','포레스트런 2026은 현대자동차가 주최하는 친환경 러닝 캠페인으로, 참가자들의 달리기가 숲을 만드는 의미 있는 기부로 이어지는 특별한 마라톤입니다. 서울 여의도공원을 출발해 서강대교를 왕복하는 10km 코스를 달리며 건강한 러닝과 환경 보호를 함께 실천할 수 있습니다. 올해는 유엔세계식량계획(WFP)의 \'하프문 프로젝트\'와 함께 서아프리카 니제르에 약 10만 그루의 나무를 심어 지속가능한 미래와 생태계 복원에 기여하는 뜻깊은 행사입니다.','마라톤',6500,'https://www.hyundai.com/kr/ko/brand/forestrun/forestrun-apply/finalrun','2026-09-12','2026-09-12','06:30:00','13:00:00','2026-07-23','2026-07-30','서울','여의도 공원 문화의 마당','서울 영등포구 여의도동 17',37.5246307,126.9203361,'{\"memo\": \"기부금 3만원은 WFP에 전액 전달되며 10만여 그루의 나무 식재에 사용됩니다.\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"현대자동차\", \"sponsor\": null, \"instagram\": \"hyundai_forestrun\", \"organizer\": \"현대자동차\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"포레스트런 러닝 패키지\", \"registrationSite\": \"https://www.hyundai.com/kr/ko/brand/forestrun/forestrun-apply/finalrun\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(410,'white-run-2026','white-run-2026','제2회 화이트런','상암 월드컵공원 평화광장에서 열리는 기부형 러닝 이벤트로, 깨끗한 러닝 문화와 나눔의 가치를 함께 실천할 수 있는 서울 도심 대표 러닝 페스티벌입니다.','마라톤',NULL,'https://whiterun.kr/','2026-09-12','2026-09-12','09:00:00',NULL,'2026-07-01','2026-08-25','서울','상암 월드컵공원 평화광장','서울특별시 마포구 월드컵로 251',37.5651650,126.8962630,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"k-sopung@naver.com\", \"phone\": \"02-556-8879\", \"manager\": \"소풍\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"청년일보, 소풍\"}, \"country\": \"KR\", \"program\": \"10km, 5km 레이스, 기부 캠페인, 개회식 및 시상식\", \"schedule\": null, \"souvenir\": \"기념 티셔츠, 배번호, 완주 메달, 기부 리워드\", \"registrationSite\": \"https://whiterun.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": \"16:00\", \"registrationStartTime\": null}'),
(411,'red-food-race-2026','red-food-race-2026','2026 레드푸드 레이스','2026 레드푸드레이스는 장수군 대표 가을축제인 장수 한우랑 사과랑 축제 기간에 열리는 숲길 마라톤입니다. 장수말역사체험관과 승마로드 일원에서 사과 16K, 토마토 10K, 오미자 5K 코스로 운영되며, 트레일러닝 입문자도 부담 없이 장수의 자연과 축제를 함께 즐길 수 있는 러닝 이벤트입니다.','트레일러닝',NULL,'https://rocknrun.kr/REDFOODRACE','2026-09-12','2026-09-12','06:00:00','11:00:00','2026-07-16','2026-08-31','전북','장수말역사체험관','전북특별자치도 장수군 장수읍 승마로 81',NULL,NULL,'{\"memo\": \"2026년 8월 12일 이후 환불 불가.\", \"park\": \"장수말역사체험관 주변 무료 주차\", \"hosts\": {\"blog\": [], \"email\": \"info@rocknrun.kr\", \"phone\": \"010-5056-1523\", \"manager\": \"락앤런\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"락앤런\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"배번호, 타투스티커, 양말, 완주메달, 레드푸드 패키지, 모바일기록증\", \"registrationSite\": \"https://rocknrun.kr/REDFOODRACE\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(412,'bbang-trailrun-2026','bbang-trailrun-2026','빵트레일런 2026','하이원 리조트와 하늘길 일원에서 열리는 국내 대표 트레일 러닝 이벤트로, 산악 코스와 베이커리 테마를 결합해 자연 속 도전과 기부 캠페인을 함께 즐길 수 있는 이색 트레일 대회입니다.','트레일러닝',NULL,'https://2026.bbangtrailrun.co.kr/','2026-09-12','2026-09-13','08:00:00',NULL,NULL,NULL,'강원','정선 하이원리조트','강원특별자치도 정선군 고한읍 하이원길 265-1',37.2080310,128.8254680,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"1986@1986.co.kr\", \"phone\": null, \"manager\": \"(주)1986프로덕션, (주)푸욱\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"(주)1986프로덕션, (주)푸욱\"}, \"country\": \"KR\", \"program\": \"30K, 20K, 12K 트레일 레이스, 오프닝 세션, 빵림픽, 시상식, 기부 캠페인\", \"schedule\": null, \"souvenir\": \"공식 티셔츠, 빵다나 반다나, 배번호, 기록칩, 완주 메달, 성심당 튀김소보로, 주먹밥\", \"registrationSite\": \"https://2026.bbangtrailrun.co.kr/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(413,'smile-run-2026','smile-run-2026','제16회 스마일 런','제16회 스마일 런은 구강암 환자 지원과 구강 건강의 중요성을 알리기 위해 열리는 러닝 행사입니다. 하프, 10km, 5km, 걷기코스로 구성되어 누구나 뜻깊게 참여할 수 있는 기부형 마라톤입니다.','마라톤',NULL,'https://www.smilerun.co.kr/','2026-09-13','2026-09-13','08:30:00',NULL,'2026-07-01','2026-08-03','서울','평화의공원 평화광장',NULL,37.5649754,126.8928341,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"smilerun15@naver.com\", \"phone\": \"02-2632-0912\", \"manager\": \"스마일재단\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"대한치과의사협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://www.smilerun.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(414,'pohang-national-marathon-2026','pohang-national-marathon-2026','2026 포항 이차전지 전국 마라톤대회','2026 포항 이차전지 전국 마라톤대회는 대한민국 이차전지 산업을 선도하는 포항에서 열리는 전국 규모의 마라톤 축제입니다. 아름다운 해안 풍경과 포항운하를 따라 이어지는 코스를 달리며 시원한 바다의 매력을 만끽할 수 있으며, 하프·10km·5km 종목으로 구성되어 초보 러너부터 숙련된 마라토너까지 누구나 즐길 수 있습니다. 완주의 기쁨과 함께 포항의 활기찬 도시 에너지와 특별한 추억을 경험해 보세요.','마라톤',10000,'https://energyrun.co.kr/','2026-09-13','2026-09-13','08:00:00',NULL,'2026-06-29',NULL,'경북','포항운하관 광장','경북 포항시 남구 해도동 537',36.0214131,129.3763318,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"1600-4525\", \"manager\": \"포항시육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"매일신문\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"대회기념품, 번호표, 안내책자, 완주메달, 기록증\", \"registrationSite\": \"https://energyrun.co.kr/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(415,'uljin-geumgangsong-marathon-2026','uljin-geumgangsong-marathon-2026','2026 울진 금강송배 전국마라톤대회','울진종합운동장에서 출발하는 전국 대표 힐링 마라톤 대회로, 청정 바다와 금강송 숲길, 왕피천 자연경관을 따라 달리며 울진의 아름다운 자연을 온몸으로 경험할 수 있는 경북 대표 러닝 축제입니다.','마라톤',NULL,'http://www.ujrun.kr/','2026-09-13','2026-09-13','09:00:00',NULL,'2025-09-14','2026-06-30','경북','울진종합운동장','경상북도 울진군 울진읍',36.9580480,129.3753040,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"mplus365@daum.net\", \"phone\": \"010-9853-2686\", \"manager\": \"울진마라톤조직위원회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"울진군체육회\"}, \"country\": \"KR\", \"program\": \"하프, 10km, 5km, 7인1조 단체전, 개회식 및 시상식\", \"schedule\": null, \"souvenir\": \"배번호, 기념품, 완주 메달\", \"registrationSite\": \"http://www.ujrun.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(416,'ganghwa-beach-marathon-2026','ganghwa-beach-marathon-2026','제26회 강화 해변 마라톤대회','제26회 강화해변마라톤대회는 아름다운 서해 바다와 강화도의 자연 풍경을 배경으로 펼쳐지는 대표적인 해변 마라톤 축제입니다. 시원한 바닷바람을 맞으며 해안도로를 달릴 수 있어 많은 러너들에게 사랑받고 있으며, 기록 도전은 물론 가족, 친구와 함께 즐거운 추억을 만들 수 있는 특별한 러닝 이벤트입니다. 자연과 달리기의 매력을 동시에 느낄 수 있는 뜻깊은 대회입니다.','마라톤',3000,'https://www.ganghwamarathon.co.kr','2026-09-13','2026-09-13','09:30:00',NULL,'2026-06-10','2026-08-28','인천','강화 함상공원','인천광역시 강화군 내가면 해안서로 855',37.6998330,126.3838970,'{\"memo\": \"대회시상 : Half, 10Km 코스 1~5위 (남/여), 최다단체상, 최고령상\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"인천마라톤조직위원회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"인천일보\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품, 배번호, 완주 간식\", \"registrationSite\": \"https://www.ganghwamarathon.co.kr\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"14:00\"}'),
(417,'20th-seoul-marathon-2026','20th-seoul-marathon-2026','2026 일간스포츠 서울마라톤(런서울런)','제20회 일간스포츠 서울마라톤은 서울 도심을 달리며 특별한 추억을 만들 수 있는 대표 러닝 축제입니다. 다양한 연령과 실력의 러너들이 함께 참여해 건강한 도전과 완주의 기쁨을 나누며, 활기찬 도시 풍경과 뜨거운 응원 속에서 달리는 즐거움을 만끽할 수 있습니다. 초보 러너부터 기록 향상을 목표로 하는 참가자까지 모두가 함께 즐길 수 있는 도심 마라톤 대회입니다.','마라톤',12000,'https://runseoulrun.com','2026-09-13','2026-09-13','06:30:00',NULL,'2026-06-29','2026-08-26','서울','서울광장','서울특별시 중구 세종대로 110',37.5655717,126.9754391,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"runseoulrun.edaily@gmail.com\", \"phone\": \"02-338-0344\", \"manager\": \"일간스포츠\", \"sponsor\": null, \"instagram\": \"run.seoul.run\", \"organizer\": \"일간스포츠\"}, \"country\": \"KR\", \"program\": null, \"schedule\": {\"06:30\": \"시청 광장 대회장 오픈\", \"07:00\": \"메인 무대 스트레칭\", \"07:30\": \"HALF 참가자 출발\", \"07:50\": \"10K 참가자 츌벌\", \"08:30\": \"10K 선두 도착\", \"08:50\": \"HALF 선두 도착\", \"10:00\": \"럭키드로우 및 이벤트\"}, \"souvenir\": null, \"registrationSite\": \"https://runseoulrun.com\", \"registrationStatus\": \"\", \"registrationEndTime\": \"17:00\", \"registrationStartTime\": \"10:00\"}'),
(418,'jangsu-trail-race-fall-2026','jangsu-trail-race-fall-2026','2026 장수 트레일레이스 Fall with 노스페이스','전북 장수의 아름다운 가을 산길을 배경으로 펼쳐지는 장수 트레일레이스 Fall with 노스페이스는 자연 속에서 달리는 즐거움과 도전의 가치를 함께 느낄 수 있는 트레일 러닝 대회입니다. 울창한 숲길과 능선, 다채로운 풍경이 이어지는 코스를 따라 자신의 한계에 도전하며 특별한 추억을 만들 수 있는 가을 대표 트레일 이벤트입니다. 🍂🏃‍♂️⛰️','트레일러닝',NULL,'https://rocknrun.kr/JTR-Fall-2026','2026-09-18','2026-09-20',NULL,NULL,'2026-06-10',NULL,'전북','장수종합경기장','전북특별자치도 장수군 장수읍 한누리로 378',35.6407190,127.5208280,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"락앤런\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"장수군\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"https://rocknrun.kr/JTR-Fall-2026\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(419,'geumsan-ginseng-festival-marathon-2026','geumsan-ginseng-festival-marathon-2026','2026 금산인삼축제 마라톤대회','금산세계인삼엑스포광장에서 열리는 지역 대표 축제 연계 마라톤 대회로, 금산인삼축제와 함께 건강한 러닝과 지역 특산물의 매력을 동시에 경험할 수 있는 충남 대표 가을 러닝 이벤트입니다.','마라톤',3000,'https://mara1080.com/event/2044eb82-fcdb-4e56-b79b-f3543a6a360d','2026-09-19','2026-09-19','08:30:00',NULL,NULL,NULL,'충남','금산세계인삼엑스포주차장','충남 금산군 금산읍 신대리 408',36.0989040,127.5042960,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"jeonmahyeop@naver.com\", \"phone\": \"042-638-1080\", \"manager\": \"전국마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"전국마라톤협회\"}, \"country\": \"KR\", \"program\": \"하프, 10km, 5km, 건강달리기, 개회식, 시상식, 금산인삼축제 연계 프로그램\", \"schedule\": null, \"souvenir\": \"기념 티셔츠, 배번호, 완주 메달, 금산인삼 관련 특산품\", \"registrationSite\": \"https://mara1080.com/event/2044eb82-fcdb-4e56-b79b-f3543a6a360d\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(420,'seafore-run-and-fit-2026','seafore-run-and-fit-2026','2026 시포레 RUN & FIT','2026 시포레 RUN & FIT은 건강한 라이프스타일과 러닝 문화를 함께 즐기는 피트니스 러닝 이벤트입니다. 참가자들은 아름다운 자연 속 코스를 달리며 운동의 즐거움과 활력을 경험하고, 다양한 피트니스 프로그램과 체험 콘텐츠를 함께 즐길 수 있습니다. 러닝과 건강, 힐링이 어우러진 특별한 축제로 초보 러너부터 가족, 러닝 크루까지 모두가 함께할 수 있는 웰니스 러닝 페스티벌입니다.','마라톤',10000,'http://cityforestival.kr','2026-09-19','2026-09-19','08:00:00',NULL,'2026-07-16','2026-08-30','경기','일산호수공원','경기 고양시 일산동구 장항동 906',37.6561360,126.7641415,'{\"memo\": \"YES24, 러너블에서 접수\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"HLL\", \"sponsor\": null, \"instagram\": \"cityforestival.official\", \"organizer\": \"시포레\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"디스커버리 티셔츠, 디스커버리 하이삭스, 완주 메달, 레이스 팩\", \"registrationSite\": \"https://runable.me/product/19710?comp=19708\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(421,'seoul-international-ultra-trail-running-2026','seoul-international-ultra-trail-running-2026','2026 서울 100K','서울 도심과 자연을 연결해 펼쳐지는 국제 울트라 트레일 러닝 대회로, 한강과 산악 코스를 넘나들며 서울을 하나의 거대한 트레일로 경험할 수 있는 이벤트입니다. 국내외 러너들이 참가하는 글로벌 대회로, 도심의 역동성과 자연의 거친 매력을 동시에 느끼며 자신의 한계를 시험할 수 있는 도전형 레이스입니다.','트레일러닝',2000,'https://seoul100k.com','2026-09-19','2026-09-19',NULL,NULL,'2026-06-02',NULL,'서울','광화문광장',NULL,37.5725570,126.9770240,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"02-312-1998\", \"manager\": \"동아일보사\", \"sponsor\": null, \"instagram\": \"seoul100k\", \"organizer\": \"서울특별시\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://seoul100k.com\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(422,'infinite-challenge-run-gyeongju-2026','infinite-challenge-run-gyeongju-2026','2026 무한도전 RUN in 경주','2026 무한도전 RUN in 경주는 MBC 예능 무한도전의 감동과 추억을 러닝으로 이어가는 특별한 테마 마라톤입니다. 천년고도 경주의 역사와 아름다운 풍경을 배경으로 참가자들이 함께 달리며 무한도전의 의미를 되새기는 이색 러닝 이벤트입니다. 러닝과 공연, 다양한 체험 프로그램이 어우러져 팬들과 러너 모두에게 잊지 못할 추억을 선사하는 축제형 마라톤입니다.','마라톤',NULL,'https://www.instagram.com/most267_official/','2026-09-19','2026-09-19',NULL,NULL,'2026-07-30','2026-07-31','경북','경주시민운동장','경북 경주시 황성동 산 1-1',35.8599499,129.2122366,'{\"memo\": \"7월 30일 12시(선 예매), 7월 30일 20시(일반 예매), 7월 31일 10시(카카오톡 선물하기)\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"모스트267\", \"sponsor\": null, \"instagram\": \"most267_official\", \"organizer\": \"모스트267\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념 티셔츠, 반바지, 기념품\", \"registrationSite\": \"https://www.instagram.com/most267_official/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"12:00\"}'),
(423,'gyeonggi-sinmun-seaside-marathon-2026','gyeonggi-sinmun-seaside-marathon-2026','제2회 경기신문 씨사이드 마라톤대회(취소)','제2회 경기신문 씨사이드 마라톤대회는 경기신문이 주최하는 해안 러닝 축제로, 서해의 아름다운 바다를 배경으로 시원한 해안 코스를 달릴 수 있는 마라톤 대회입니다. 탁 트인 바다 풍경과 함께 기록에 도전하고, 가족과 친구, 러닝 크루가 함께 완주의 기쁨을 나눌 수 있는 특별한 레이스입니다. 초보 러너부터 마라톤 마니아까지 모두가 즐길 수 있는 수도권 대표 씨사이드 러닝 이벤트입니다.','마라톤',5000,'https://kgseasiderun.co.kr/','2026-09-19','2026-09-19','08:30:00',NULL,'2026-07-13',NULL,'인천','씨사이드파크 하늘구름광장','인천 영종구 중산동 1967-1',37.4833453,126.5678289,'{\"memo\": \"기록 경쟁 중심의 대회가 아닌 건강과 즐거운 러닝 문화를 위한 행사로 별도의 시상은 진행하지 않습니다.\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"enticket0@naver.com\", \"phone\": \"1588-2341\", \"manager\": \"경기신문\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"경기신문\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품, 간식\", \"registrationSite\": \"https://kgseasiderun.co.kr/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"14:00\"}'),
(424,'mungyeong-omija-run-2026','mungyeong-omija-run-2026','제4회 문경시 청년의 날 기념 문경 오미자런','제4회 문경시 청년의 날 기념 문경 오미자런은 문경의 대표 특산물인 오미자를 테마로 한 러닝 대회입니다. 문경종합온천 뒤 주차장을 출발해 10km와 5km 코스로 운영되며, 저녁 시간대에 문경의 지역 분위기와 함께 달릴 수 있는 시민 마라톤입니다.','마라톤',NULL,'https://omijarun.com/','2026-09-19','2026-09-19','17:00:00',NULL,'2026-07-10','2026-08-31','경북','문경종합온천 뒤 주차장','경북 문경시 문경읍 하리 394',36.7298612,128.1092235,'{\"memo\": \"전 종목 공통 집결시간 16:00. 접수는 공식 홈페이지 온라인 접수.\", \"park\": \"문경종합온천 뒤 주차장\", \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"010-2805-9016\", \"manager\": \"문경시 청년센터\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"문경시\"}, \"country\": \"KR\", \"program\": \"10km 17:00 출발, 5km 17:05 출발\", \"schedule\": null, \"souvenir\": \"번호표, 문경 오미자 키트, 완주 기념 메달, 완주 기록, 간식\", \"registrationSite\": \"https://omijarun.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(425,'blackyak-clubday-2026','blackyak-clubday-2026','제6회 블랙야크 클럽데이','블랙야크 BAC 회원들과 함께 자연 속에서 도전과 성취를 경험할 수 있는 국내 대표 아웃도어 페스티벌입니다. 트레일러닝과 팀 미션, 라이트 트레일 등 다양한 프로그램을 통해 산과 자연을 온몸으로 즐길 수 있으며, 러너와 아웃도어 마니아들이 함께 어우러지는 특별한 축제입니다.','트레일러닝',NULL,'https://bac.blackyak.com/bac/clubday2026/','2026-09-19','2026-09-19',NULL,NULL,'2026-05-06','2026-08-30','강원','엘리시안 강촌','강원 춘천시 남산면 북한강변길 688',37.8271090,127.5802630,'{\"memo\": \"추첨 : 히말라야 트레킹 (전액지원), 2027 블랙야크 트레일런 제주 참가권\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": null}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념 타올, 기념 싱글렛, 트레일러닝 캡, 리유저블백, 블랙야크 할인쿠폰\", \"registrationSite\": \"https://bac.blackyak.com/bac/clubday2026/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"15:00\"}'),
(426,'18th-cyber-territory-defense-marathon','18th-cyber-territory-defense-marathon','제18회 사이버 영토 수호 마라톤 대회','사이버 공간 속 국가 안보와 영토 주권의 중요성을 알리기 위해 개최되는 제18회 사이버 영토 수호 마라톤 대회는 여의도 한강공원 물빛무대에서 열립니다. 하프, 10km, 5km, 3km 걷기 종목으로 구성되어 있으며, 건강한 러닝과 함께 사이버 안보 의식을 되새길 수 있는 의미 있는 스포츠 축제입니다.','마라톤',3000,'https://www.cyber-run.com/','2026-09-19','2026-09-19','08:00:00',NULL,'2026-06-17','2026-08-12','서울','여의도 한강공원 물빛무대','서울특별시 영등포구 여의동 84-1',37.5322264,126.9254807,'{\"memo\": \"2026. 8. 12. (수) 13시까지 환불 가능하며 마감기한 이후 신청/변경/취소/환불 절대 불가\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"cyberrun2024@gmail.com\", \"phone\": \"070-7706-0912\", \"manager\": \"BoB정보보안연구회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"대한민국헌정회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://www.cyber-run.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": \"13:00\", \"registrationStartTime\": null}'),
(427,'just-run10-gimhae-daedong-2026','just-run10-gimhae-daedong-2026','2026 JUST RUN10 김해 대동','2026 JUST RUN10 김해 대동은 김해 대동의 탁 트인 자연을 배경으로 펼쳐지는 10K 러닝 축제입니다. 기록 단축을 노리는 러너부터 러닝을 즐기는 초보자까지 누구나 참가할 수 있으며, 10K와 5K 코스로 운영됩니다. 평탄한 코스와 안전한 운영, 다양한 경품 이벤트까지 더해져 즐거운 러닝 경험을 선사하는 하반기 대표 러닝 대회입니다. 2026년 9월 19일 개최 예정이며 10K·5K 종목으로 진행됩니다.','마라톤',3000,'https://runten.co.kr/competitions/694b75d9-2f7c-4d4e-aa20-4163c44e9c82','2026-09-19','2026-09-19','08:00:00',NULL,'2026-07-01',NULL,'경남','김해 대동생태체육공원','경남 김해시 대동면 조눌리 1-1',35.2618973,129.0034419,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"runningbreaker@naver.com\", \"phone\": \"042-710-2058\", \"manager\": \"러닝브레이커\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"전국러닝협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 공식 티셔츠, 간식\", \"registrationSite\": \"https://runten.co.kr/competitions/694b75d9-2f7c-4d4e-aa20-4163c44e9c82\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(428,'2026-gongju-baekje-marathon','2026-gongju-baekje-marathon','2026 공주백제 마라톤','금강과 공주 도심을 따라 달리는 중부권 대표 마라톤으로, 역사문화도시 공주의 풍경을 배경으로 다양한 코스를 경험할 수 있는 가을 시즌 마라톤 대회입니다.','마라톤',12000,'https://dongma.club/','2026-09-20','2026-09-20','08:00:00',NULL,NULL,NULL,'충남','공주시민운동장',NULL,36.4617540,127.1090390,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"공주시, 동아일보\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://dongma.club/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(429,'19-gapyeong-jarasum-marathon','19-gapyeong-jarasum-marathon','제19회 가평자라섬 전국마라톤대회','가평 자라섬과 북한강 일대를 따라 달리는 자연 친화형 마라톤으로, 아름다운 강변 풍경과 함께 달릴 수 있는 힐링 코스가 특징인 대회입니다. 비교적 평탄한 코스로 초보자부터 기록 도전 러너까지 모두 참여하기 좋은 전국 규모 마라톤입니다.','마라톤',5000,'https://www.gprun.com/','2026-09-20','2026-09-20','08:30:00',NULL,NULL,NULL,'경기','가평 자라섬 일원',NULL,37.8184000,127.5215000,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"yck0423@hanmail.net\", \"phone\": \"02-2647-4488, 4499\", \"manager\": \"가평군체육회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"가평군\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념티셔츠, 완주메달, 기록증, 간식 및 음료\", \"registrationSite\": \"https://www.gprun.com/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(430,'handon-run-2026','handon-run-2026','2026 한돈런','건강한 달리기와 즐거운 축제의 분위기를 함께 즐길 수 있는 2026 한돈런입니다. 남녀노소 누구나 부담 없이 참여할 수 있는 러닝 이벤트로, 완주의 기쁨과 함께 다양한 현장 프로그램과 풍성한 즐길 거리를 만날 수 있습니다. 가족, 친구, 동료와 함께 건강한 에너지를 나누며 특별한 하루를 만들어 보세요. 🏃‍♀️🐷🎉','마라톤',3000,'https://handonrun.com','2026-09-20','2026-09-20','08:30:00',NULL,'2026-07-01',NULL,'경기','하남시 미사리조정경기장','경기 하남시 덕풍동',35.5604061,127.2039156,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"emara@hanmail.net\", \"phone\": \"1566-1936\", \"manager\": \"런코리아\", \"sponsor\": null, \"instagram\": \"runkorea\", \"organizer\": \"한돈자조금관리위원회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 휠라 티셔츠, 한돈 굿즈, 한돈 도시락\", \"registrationSite\": \"https://handonrun.com\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(431,'busan-seven-bridges-marathon-2026','busan-seven-bridges-marathon-2026','2026 세븐 브릿지 투어','부산의 해양도시 상징성과 주요 교량 코스를 활용해 개최되는 국제 마라톤 대회로, 광안대교를 포함한 부산 대표 브리지 구간을 중심으로 국내외 러너가 참가하는 글로벌 브리지 테마 러닝 이벤트입니다.','사이클',5000,'https://busan7bridges.com/','2026-09-20','2026-09-20','06:30:00',NULL,'2026-06-05',NULL,'부산','부산 주요 교량 및 도심 일원','부산광역시',35.1839030,129.0741620,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"부산축제조직위원회\", \"sponsor\": null, \"instagram\": \"busan7bridges\", \"organizer\": \"부산광역시\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://busan7bridges.com/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"14:00\"}'),
(432,'ansan-marathon-2026','ansan-marathon-2026','2026 안산 마라톤 대회','2026 안산 마라톤 대회는 아름다운 서해 바다와 메타세쿼이아 숲길이 어우러진 안산 대부바다향기테마파크에서 개최되는 대표 가을 마라톤입니다. 하프, 10K, 5K 코스를 운영하며 초보 러너부터 기록에 도전하는 참가자까지 누구나 즐길 수 있습니다. 자연경관 속에서 안전하고 쾌적한 러닝을 경험할 수 있으며, 다양한 이벤트와 기념품이 함께하는 축제형 마라톤으로 많은 러너들의 사랑을 받고 있습니다.','마라톤',6000,'https://ansanrun.com/','2026-09-20','2026-09-20',NULL,NULL,'2026-07-06',NULL,'경기','대부바다향기 테마파크','경기 안산시 단원구 대부황금로 1546',37.2862759,126.5745552,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"안산시체육회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"안산시체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"https://ansanrun.com/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"09:00\"}'),
(433,'prehistoric-marathon-festival-2026','prehistoric-marathon-festival-2026','2026 선사 마라톤 축제','선사 문화의 역사와 자연을 함께 느끼며 달릴 수 있는 특별한 마라톤 축제로, 가족과 러너 모두가 함께 즐길 수 있는 지역 대표 러닝 이벤트입니다. 다양한 코스와 풍성한 프로그램으로 건강한 즐거움과 완주의 감동을 선사합니다.','마라톤',2800,'http://www.gomarathon.co.kr','2026-09-20','2026-09-20','09:00:00',NULL,'2026-06-08','2026-07-06','서울','서울 암사동 유적','서울특별시 강동구 암사동 158',37.5603760,127.1299120,'{\"memo\": \"강동구민 : 6월 08일 접수, 일반시만 : 6월 11일 접수\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"강동구육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"강동구육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 초경량 러닝자켓, 기록증\", \"registrationSite\": \"http://www.gomarathon.co.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(434,'incheon-songdo-international-marathon','incheon-songdo-international-marathon','2026 인천 송도 국제 마라톤대회','2026 인천송도국제마라톤대회는 아름다운 송도국제도시를 배경으로 펼쳐지는 대규모 러닝 축제입니다. 하프, 10km, 5km 종목으로 운영되며, 국립 인천대학교 송도캠퍼스를 출발해 쾌적한 도심과 해안 풍경을 달리는 코스를 경험할 수 있습니다. 완주메달과 기념품, 기록 서비스 등 다양한 참가 혜택이 제공되며, 초보 러너부터 기록에 도전하는 마스터즈까지 모두가 함께 즐길 수 있는 대표 가을 마라톤입니다.','마라톤',15000,'https://songdorun.net/','2026-09-20','2026-09-20',NULL,NULL,'2026-07-08',NULL,'인천','국립 인천대학교 송도캠퍼스 정문','대한민국 인천광역시 연수구 아카데미로 119',37.3749658,126.6322345,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"1866-1718\", \"manager\": \"이상커뮤니케이션즈\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"경인일보\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념품, 배번호, 완주메달, 완주간식, 온라인기록증\", \"registrationSite\": \"https://songdorun.net/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"14:00\"}'),
(435,'dongdaemun-marathon-2026','dongdaemun-marathon-2026','제15회 동대문 마라톤대회','제15회 동대문마라톤대회는 서울의 중심인 동대문 일대에서 개최되는 도심형 마라톤 행사로, 러너들이 활기찬 도시 풍경 속에서 달리며 특별한 추억을 만들 수 있는 대회입니다. 초보자부터 숙련된 러너까지 누구나 참여할 수 있도록 다양한 종목이 마련되며, 건강한 달리기 문화와 지역사회의 활력을 함께 나누는 축제의 장으로 꾸며집니다. 기록 도전과 함께 서울 도심의 매력을 만끽할 수 있는 뜻깊은 러닝 이벤트입니다.','마라톤',2900,'http://www.runddm.com','2026-09-20','2026-09-20','08:30:00',NULL,'2026-06-10','2026-08-10','서울','중랑천 제1수변공원','서울특별시 동대문구 장안동 20-6',37.5674260,127.0759990,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"동대문구육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달\", \"registrationSite\": \"http://www.runddm.com\", \"registrationStatus\": \"\", \"registrationEndTime\": \"18:00\", \"registrationStartTime\": null}'),
(436,'trans-jeju-2026','trans-jeju-2026','2026 트랜스 제주','제주의 아름다운 오름과 해안, 숲길을 배경으로 펼쳐지는 국내 대표 트레일 러닝 대회로, 자연 속에서 극한의 도전과 특별한 러닝 경험을 동시에 느낄 수 있는 이벤트입니다. 변화무쌍한 제주 자연을 온몸으로 달리며 트레일 러닝의 진정한 매력을 경험할 수 있습니다.','트레일러닝',NULL,'https://transjeju.utmb.world/ko','2026-10-02','2026-10-04',NULL,NULL,'2026-03-18',NULL,'제주','한라산',NULL,NULL,NULL,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": \"transjeju_by_utmb\", \"organizer\": null}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://transjeju.utmb.world/ko\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"17:00\"}'),
(437,'gimje-saemangeum-horizon-marathon-2026','gimje-saemangeum-horizon-marathon-2026','제25회 김제새만금 지평선 전국마라톤대회','김제의 드넓은 지평선과 새만금의 가을 풍경을 따라 달리는 전국 규모 마라톤 대회로, 평탄한 코스와 지역 축제 분위기를 함께 즐길 수 있는 전북 대표 러닝 이벤트입니다.','마라톤',5000,'http://gimjesm.co.kr/','2026-10-03','2026-10-03','09:00:00',NULL,NULL,NULL,'전북','김제시민운동장','전북특별자치도 김제시',35.8119660,126.9008140,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"063-548-0095\", \"manager\": \"김제스포츠클럽\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"김제시\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"http://gimjesm.co.kr/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(438,'jamsugyo-10k-night-run-2026','jamsugyo-10k-night-run-2026','2026 잠수교 10K 나이트런','2026 잠수교 10K 나이트런은 서울 한강의 야경을 배경으로 밤의 도심을 달리는 이색 러닝 이벤트입니다. 차량이 통제된 잠수교와 한강변을 따라 시원한 야간 러닝을 즐길 수 있으며, 화려한 도시의 불빛과 함께 특별한 완주의 감동을 경험할 수 있습니다. 러너들에게 색다른 추억을 선사하는 서울 대표 나이트 러닝 축제입니다.','마라톤',NULL,'https://runable.me/','2026-10-03','2026-10-03','16:00:00','21:00:00','2026-07-28','2026-08-14','서울','반포 달빛공원','서울 서초구 반포동 115-5',37.5113551,126.9968213,'{\"memo\": \"래플 응모 후 당첨 시 참가비를 결제하면 대회 참가가 확정, 당첨자 발표 8월 19일(수)\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"러너블\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"러너블\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념티셔츠, 야광 손목 밴드, 트래블팩, 이온젤, 마스크 팩, 게토레이\", \"registrationSite\": \"https://runable.me/product/19660?comp=19652\", \"registrationStatus\": \"\", \"registrationEndTime\": \"17:00\", \"registrationStartTime\": \"14:00\"}'),
(439,'smtown-run-club-26','smtown-run-club-26','SM타운 런 클럽 26','SMTOWN RUN CLUB 26은 음악과 러닝을 함께 즐기는 10K 러닝 이벤트입니다. 인천 영종도 왕산마리나항에서 진행되며, 10K 러닝 후 체험존, 포토존, 공연까지 이어지는 페스티벌형 러닝 대회입니다.','마라톤',NULL,'https://smtownrunclub.com/','2026-10-03','2026-10-03','08:30:00','15:30:00','2026-08-06','2026-08-13','인천','인천 영종도 왕산마리나항','인천광역시 영종구 왕산마리나길 143',37.4579700,126.3578931,'{\"memo\": \"참가 신청은 KREAM에서 진행되며 2026년 8월 6일 11시 KST 오픈.\", \"park\": \"별도 공식 주차장 없음. 유료 셔틀버스 및 대중교통 이용 권장\", \"hosts\": {\"blog\": [], \"email\": \"smtownrunclub@smtownrunclub.com\", \"phone\": null, \"manager\": \"SMRUN26 사무국 (f(x)IP)\", \"sponsor\": null, \"instagram\": \"smtown.run.club\", \"organizer\": \"SM ENTERTAINMENT\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"클럽 키트, 배번호표, 기록칩, 공연 관람\", \"registrationSite\": \"https://smtownrunclub.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"11:00\"}'),
(440,'global-6k-marathon-busan-2026','global-6k-marathon-busan-2026','2026 글로벌 6K 마라톤 부산','부산 도심과 해안 풍경을 배경으로 펼쳐지는 글로벌 6K 마라톤으로, 짧은 거리로 누구나 부담 없이 참여할 수 있는 러닝 이벤트입니다. 국내외 참가자들이 함께하는 국제형 대회로, 바다와 도시가 어우러진 부산의 매력을 느끼며 즐겁게 달릴 수 있는 축제형 러닝입니다.','마라톤',3000,'https://global6kforwater.com/frt/application/applicationOverview.do?CMPT_AREA_TYPE=6&utm_source=google&utm_medium=search_ad&utm_campaign=26Running6K&utm_term=%EC%9B%94%EB%93%9C%EB%B9%84%EC%A0%84%EA%B8%80%EB%A1%9C%EB%B2%8C6K&mcode=29082&gad_source=1&gad_campaignid=23844345007&gbraid=0AAAAADnr6LPkZe9Ofd3VG28XSov51-_Bt&gclid=CjwKCAjw2rrQBhBuEiwAarLWHRu23fXFM7x6BScol4vEfJhKlDs3ghsDwK_1sYjVXjFFqxObh65bpBoCNe4QAvD_BwE','2026-10-03','2026-10-03','09:00:00',NULL,NULL,NULL,'부산','다대포 해변공원',NULL,35.0458320,128.9676580,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"global6k@worldvision.or.kr\", \"phone\": \"070-4154-2561\", \"manager\": \"월드비전\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"월드비전\"}, \"country\": \"KR\", \"program\": \"개회식, 레이스, 쿨다운, 공연, 체험부스운영\", \"schedule\": null, \"souvenir\": \"완주메달, 티셔츠, 배번호, 파워에이드, 생수\", \"registrationSite\": \"https://global6kforwater.com/frt/application/applicationOverview.do?CMPT_AREA_TYPE=6&utm_source=google&utm_medium=search_ad&utm_campaign=26Running6K&utm_term=%EC%9B%94%EB%93%9C%EB%B9%84%EC%A0%84%EA%B8%80%EB%A1%9C%EB%B2%8C6K&mcode=29082&gad_source=1&gad_campaignid=23844345007&gbraid=0AAAAADnr6LPkZe9Ofd3VG28XSov51-_Bt&gclid=CjwKCAjw2rrQBhBuEiwAarLWHRu23fXFM7x6BScol4vEfJhKlDs3ghsDwK_1sYjVXjFFqxObh65bpBoCNe4QAvD_BwE\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(441,'wanju-trail-run-2026','wanju-trail-run-2026','제2회 완주 트레일런','아름다운 자연과 산길을 배경으로 펼쳐지는 완주의 대표 트레일 러닝 대회로, 숲과 능선을 달리며 짜릿한 도전과 힐링을 동시에 경험할 수 있는 특별한 러닝 축제입니다. 초보 러너부터 트레일 마니아까지 모두가 자연 속 러닝의 매력을 즐길 수 있습니다.','트레일러닝',NULL,'https://samsamis.com/','2026-10-03','2026-10-03','07:00:00',NULL,'2026-07-01','2026-09-20','전북','완주고산자연휴양림',NULL,35.9611440,127.2334700,'{\"memo\": \"26일(금) 13시 ~ 21시 : 배번호 배부\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"완주군체육회\", \"sponsor\": null, \"instagram\": \"samsam.is\", \"organizer\": \"완주군\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 유니폼, 상품권\", \"registrationSite\": \"https://samsamis.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": \"17:00\", \"registrationStartTime\": \"14:00\"}'),
(442,'cosmos-golden-field-marathon-2026','cosmos-golden-field-marathon-2026','2026 코스모스 황금들녘 마라톤 대회','2026 코스모스 황금들녘 마라톤 대회는 가을 코스모스와 황금빛 들녘이 어우러진 아름다운 자연 속에서 펼쳐지는 힐링형 러닝 이벤트입니다. 참가자들은 탁 트인 들판과 계절의 정취를 만끽하며 달릴 수 있으며, 가족 단위 참가자부터 러닝 동호인까지 모두가 함께 즐길 수 있는 가을 대표 마라톤 축제로 자리 잡고 있습니다. 자연의 풍경과 건강한 도전을 동시에 경험할 수 있는 특별한 대회입니다.','마라톤',7000,'https://mara1080.com/event/fcaa0bc8-1489-47c3-8fec-8e5a5c17284e','2026-10-03','2026-10-03','09:00:00',NULL,NULL,NULL,'충남','서산 스포츠테마파크',NULL,36.7270040,126.4596520,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"042-6380-1080\", \"manager\": \"서산시육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"서산시체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://mara1080.com/event/fcaa0bc8-1489-47c3-8fec-8e5a5c17284e\", \"registrationStatus\": \"접수중\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(443,'run-your-way-seoul-10k-race-2026','run-your-way-seoul-10k-race-2026','2026 Run your way SEOUL 10K RACE','2026 Run your way SEOUL 10K RACE는 서울 도심을 달리며 자신만의 속도로 러닝을 즐길 수 있는 10km 대회입니다. 기록에 도전하는 러너부터 즐겁게 완주를 목표로 하는 참가자까지, 모두가 함께 에너지를 나누는 특별한 러닝 축제입니다.','마라톤',NULL,'https://www.nbkorea.com/','2026-10-04','2026-10-04','07:30:00',NULL,'2026-08-20','2026-08-21','서울','여의도공원','서울 영등포구 여의도동 2',37.5261349,126.9223482,'{\"memo\": \"브랜드 체험 부스, 완주 후 라이브 공연, 메달 각인 서비스\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"뉴발란스\", \"sponsor\": null, \"instagram\": \"nbrc_seoul\", \"organizer\": \"뉴발란스\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 싱글렛 or 티셔츠, 러닝 양말, 협찬품\", \"registrationSite\": \"https://www.nbkorea.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": \"17:00\", \"registrationStartTime\": \"10:00\"}'),
(444,'paju-bookcity-marathon-2026','paju-bookcity-marathon-2026','2026 파주 북시티 마라톤','파주출판도시의 감성적인 풍경과 넓은 도로를 따라 달리는 특별한 러닝 이벤트로, 책과 문화가 어우러진 도시 속에서 기록 도전은 물론 가을 시즌만의 여유로운 분위기까지 함께 즐길 수 있는 파주 대표 마라톤 대회입니다.','마라톤',NULL,'https://runbookcity.com/','2026-10-04','2026-10-04','08:40:00',NULL,NULL,NULL,'경기','파주출판도시',NULL,37.7109370,126.6848340,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"파주출판문화\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"파주출판문화\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"공식기념 런닝 티셔츠, 완주기념 메달, 배번, 전자칩, 기념품\", \"registrationSite\": \"https://runbookcity.com/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(445,'dalseo-half-marathon-2026','dalseo-half-marathon-2026','제20회 달서 하프 마라톤 대회','대구 달서구 호림강나루공원에서 열리는 지역 대표 가을 마라톤 대회로, 평탄한 코스와 넓은 산업단지 도로를 활용해 기록 도전과 완주 모두에 적합한 러닝 이벤트입니다. 하프, 10km, 5km 종목으로 운영되며 지역 러너들과 전국 참가자들이 함께하는 대구 대표 하프 마라톤입니다.','마라톤',NULL,'http://www.xn--bk1bo0gn4bnwmwqvbue1qa.kr/','2026-10-04','2026-10-04','08:00:00',NULL,NULL,NULL,'대구','호림강나루공원',NULL,35.8343280,128.4844240,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"053-635-8681\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": null}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"http://www.xn--bk1bo0gn4bnwmwqvbue1qa.kr/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(446,'andong-marathon-2026','andong-marathon-2026','2026 안동 마라톤','2026 안동 마라톤은 한국 전통문화의 중심지 안동에서 열리는 지역 대표 러닝 이벤트로, 참가자들은 역사와 문화가 어우러진 코스를 달리며 안동만의 특별한 매력을 경험할 수 있습니다. 하회마을과 전통문화 도시의 분위기를 배경으로 건강한 도전과 지역 관광을 함께 즐길 수 있는 마라톤 대회입니다.','마라톤',10000,'https://admarathon.kr/','2026-10-04','2026-10-04','08:00:00',NULL,'2026-05-06','2026-10-03','경북','안동시민운동장',NULL,36.5496300,128.7244520,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"031-575-7243\", \"manager\": \"매일신문\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"매일신문\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"공식 기념품, 안내책자, 배번호, 기록칩, 완주메달, 모바일 기록증, 간식\", \"registrationSite\": \"https://admarathon.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(447,'seoul-open-marathon-2026','seoul-open-marathon-2026','2026 서울 오픈 마라톤 대회','서울 도심을 배경으로 펼쳐지는 대표 하프마라톤 대회로, 시민과 러너들이 함께 달리며 서울의 주요 명소를 경험할 수 있는 도심형 러닝 이벤트입니다.','마라톤',NULL,'https://seoulopen.or.kr/sub02/sub01_01.php','2026-10-05','2026-10-05','07:30:00',NULL,'2026-04-23','2026-05-10','서울','광화문광장',NULL,37.5726020,126.9769650,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"somarathon@naver.com\", \"phone\": \"070-7766-1238\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"서울신문\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 티셔츠, 양말\", \"registrationSite\": \"https://seoulopen.or.kr/sub02/sub01_01.php\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(448,'hankyung-seoul-marathon-2026','hankyung-seoul-marathon-2026','2026 한경 서울마라톤','2026 한경 서울마라톤은 서울 여의도공원에서 펼쳐지는 도심 러닝 축제로, 한강의 시원한 풍경과 함께 달리며 가을 러닝의 매력을 만끽할 수 있는 대회입니다. 하프, 10km, 5km 종목으로 구성되어 초보 러너부터 기록에 도전하는 러너까지 누구나 자신의 목표에 맞춰 참가할 수 있습니다. 건강한 달리기를 통해 지속 가능한 미래를 함께 만들어가는 의미 있는 마라톤으로, 서울 도심에서 특별한 러닝 경험을 선사합니다.','마라톤',7000,'https://hk-marathon.com/marathon/code/8048/','2026-10-05','2026-10-05',NULL,NULL,'2026-07-15','2026-10-04','서울','여의도공원 문화의마당','서울 영등포구 여의도동 17',37.5246307,126.9203361,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"emara@hanmail.net\", \"phone\": \"1566-193\", \"manager\": \"한경닷컴\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"한경미디어그룹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 뉴발란스 기능성 티셔츠, 뉴발란스 양말\", \"registrationSite\": \"https://hk-marathon.com/marathon/code/8048/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(449,'siheung-national-half-marathon-2026','siheung-national-half-marathon-2026','2026 시흥시 전국하프 마라톤대회','2026 시흥시 전국하프마라톤대회는 시흥시를 대표하는 전국 규모의 러닝 축제로, 거북섬 한국공학대학교 제2캠퍼스를 출발해 시화방조제를 달리는 아름다운 해안 코스가 매력입니다. 하프, 10km, 5km 종목으로 운영되며, 서해의 시원한 풍경과 가을 정취를 만끽하며 달릴 수 있는 특별한 마라톤 대회입니다.','마라톤',5000,'https://www.shmarathon.kr/shmarathon','2026-10-05','2026-10-05','09:00:00',NULL,'2026-07-22',NULL,'경기','한국공학대학교 제2캠퍼스','경기 시흥시 정왕동 2640',37.3305242,126.6894782,'{\"memo\": \"대회일인 10월 5일(월)은 대체공휴일(개천절)입니다.\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"031-575-7243\", \"manager\": \"경기일보, 시흥시육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"시흥시체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"공식 기념품, 안내책자, 배번호, 기록칩, 완주메달, 모바일 기록증, 간식\", \"registrationSite\": \"https://www.shmarathon.kr/shmarathon\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"14:00\"}'),
(450,'hongseong-marathon-2026','hongseong-marathon-2026','제26회 홍성 마라톤대회','이봉주 보스턴 제패 기념으로 열리는 충남 대표 가을 마라톤 대회로, 홍주종합경기장을 중심으로 홍성의 들판과 지역 도심을 달리는 코스가 특징입니다. 하프, 10km, 5km, 단체전까지 다양한 종목이 운영되며 기록 도전과 지역 축제 분위기를 함께 즐길 수 있는 전국 규모 러닝 이벤트입니다.','마라톤',6000,'https://amarunhs.com/','2026-10-09','2026-10-09','08:00:00',NULL,NULL,NULL,'충남','홍주종합경기장',NULL,36.6067180,126.6438400,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": null}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://amarunhs.com/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(451,'daejeon-bbangrun-2026','daejeon-bbangrun-2026','대전 빵빵런 2026','대전 빵빵런2026은 빵의 도시 대전에서 열리는 빵 테마 러닝 페스티벌입니다. 대전 엑스포시민광장을 출발해 HALF, 10K, 5K 코스로 운영되며, 완주 후 대전 대표 빵과 기념품을 받을 수 있고 지역 소외계층 아동에게 빵을 기부하는 캠페인도 함께 진행됩니다.','마라톤',NULL,'https://bbangrun.com/','2026-10-09','2026-10-10','07:00:00','12:00:00','2026-06-30','2026-09-08','대전','대전 엑스포시민광장','대전광역시 서구 둔산대로 169',36.3659250,127.3879840,'{\"memo\": \"2026년 10월 9일(금, 공휴일) 또는 10월 10일(토) 중 하루 선택 참가.\", \"park\": \"대전 엑스포시민광장 주차 가능하나 공간이 협소하여 대중교통 이용 권장\", \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"1986프로덕션\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"1986프로덕션\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"공식 티셔츠, 배번호표, 기록칩, 완주메달, 빵가방, 대전 대표 빵 5종, 음료 및 간식\", \"registrationSite\": \"https://bbangrun.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(452,'hangeul-run-2026','hangeul-run-2026','2026 한글런','2026 한글런 마라톤대회는 우리 글 한글의 아름다움과 가치를 함께 되새기며 달리는 특별한 러닝 축제입니다. 남녀노소 누구나 참여할 수 있으며, 건강한 달리기와 문화 체험을 동시에 즐길 수 있습니다. 가족, 친구와 함께 뜻깊은 추억을 만들며 한글 사랑을 나누는 특별한 시간을 만나보세요.','마라톤',13000,'https://hangeulrun.com/','2026-10-09','2026-10-09','08:00:00',NULL,'2026-07-01','2026-10-09','세종','세종중앙공원 도시축제마당',NULL,36.4925662,127.2720134,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"세종시문화관광재단\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"헤럴드경제\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://hangeulrun.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(453,'gyeongpo-marathon-2026','gyeongpo-marathon-2026','2026 경포 마라톤대회','강릉 경포호수광장과 아름다운 동해 바다를 배경으로 펼쳐지는 대표 봄철 마라톤 대회로, 경포호와 해안도로를 따라 시원한 풍경 속에서 달릴 수 있는 강원권 인기 러닝 이벤트입니다. 기록 도전과 힐링 러닝을 동시에 즐길 수 있어 초보자부터 숙련 러너까지 모두에게 사랑받는 경포 지역 대표 마라톤 축제입니다.','마라톤',NULL,'https://www.xn--289av7rnxbd06bmrc.com/','2026-10-10','2026-10-10','08:30:00',NULL,NULL,NULL,'강원','경포해변 중앙광장','강릉시 경포로 515',37.7865120,128.8916360,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"강원도민일보. 강릉시육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"강원도민일보\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://www.xn--289av7rnxbd06bmrc.com/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(454,'island-flower-national-marathon-2026','island-flower-national-marathon-2026','제9회 섬꽃 전국 마라톤 대회(취소)','제9회 섬꽃 전국 마라톤 대회는 아름다운 섬의 자연경관과 다채로운 꽃길을 배경으로 펼쳐지는 전국 규모의 힐링 러닝 이벤트입니다. 참가자들은 해안과 꽃길이 어우러진 특별한 코스를 달리며 자연의 아름다움과 러닝의 즐거움을 동시에 경험할 수 있는 특별한 마라톤 축제를 만나게 됩니다.','마라톤',6000,'https://mara1080.com/event/b43655f0-60be-4c97-ad62-d377f6586ae0','2026-10-10','2026-10-10','08:30:00',NULL,NULL,NULL,'경남','거제스포츠파크',NULL,34.8532110,128.5817180,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"거제시육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"거제시\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://mara1080.com/event/b43655f0-60be-4c97-ad62-d377f6586ae0\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(455,'jeju-windmill-run','jeju-windmill-run','2026 제주 풍차런','2026 제주 풍차런은 제주의 푸른 바다와 풍차가 어우러진 아름다운 해안 코스를 달리는 감성 러닝 페스티벌입니다. 한림수협 다목적어업인종합지원센터를 출발해 제주의 가을 바다와 풍차 풍경을 만끽할 수 있으며, 5K와 10K 코스로 초보 러너부터 기록에 도전하는 참가자까지 누구나 즐길 수 있습니다. 제주의 자연과 함께 특별한 추억을 만들 수 있는 힐링 마라톤 대회입니다','마라톤',NULL,'https://jejuwindmillrun.com/','2026-10-10','2026-10-10','09:00:00',NULL,'2026-07-08','2026-10-09','제주','한림수협 다목적어업인종합지원센터','제주특별자치도 제주시 한림읍 한림리 1328-53',33.4147331,126.2601374,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"jejuwindmillrun@gmail.com\", \"phone\": \"010-4281-4624\", \"manager\": \"수원리 새마을회\", \"sponsor\": null, \"instagram\": \"jejuwindmillrun\", \"organizer\": \"어디감수광\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념 티셔츠, 배번호, 기록칩\", \"registrationSite\": \"https://jejuwindmillrun.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"13:00\"}'),
(456,'mudeungsan-geomarathon-2026','mudeungsan-geomarathon-2026','제5회 무등산권 지오마라톤','광주 무등산권 유네스코 세계지질공원을 배경으로 펼쳐지는 자연 친화형 마라톤 대회로, 아름다운 지질 명소와 도심이 어우러진 코스를 달리며 건강과 환경의 가치를 함께 경험할 수 있는 특별한 러닝 이벤트입니다. 초보자부터 가족 참가자까지 모두가 즐길 수 있는 광주 대표 지오 러닝 축제입니다.','마라톤',1500,'https://georun.kr','2026-10-10','2026-10-10','07:00:00',NULL,NULL,NULL,'광주','금호화순스파리조트',NULL,35.1639040,127.0841080,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"마라톤세상\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"광주광역시, 전라남도\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://georun.kr\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(457,'pyeongtaek-port-marathon-2029','pyeongtaek-port-marathon-2029','2026 평택항 마라톤대회','서해안의 대표 항만인 평택항을 배경으로 펼쳐지는 2026 평택항 마라톤대회입니다. 탁 트인 바다 풍경과 항만의 역동적인 분위기를 함께 느끼며 달릴 수 있는 특별한 러닝 축제입니다. 초보 러너부터 기록 향상에 도전하는 참가자까지 누구나 즐길 수 있으며, 가족과 함께 추억을 만들 수 있는 다양한 프로그램도 마련됩니다. 🚢🏃‍♂️🌊','마라톤',8000,'https://www.ptportmarathon.com','2026-10-11','2026-10-11','09:00:00',NULL,'2026-06-08',NULL,'경기','평택항 엠에스로지스틱 일원',NULL,36.9445113,126.8634597,'{\"memo\": \"환불 신청 기간 : 7월 15일(수) 15:00까지\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"1600-3962\", \"manager\": \"경인일보\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"평택시체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://www.ptportmarathon.com\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(458,'2026-seoul-race','2026-seoul-race','2026 서울레이스','서울 도심 주요 구간을 달리는 대규모 러닝 이벤트로, 광화문과 한강 일대를 잇는 코스를 통해 도시의 랜드마크를 경험할 수 있는 대표 도심형 마라톤 대회입니다.','마라톤',12000,'https://www.seoul-race.co.kr/','2026-10-11','2026-10-11','07:30:00',NULL,'2026-05-27','2026-05-27','서울','서울광장',NULL,37.5657890,126.9779930,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": \"seoulrace\", \"organizer\": \"서울달리기 조직위원회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://www.seoul-race.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": \"21:00\", \"registrationStartTime\": \"19:00\"}'),
(459,'mbn-naju-marathon-2026','mbn-naju-marathon-2026','2026 MBN 전국 나주 마라톤 대회','영산강의 아름다운 풍경을 따라 달릴 수 있는 전남 대표 가을 마라톤 축제로, 나주에서 펼쳐지는 특별한 러닝 이벤트입니다. 다양한 종목과 쾌적한 코스를 통해 기록 도전은 물론 가족, 동호인, 초보 러너까지 모두가 함께 즐길 수 있는 전국 규모의 마라톤 대회입니다.','마라톤',10500,'https://najumarathon.com/','2026-10-11','2026-10-11','08:00:00',NULL,'2026-05-11','2026-10-10','전남','나주종합스포츠파크',NULL,35.0113060,126.7168430,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"najumarathon@gmail.com\", \"phone\": \"1666-0560\", \"manager\": \"나주시체육회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"나주시 · MBN · 매일경제\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://najumarathon.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(460,'pink-run-2026','pink-run-2026','2026 핑크런','2026 핑크런은 건강한 달리기를 통해 나눔의 가치를 실천하는 기부 마라톤 행사입니다. 가족, 친구, 연인과 함께 핑크빛 물결을 이루며 달리는 특별한 축제로, 참가비의 일부는 의미 있는 사회공헌 활동에 사용됩니다. 부담 없이 참여할 수 있는 다양한 코스와 즐거운 부대행사가 마련되어 있으며, 건강과 희망, 따뜻한 마음을 함께 나누는 뜻깊은 하루를 선사합니다.','마라톤',5000,'https://www.pinkrun.kr/','2026-10-11','2026-10-11',NULL,NULL,'2026-07-27','2026-10-10','서울','상암동 평화광장','서울 마포구 성산동 531',37.5650560,126.8962112,'{\"memo\": \"참가비는 한국유방건강재단에 전액 기부됩니다.\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"pinkrun.kbcf@gmail.com\", \"phone\": \"070-4633-1233\", \"manager\": null, \"sponsor\": null, \"instagram\": \"pinkribbon_korea\", \"organizer\": \"한국유방건강재단\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기능성 반팔 티셔츠, 서브기념품, 배번호, 기록칩, 현장 기념품\", \"registrationSite\": \"https://www.pinkrun.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(461,'cheonan-lee-bongju-marathon-2026','cheonan-lee-bongju-marathon-2026','제5회 천안 이봉주 마라톤 대회','제5회 천안 이봉주 마라톤대회는 대한민국 마라톤 영웅 이봉주의 이름을 걸고 열리는 천안 대표 러닝 축제입니다. 천안종합운동장을 중심으로 펼쳐지는 코스에서 전국의 러너들이 함께 도전과 완주의 감동을 나누며, 가족과 동호인, 엘리트 러너까지 모두가 즐길 수 있는 전국 규모의 마라톤 대회입니다.','마라톤',7000,'https://bjlee.casports.or.kr/','2026-10-11','2026-10-11','09:00:00',NULL,'2026-07-31',NULL,'충남','천안종합운동장','충남 천안시 서북구 백석동 251',36.8187938,127.1150742,'{\"memo\": \"접수 마감에 대비하여 우선 개인 신청 후 추후 단체 취합도 가능합니다.\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"1600-3962\", \"manager\": \"천안시육상연맹\", \"sponsor\": null, \"instagram\": \"casports1963\", \"organizer\": \"천안시체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"https://bjlee.casports.or.kr/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(462,'daejeon-trail-race-2026','daejeon-trail-race-2026','2026 대전 트레일레이스','2026 대전 트레일 레이스는 대전에서 열리는 트레일 러닝 행사로, 자연 속 코스를 달리며 산길 러닝의 매력을 느낄 수 있는 대회입니다.','트레일러닝',1200,'https://dtrail.co.kr','2026-10-16','2026-10-17',NULL,NULL,'2026-06-17','2026-10-15','대전','대전 중구 보문산공원로 426','대전 중구 보문산공원로 426',36.3074917,127.4205351,'{\"memo\": \"50km : 400명 / 25km : 600명 / 키즈런 : 200명, 25km(7시간 제한), 50km(13시간 제한)\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"대전광역시중구체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 성심당 순수마들렌, 완주 베스트, 티셔츠, 레이스팩\", \"registrationSite\": \"https://dtrail.co.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(463,'jeongseon-donggang-marathon-2026','jeongseon-donggang-marathon-2026','2026 정선 동강 마라톤 대회','대한민국 대표 청정 자연을 품은 동강을 따라 달리는 2026 정선 동강 마라톤대회가 강원특별자치도 정선군 동강변 일원에서 개최됩니다. 아름다운 강변 풍경과 맑은 공기를 만끽하며 달릴 수 있는 힐링 레이스로, 하프·10km·5km 종목이 운영됩니다. 자연과 함께하는 특별한 러닝 경험을 선사하는 강원권 대표 마라톤 축제입니다.','마라톤',2000,'https://jsrun.kr/index.php','2026-10-17','2026-10-17','09:00:00',NULL,'2026-06-16','2026-10-16','강원','정성군 동강변 일원','강원특별자치도 정선군 정선읍 동강로 2908',37.3617068,128.6144079,'{\"memo\": \"환불기간 7월 22일(수) 15시 까지\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"1600-3962\", \"manager\": \"로드스포츠\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"정선군\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달(컵), 기능성 티셔츠, 썬캡, 팔토시, 배번호\", \"registrationSite\": \"https://jsrun.kr/index.php\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(464,'iksan-trail-race-2026','iksan-trail-race-2026','제2회 익산 트레일레이스 2026','전북 익산의 아름다운 산길과 세계문화유산을 함께 달리는 트레일러닝 대회입니다. 제2회 익산 트레일레이스는 서동공원 마한박물관 광장을 출발해 용화산, 미륵산, 미륵사지를 순환하는 약 20km 코스로 진행됩니다. 가을 산행의 매력과 트레일러닝의 짜릿함을 동시에 경험할 수 있으며, 자연 속에서 익산의 역사와 문화를 만나는 특별한 레이스입니다','트레일러닝',300,'https://naver.me/x6JUcr0U','2026-10-17','2026-10-17','08:00:00',NULL,'2026-05-18','2026-08-22','전북','마한박물관','익산시 금마면 동고도리 534-3번지 서동공원',36.0020080,127.0578737,'{\"memo\": \"획득고도 1300M, 제한시간 5시간\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"010-3689-6565\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"익산시\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념티셔츠\", \"registrationSite\": \"https://naver.me/x6JUcr0U\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"09:00\"}'),
(465,'2026-gyeongju-international-marathon','2026-gyeongju-international-marathon','2026 경주 국제 마라톤','천년 고도 경주에서 열리는 국제 마라톤 대회로, 보문관광단지와 시내 주요 유적지를 연결하는 코스를 통해 역사와 자연을 동시에 경험할 수 있습니다. 국내외 엘리트 선수와 시민 러너가 함께 참여하는 대회로, 기록 경쟁과 관광 요소가 결합된 대표 가을 시즌 마라톤입니다.','마라톤',NULL,'https://www.gyeongjumarathon.com/','2026-10-17','2026-10-17','08:00:00',NULL,'2026-05-26',NULL,'경북','경주시민운동장',NULL,35.8602320,129.2121930,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"스포츠동아\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"경상북도, 경주시, 동아일보, 대한육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://www.gyeongjumarathon.com/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"19:00\"}'),
(466,'memorial-run-2026','memorial-run-2026','2026 119 메모리얼런','2026 메모리얼런(119 Memorial Run)은 소방관들의 숭고한 희생과 헌신을 기억하고 감사의 마음을 전하기 위해 개최되는 기부 러닝 캠페인입니다. 참가자들은 달리기를 통해 대한민국 안전을 위해 헌신한 영웅들을 추모하며, 참가비 일부는 소방가족희망나눔에 기부됩니다. 단순한 마라톤을 넘어 감사와 나눔의 가치를 함께 실천하는 뜻깊은 러닝 행사입니다.','마라톤',2000,'https://119memorial.com/','2026-10-17','2026-10-17','10:30:00',NULL,'2026-07-22','2026-08-21','세종','세종중앙공원 도시축제마당','세종특별자치시 세종동 107-121',36.4921101,127.2745415,'{\"memo\": \"사전 신청 : 7월 15일(10년 이상 장기고객), 일반 신청 : 7월 22일\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"project@bigwalk.co.kr\", \"phone\": \"070-4350-5636\", \"manager\": \"엘지유플러스\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"엘지유플러스\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기능성 티셔츠, 완주메달\", \"registrationSite\": \"https://119memorial.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"13:00\"}'),
(467,'cheongwon-life-rice-daecheongho-marathon-2026','cheongwon-life-rice-daecheongho-marathon-2026','제24회 청원생명쌀 대청호마라톤대회','청주시 문의면 대청호반 일원에서 열리는 충북 대표 가을 마라톤 대회로, 청남대와 대청호의 아름다운 자연경관을 따라 달리며 청원생명쌀 브랜드와 지역 축제의 매력을 함께 경험할 수 있는 청주 대표 러닝 이벤트입니다.','마라톤',6000,'https://race.cjsports.or.kr/01/','2026-10-17','2026-10-17','08:00:00',NULL,'2026-05-04','2026-10-16','충북','문의체육공원','충청북도 청주시 상당구 문의면',36.5144560,127.4996790,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"043-279-8029\", \"manager\": \"청주시체육회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"청주시체육회, MBC충북, K-water\"}, \"country\": \"KR\", \"program\": \"풀코스, 하프코스, 10km, 5km 건강달리기, 개회식, 시상식, 지역 특산물 행사\", \"schedule\": null, \"souvenir\": \"기념 티셔츠, 배번호, 완주 메달, 청원생명쌀\", \"registrationSite\": \"https://race.cjsports.or.kr/01/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(468,'yeoju-sejong-daewang-marathon-2026','yeoju-sejong-daewang-marathon-2026','제24회 여주 세종대왕 마라톤대회','제23회 여주세종대왕 마라톤 대회는 2026년 10월 18일 여주 현암지구공원에서 열리는 전국마라톤협회 주관 마라톤 행사입니다. 하프, 10km, 4km, 4km 여주시민, 1km 휠체어 종목으로 구성되어 기록 도전부터 가벼운 참여까지 폭넓게 즐길 수 있습니다. 선착순 7,000명 규모로 운영되며, 종목과 선택 항목에 따라 여주쌀, 폴라폴리스 자켓, 티셔츠 등 다양한 기념품 구성이 제공됩니다.','마라톤',5000,'https://mara1080.com/event/edaee6e1-0d92-4248-9927-06ed3b0abfd0','2026-10-18','2026-10-18',NULL,NULL,'2026-06-01','2026-10-17','경기','현암지구공원',NULL,37.3062600,127.6327720,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"여주시육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"여주시육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품, 자켓, 여주쌀\", \"registrationSite\": \"https://mara1080.com/event/edaee6e1-0d92-4248-9927-06ed3b0abfd0\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(469,'bukgu-sarang-marathon-22','bukgu-sarang-marathon-22','제22회 북구 사랑 마라톤 대회','대구 금호강의 아름다운 강변 코스를 따라 달리는 지역 대표 러닝 축제로, 가족과 동호인, 시민 누구나 함께 즐길 수 있는 마라톤 대회입니다. 5km와 10km 종목으로 운영되며, 가을의 시원한 강바람과 함께 건강한 달리기의 즐거움을 만끽할 수 있습니다. 완주 메달과 기념품, 다양한 경품 이벤트까지 마련되어 있어 러너들에게 특별한 추억을 선사하는 지역 스포츠 축제입니다','마라톤',1400,'http://maraton.dbsfa365.co.kr/','2026-10-18','2026-10-18',NULL,NULL,'2026-08-03',NULL,'대구','금호강 산격야영장','대구광역시 북구 산격동 1477-1',35.9097490,128.6039420,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"대구광역시 북구육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"대구광역시북구체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념 티셔츠\", \"registrationSite\": \"http://maraton.dbsfa365.co.kr/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(470,'asia-open-marathon-2026','asia-open-marathon-2026','2026 아시아 오픈 마라톤대회','아시아 러너들이 함께 모여 달리는 국제 규모의 마라톤 행사로, 다양한 국적의 참가자들과 교류하며 달릴 수 있는 글로벌 러닝 이벤트입니다. 도심과 자연을 아우르는 코스를 따라 달리며 기록 도전은 물론, 축제 같은 분위기 속에서 특별한 러닝 경험을 즐길 수 있습니다.','마라톤',15000,'https://asiarun.kr/','2026-10-18','2026-10-18','07:30:00',NULL,NULL,NULL,'서울','광화문광장',NULL,37.5726440,126.9769330,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"yck0423@hanmail.net\", \"phone\": \"02-2647-4488\", \"manager\": \"한국마라톤연맹, 서울특별시육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"아시아투데이\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 르까프 반팔 티셔츠, 르까프 스포츠양말, 여름용 팔토시, 안내책자, 기록증\", \"registrationSite\": \"https://asiarun.kr/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(471,'sejong-run-26-2026','sejong-run-26-2026','네이버웍스와 함께하는 세종런 26','네이버웍스와 함께하는 세종런 26은 2026 세종 스포츠 축제 1부 이벤트로 진행되는 러닝 대회입니다. 세종중앙공원 도시축제마당 일원에서 5km Connect Course와 10km Boost Course로 운영되며, 이응다리와 국립세종수목원 일대를 달리는 시민 마라톤입니다.','마라톤',4000,'https://sejongrun26.com/','2026-10-24','2026-10-24','07:30:00','11:00:00','2026-07-31','2026-10-23','세종','세종중앙공원','세종특별자치시 중앙공원로 60',36.4917742,127.2717369,'{\"memo\": \"만 14세 이상 참가 가능.\", \"park\": \"세종호수공원 제1주차장, 정부세종 컨벤션센터 주차장, 국립세종수목원 주차장, 이응다리 주차장\", \"hosts\": {\"blog\": [], \"email\": \"sejongrun26@gmail.com\", \"phone\": \"044-867-2825\", \"manager\": \"세종시육상연맹\", \"sponsor\": null, \"instagram\": \"sejongrun26\", \"organizer\": \"세종시육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"네이버웍스 레이스팩, 티셔츠\", \"registrationSite\": \"https://sejongrun26.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"14:00\"}'),
(472,'gtws-muju-trail-grand-final-2026','gtws-muju-trail-grand-final-2026','2026 GTWS 무주 트레일 그랜드 파이널','무주의 아름다운 산악 지형과 자연을 배경으로 펼쳐지는 글로벌 트레일 러닝 대회로, 세계 정상급 트레일 러너들과 함께 짜릿한 도전과 경쟁을 경험할 수 있는 특별한 레이스입니다. 웅장한 능선과 다양한 코스를 통해 트레일 러닝의 진정한 매력을 느낄 수 있는 그랜드 파이널 이벤트입니다.','트레일러닝',NULL,'https://mujutrail.com/','2026-10-24','2026-10-25',NULL,NULL,'2026-04-30','2026-08-20','전북','무주 덕유산 리조트 일대','전북 무주군 설천면 만선로 185 무주덕유산리조트',35.8919450,127.7344860,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": \"mujutrail.korea\", \"organizer\": null}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://mujutrail.com/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": \"18:00\", \"registrationStartTime\": \"11:00\"}'),
(473,'gamseong-run-marathon-2026','gamseong-run-marathon-2026','2026 감성런 마라톤대회','2026 감성런 마라톤대회는 달리는 즐거움과 소중한 추억을 함께 나누는 감성 러닝 축제입니다. 아름다운 코스와 감각적인 포토존, 다채로운 공연과 이벤트가 어우러져 특별한 러닝 경험을 선사합니다. 가족, 친구, 연인과 함께 여유롭게 달리며 건강과 행복을 나누고, 완주의 뿌듯함과 잊지 못할 순간을 마음에 담을 수 있는 따뜻한 마라톤 행사입니다.','마라톤',NULL,'http://xn--439a68tboh.kr/run/9000.asp','2026-10-24','2026-10-24','09:00:00',NULL,'2026-06-18','2026-09-23','서울','신정교하부육상트랙구장',NULL,37.5184157,126.8779932,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"km4219@daum.net\", \"phone\": \"1644-4219\", \"manager\": \"대한생횔체육마라톤협회\", \"sponsor\": null, \"instagram\": \"koreamarathontv\", \"organizer\": \"대한생횔체육마라톤협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기능성 티셫\", \"registrationSite\": \"http://xn--439a68tboh.kr/run/9000.asp\", \"registrationStatus\": \"\", \"registrationEndTime\": \"12:00\", \"registrationStartTime\": null}'),
(474,'gyeonggi-old-road-together-run-2026','gyeonggi-old-road-together-run-2026','2026 경기옛길 함께 RUN','2026 경기옛길 함께RUN은 경기옛길의 역사와 아름다운 자연을 함께 달리는 특별한 러닝 축제입니다. 남양주 도농체육공원에서 출발해 경기옛길을 따라 10km, 5km, 가족런 코스를 즐길 수 있으며, 초보 러너부터 가족 단위 참가자까지 모두가 함께 달릴 수 있습니다. 완주메달과 기능성 티셔츠 등 다양한 기념품과 함께 경기옛길의 매력을 온몸으로 느낄 수 있는 뜻깊은 러닝 행사입니다.','마라톤',900,'https://ggcrun.kr/new_sub01/page01.php','2026-10-24','2026-10-24','09:00:00',NULL,'2026-07-09','2026-10-23','경기','도농체육공원','경기 남양주시 다산동 4316-1',37.6079340,127.1493351,'{\"memo\": \"참가 취소는 2026년 8월 31일(월) 오후 3시까지 신청 가능\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"road42195@naver.com\", \"phone\": \"1600-3962\", \"manager\": \"경기역사문화유산원, 경기옛길센터\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"경기도\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기능성 티셔츠, 수건, 완주간식\", \"registrationSite\": \"https://ggcrun.kr/new_sub01/page01.php\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(475,'disney-run-incheon-2026','disney-run-incheon-2026','2026 디즈니런 인천','2026 디즈니런 인천은 디즈니 캐릭터와 함께 달리는 국내 대표 테마 러닝 이벤트로, 인천 상상플랫폼 일원에서 개최됩니다. 가족과 함께 즐길 수 있는 5km 코스와 러너를 위한 10km 코스로 운영되며, 한정판 메달과 굿즈, 포토존, 다양한 체험 프로그램까지 즐길 수 있는 특별한 축제형 러닝 행사입니다.','마라톤',15000,'https://disneyrunincheon2026.com/','2026-10-24','2026-10-24',NULL,NULL,'2026-08-31',NULL,'인천','인천 중구 상상플랫폼','인천광역시 중구 북성동1가 4-322',37.4762530,126.6146690,'{\"memo\": \"버추얼런 3차례 운영, 1차(6/11(목)), 2차(7/9(목)), 3차(8/6(목)), 디즈니런(8/31(월) 예정)\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"070-4705-2008\", \"manager\": \"디즈니코리아\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"디즈니코리아\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"https://disneyrunincheon2026.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(476,'yeongdeok-blue-road-korea-dulle-trail-run-2026','yeongdeok-blue-road-korea-dulle-trail-run-2026','제2회 영덕블루로드 & 코리아둘레길 트레일런','2026년 제2회 영덕블루로드 & 코리아둘레길 트레일런은 영덕 대진해수욕장을 출발 및 도착지로 하는 트레일러닝 대회입니다. 영덕블루로드와 코리아둘레길을 배경으로 24K, 18K, 6.5K 코스로 운영되며, 동해안 해안길과 숲길을 함께 즐길 수 있는 러닝 이벤트입니다.','트레일러닝',600,'https://www.ydct.org/board/notice/read/671','2026-10-24','2026-10-24','06:00:00','12:00:00','2026-07-22','2026-10-23','경북','영덕 대진해수욕장','경상북도 영덕군 영해면 영덕대게로 2840',36.5578280,129.4312471,'{\"memo\": \"24K 누적고도 1,172m, 18K 누적고도 757m\", \"park\": \"영덕 대진해수욕장 주차장(영덕군 영해면 대진리 426-20)\", \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"054-730-5860\", \"manager\": \"영덕군, 영덕문화관광재단\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"문화체육관광부, 한국관광공사, 코리아둘레길\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"영덕사랑상품권, 피니셔 기념타월, 배번호, 완주메달, 횟밥, 로컬막걸리\", \"registrationSite\": \"https://www.ydct.org/board/notice/read/671\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(477,'gwangmyeong-peace-marathon-2026','gwangmyeong-peace-marathon-2026','2026 광명 평화 마라톤대회','광명시를 대표하는 마라톤 축제인 2026 광명평화마라톤대회가 10월 25일 KTX광명역 일원에서 개최됩니다. 하프, 10km, 5km 종목으로 운영되며, 광명스피돔을 경유하는 코스를 달리며 평화와 화합의 가치를 함께 나눌 수 있는 대회입니다. 다양한 부대행사와 풍성한 참가자 혜택도 마련됩니다.','마라톤',8000,'https://gmrun.kr/','2026-10-25','2026-10-25','08:00:00',NULL,'2026-07-01',NULL,'경기','KTX 광명역','경기도 광명시 일직동 276-8',37.4165083,126.8821939,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"1600-3962\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"광명시\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"https://gmrun.kr/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"11:00\"}'),
(478,'brave-cookierun-2026','brave-cookierun-2026','2026 용감한 쿠키 RUN in 서울','용감한 쿠키와 함께 달리는 이색 러닝 이벤트로, 참가자들이 쿠키런 세계관을 직접 체험하며 즐길 수 있는 테마형 러닝 축제입니다. 다양한 미션과 포토존, 캐릭터 콘텐츠가 마련되어 있어 가족, 친구와 함께 특별한 추억을 만들 수 있습니다.','마라톤',7000,'https://runable.me/product/20032?comp=19600','2026-10-25','2026-10-25','07:30:00','13:00:00','2026-08-20','2026-09-21','서울','서울어린이대공원',NULL,NULL,NULL,'{\"memo\": \"정확한 정보는 추후 제공 예정\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"러너블\", \"sponsor\": null, \"instagram\": \"gingerbrave_dev\", \"organizer\": \"데브시스터즈\"}, \"country\": \"KR\", \"program\": null, \"schedule\": {\"06:30\": \"참가자 집결\", \"06:50\": \"대회 안내\", \"07:00\": \"워밍업\", \"07:20\": \"출발 그룹 이동\", \"07:30\": \"10K START\", \"10:00\": \"시상식\", \"18:00\": \"행사 종료\"}, \"souvenir\": \"티셔츠, 헤어밴드, 양말, 프로모션 카드, 메디힐 3종 세트\", \"registrationSite\": \"https://runable.me/product/20032?comp=19600\", \"registrationStatus\": \"\", \"registrationEndTime\": \"17:00\", \"registrationStartTime\": \"14:00\"}'),
(479,'busan-sea-marathon-2026','busan-sea-marathon-2026','2026 부산 바다 마라톤','푸른 바다를 따라 달리는 부산 바다 마라톤은 시원한 해안 풍경과 함께 달릴 수 있는 대표적인 해양 러닝 이벤트입니다. 탁 트인 바다 전망과 해풍을 만끽하며 초보 러너부터 숙련자까지 누구나 즐길 수 있으며, 부산의 아름다운 해안 매력을 온몸으로 느낄 수 있는 특별한 마라톤 대회입니다.','마라톤',12000,'https://busan.raceplan.co.kr','2026-10-25','2026-10-25','08:40:00',NULL,'2026-07-28',NULL,'부산','해운대 벡스코 야외광장(제1전시장 옥외주차장)','부산 해운대구 우동 1500',35.1691716,129.1362562,'{\"memo\": \"5km 코스 기록측정용칩 제공 없음\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"marathon@busan.com\", \"phone\": \"051-461-4046\", \"manager\": \"부산광역시육상연맹, 무브네이션\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"부산일보사\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 음료, 간식\", \"registrationSite\": \"https://busan.raceplan.co.kr\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"20:00\"}'),
(480,'cheongsong-apple-trailrun-2026','cheongsong-apple-trailrun-2026','2026 청송사과 트레일런','청정 자연과 사과의 고장 청송에서 펼쳐지는 특별한 트레일 러닝 이벤트로, 아름다운 산악 지형과 지역 대표 특산물의 매력을 함께 즐길 수 있는 이색 스포츠 축제입니다. 청송의 맑은 자연 속에서 도전과 힐링을 동시에 경험할 수 있어 트레일 러너와 자연을 사랑하는 참가자들에게 매력적인 러닝 대회입니다.','트레일러닝',3000,'https://csmarathon.co.kr/','2026-10-25','2026-10-25','09:00:00',NULL,'2026-08-01','2026-10-24','경북','청송군민운동장',NULL,36.4328690,129.0615050,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"031-575-7243\", \"manager\": \"매일신문\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"청송군\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"공식 기념품, 안내책자, 배번호, 완주메달, 행운권, 간식\", \"registrationSite\": \"https://csmarathon.co.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(481,'chuncheon-marathon-2026','chuncheon-marathon-2026','2026 춘천마라톤','춘천마라톤은 가을 춘천을 대표하는 국내 주요 마라톤 대회로, 공지천교를 출발해 의암호 순환코스를 달리는 레이스입니다. Full 코스와 10km 코스로 구성되어 기록 도전과 가을 풍경을 함께 즐기려는 러너들에게 꾸준히 사랑받고 있습니다.','마라톤',20000,'https://www.chuncheonmarathon.com/','2026-10-25','2026-10-25','09:00:00',NULL,'2026-07-14',NULL,'강원','춘천 공지천 인조구장','강원특별자치도 춘천시 이디오피아길 14',37.8746513,127.7088457,'{\"memo\": \"[ Full ] 7월 14일(화) 14:00, [ 10km ] 7월 16일(목) 14:00 접수\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"강원육상연맹\", \"sponsor\": null, \"instagram\": \"chuncheon_marathon\", \"organizer\": \"조선일보, 춘천시, 스포츠조선, 대한육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"https://www.chuncheonmarathon.com/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"14:00\"}'),
(482,'cheongdo-bansi-marathon-2026','cheongdo-bansi-marathon-2026','제19회 청도반시 전국 마라톤대회','제19회 청도반시전국마라톤대회는 2026년 10월 25일 청도공설운동장에서 열리는 전국 마라톤 대회입니다. 하프, 10km, 5.9km 건강달리기 종목으로 진행됩니다.','마라톤',3000,'https://xn--hq1bo4en6bw9cp5mzkpmgi.kr/main.php','2026-10-25','2026-10-25','09:30:00',NULL,'2026-06-01',NULL,'경북','청도공설운동장',NULL,35.6488400,128.7207810,'{\"memo\": \"마라톤 경기 후 어묵, 두부, 막걸리 등 먹거리 제공. 청도반시 2.5kg은 대회 당일 현장참가자에 한해 지급\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"1600-3949\", \"manager\": \"청도군\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"청도군\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 청도반시 2.5kg 현장 지급\", \"registrationSite\": \"https://xn--hq1bo4en6bw9cp5mzkpmgi.kr/main.php\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(483,'ulju-trail-nine-peaks-2026','ulju-trail-nine-peaks-2026','2026 울주 트레일 나인 피크','울주의 웅장한 산세와 아름다운 자연을 배경으로 펼쳐지는 국내 대표 트레일 러닝 대회로, 여러 봉우리를 넘나드는 도전적인 코스를 통해 짜릿한 성취감과 특별한 러닝 경험을 선사합니다. 자연 속에서 한계를 넘어서는 진정한 트레일 러닝의 매력을 느낄 수 있는 축제입니다.','트레일러닝',NULL,'https://www.utnp.kr/','2026-10-30','2026-11-01',NULL,NULL,'2026-04-15',NULL,'울산','영남알프스 복합웰컴센터 및 일원','울산광역시 울주군 상북면 알프스온천5길 103-8',35.5566500,129.0674540,'{\"memo\": \"9피크, 7피크, 5피크, 2피크 매진, 1피크, 키즈 트레릴 8월 접수 예정\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"UBC 울산방송\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://www.utnp.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(484,'2026-jtbc-seoul-marathon','2026-jtbc-seoul-marathon','2026 JTBC 서울마라톤','JTBC 서울마라톤은 서울 도심을 달리며 대한민국 대표 러닝 문화를 경험할 수 있는 대형 마라톤 대회입니다. 체계적인 운영과 안정적인 코스로 많은 러너들에게 사랑받고 있으며, 초보자부터 기록을 노리는 참가자까지 모두가 만족할 수 있도록 다양한 거리와 프로그램이 마련되어 있습니다. 도심의 풍경과 함께 달리는 특별한 경험을 제공합니다.','마라톤',30000,'https://marathon.jtbc.com','2026-11-01','2026-11-01','07:30:00','12:00:00',NULL,NULL,'서울','상암월드컴경기장',NULL,37.5683820,126.8972770,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"runable@joins.com\", \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"러너블\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://marathon.jtbc.com\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(485,'gimcheon-national-marathon-2026','gimcheon-national-marathon-2026','2026 김천 전국 마라톤 대회','2026 김천 전국 마라톤대회는 깊어가는 가을의 아름다운 풍경 속에서 전국의 러너들이 함께 달리는 대표 마라톤 축제입니다. 김천종합스포츠타운을 출발해 쾌적한 코스를 달리며 기록에 도전하거나 완주의 기쁨을 만끽할 수 있으며, 하프·10km·5km 종목으로 구성되어 누구나 자신의 수준에 맞게 참가할 수 있습니다. 건강한 달리기와 김천의 따뜻한 환대를 함께 경험할 수 있는 뜻깊은 대회입니다.','마라톤',5500,'http://gcmarathon.co.kr/','2026-11-01','2026-11-01','09:30:00',NULL,'2026-07-15',NULL,'경북','김천 종합스포츠타운 종합운동장','경북 김천시 삼락동 488-1',36.1415588,128.0867570,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"대일기획\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"김천시체육회, 매일신문사\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"http://gcmarathon.co.kr/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"11:00\"}'),
(486,'2nd-daejeon-shinchaeho-marathon-2026','2nd-daejeon-shinchaeho-marathon-2026','제2회 대전 신채호 마라톤대회','제2회 대전 신채호 마라톤대회는 독립운동가 신채호 선생의 숭고한 정신을 기리며 건강한 달리기 문화를 함께 만들어가는 마라톤 축제입니다. 아름다운 코스를 따라 달리며 운동의 즐거움과 완주의 성취감을 느낄 수 있으며, 가족과 친구, 동료 러너들이 함께 참여해 소중한 추억을 만들 수 있습니다. 기록 경쟁은 물론 건강과 화합의 의미를 되새기며 누구나 부담 없이 즐길 수 있는 뜻깊은 마라톤 대회입니다.','마라톤',4000,'https://www.djmarathon.co.kr/','2026-11-01','2026-11-01','08:30:00',NULL,'2026-07-10',NULL,'대전','대전 뿌리공원 잔디광장',NULL,36.2846485,127.3883847,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"042-255-7917\", \"manager\": \"대전중국육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"대전광역시중구체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 성심당 마들렌, 성심당 단팥빵, 음료, 아이스크림\", \"registrationSite\": \"https://www.djmarathon.co.kr/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(487,'muan-sunset-coastal-walking-marathon-2026','muan-sunset-coastal-walking-marathon-2026','2026 무안 해안 노을길 전국 걷기 및 마라톤 대회','2026 무안 해안 노을길 전국 걷기 및 마라톤 대회는 아름다운 서해안의 붉은 노을과 해안 풍경을 배경으로 펼쳐지는 힐링 스포츠 축제입니다. 참가자들은 탁 트인 바다와 갯벌, 해안길을 따라 걷고 달리며 자연의 아름다움을 만끽할 수 있으며, 가족과 친구, 동호인들이 함께 즐길 수 있는 건강한 화합의 장으로 마련됩니다. 바다와 노을이 어우러진 특별한 추억을 선사하는 전국 규모의 걷기·마라톤 행사입니다','마라톤',2500,'https://mara1080.com/event/d596615e-cf32-4f20-bdbe-13b633f51c4e','2026-11-01','2026-11-01','09:00:00',NULL,'2026-06-01','2026-10-30','전남','무안낙지공원',NULL,35.0044790,165.3501803,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"전국마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"무안군체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 티셔츠\", \"registrationSite\": \"https://mara1080.com/event/d596615e-cf32-4f20-bdbe-13b633f51c4e\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(488,'yeongcheon-dam-marathon-2026','yeongcheon-dam-marathon-2026','2026 영천댐 마라톤','영천댐의 아름다운 호수 풍경과 자연 속 코스를 따라 달리는 경북 대표 마라톤 대회로, 시원한 수변 경관과 쾌적한 러닝 환경을 동시에 즐길 수 있는 힐링형 스포츠 이벤트입니다. 기록 도전은 물론 가족·동호회 참가자까지 모두가 함께할 수 있는 영천 지역 대표 가을 러닝 축제입니다.','마라톤',NULL,'https://runyc.kr','2026-11-07','2026-11-07','09:00:00',NULL,'2026-09-01',NULL,'경북','영천댐공원','경북 영천시 임고면 신방로 19',36.0586600,129.0118550,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"054-331-6029\", \"manager\": \"채널경북\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"영천시육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://runyc.kr\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(489,'buyeo-goodtrae-marathon-2026','buyeo-goodtrae-marathon-2026','제15회 부여 굿뜨래 마라톤 대회','제15회 부여 굿뜨래 마라톤대회는 백제의 역사와 아름다운 백마강의 풍경을 함께 달릴 수 있는 충남 부여의 대표 마라톤 축제입니다. 구드래나루터를 출발해 자연과 문화가 어우러진 코스를 달리며, 풀코스부터 하프, 10km, 5km까지 다양한 종목으로 누구나 자신의 목표에 맞는 러닝을 즐길 수 있습니다. 깊어가는 가을, 부여의 매력과 함께 완주의 기쁨을 만끽할 수 있는 특별한 대회입니다.','마라톤',5000,'https://mara1080.com/event/ffc023fc-7a54-4610-bdd6-2bb9a1028122','2026-11-07','2026-11-07','08:30:00',NULL,'2026-06-30','2026-10-07','충남','부여 구드래나루터 선착장','충남 부여군 부여읍 구교리 420',36.2899251,126.9075480,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"jeonmahyeop@naver.com\", \"phone\": \"042-638-1080\", \"manager\": \"전국마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"부여군마라톤연합회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"https://mara1080.com/event/ffc023fc-7a54-4610-bdd6-2bb9a1028122\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(490,'purme-run-2026','purme-run-2026','2026 푸르메런','2026 푸르메런은 장애인의 재활과 자립을 응원하기 위해 열리는 기부 러닝 캠페인입니다. 참가자들의 발걸음은 장애 어린이와 청년의 치료·재활 지원으로 이어지며, 달리기를 통해 나눔의 가치를 실천하는 특별한 대회입니다. 함께 달리는 즐거움과 따뜻한 기부의 의미를 모두 경험할 수 있는 사회공헌 러닝 이벤트입니다.','마라톤',NULL,NULL,'2026-11-07','2026-11-07',NULL,NULL,NULL,NULL,'서울','서울 마포구 성산동 531','서울 마포구 성산동 531',37.5650560,126.8962112,'{\"memo\": \"아직 정확한 정보는 나오지 않았어요!\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"넥슨\", \"sponsor\": null, \"instagram\": \"purmefoundation\", \"organizer\": \"푸른메재단\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": null, \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(491,'volunteer-love-good-fun-marathon-2026','volunteer-love-good-fun-marathon-2026','제20회 자원봉사 사랑 굿펀 마라톤','제20회 자원봉사 사랑 굿펀 마라톤은 자원봉사와 나눔의 의미를 담아 서울 신정교하부육상트랙구장에서 열리는 러닝 대회입니다. 10km와 5km 코스로 운영되며, 안양천 일원을 달리는 도심형 마라톤입니다.','마라톤',NULL,'http://xn--oi2bo7bn3do4es0j56afy5b.kr/run/9000.asp?T=1','2026-11-08','2026-11-08','09:00:00',NULL,'2026-07-27','2026-10-16','서울','신정교하부육상트랙구장','서울특별시 영등포구 영등포로2길 62',37.5194497,126.8821883,'{\"memo\": \"10km 제한시간 2시간, 5km 제한시간 1시간.\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"km4219@daum.net\", \"phone\": \"1644-4219\", \"manager\": \"대한생활체육마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"대한생활체육마라톤협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념 티셔츠, 배번호, 모바일 기록증, 완주 메달, 간식\", \"registrationSite\": \"http://xn--oi2bo7bn3do4es0j56afy5b.kr/run/9000.asp?T=1\", \"registrationStatus\": \"\", \"registrationEndTime\": \"12:00\", \"registrationStartTime\": null}'),
(492,'yangsan-baenaegol-apple-run-2026','yangsan-baenaegol-apple-run-2026','2026 양산 배내골 애플 런','2026 양산 배내골 애플 런은 배내골 사과축제와 함께 열리는 러닝 행사입니다. 맑은 계곡과 푸른 산세가 어우러진 배내골을 달리며 지역 자연과 축제의 분위기를 함께 즐길 수 있습니다.','마라톤',NULL,'https://k-marathon.or.kr','2026-11-08','2026-11-08','09:00:00',NULL,'2026-06-15',NULL,'경남','배내골 일원','경상남도 양산시 원동면 장선2길 30',35.5014459,128.9963227,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"kstma0320@naver.com\", \"phone\": \"010-7766-1238\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"양산 배내골 애플런 사무국\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"https://k-marathon.or.kr\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"14:00\"}'),
(493,'pohang-marathon-championship-2026','pohang-marathon-championship-2026','2026 포항마라톤 챔피언십','포항의 해안도로와 도심 코스를 배경으로 펼쳐지는 경쟁형 마라톤 대회로, 기록 도전과 스피드를 중시하는 러너들에게 최적화된 포항 대표 챔피언십 러닝 이벤트입니다. 역동적인 도시 분위기와 동해 바다의 시원한 풍경을 함께 즐길 수 있어 전국 러너들이 주목하는 경북권 대표 마라톤 축제입니다.','마라톤',7000,'https://pohangmarathon.com/','2026-11-14','2026-11-14','09:00:00',NULL,'2026-04-13','2026-11-13','경북','영일대해상누각',NULL,36.0618510,129.3830560,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"포항시육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"KT HCN\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"대회기념품, 번호표, 안내책자, 완주메달, 기록증\", \"registrationSite\": \"https://pohangmarathon.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(494,'hyrox-seoul-2026','hyrox-seoul-2026','2026 하이록스 서울','하이록스는 러닝과 기능성 운동을 결합한 글로벌 피트니스 레이스입니다. 1km 러닝과 1개 워크아웃을 8번 반복하는 방식으로 진행되며, 개인전, 더블, 릴레이 등 다양한 방식으로 참가할 수 있습니다.','하이록스',NULL,'https://hyroxsouthkorea.com/event/hyrox-seoul/','2026-11-14','2026-11-15',NULL,NULL,'2026-05-26',NULL,'경기','킨텍스',NULL,37.6700620,126.7459870,'{\"memo\": \"🔥 오픈 직후 빠르게 마감되는 인기 대회!\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"하이록스\", \"sponsor\": null, \"instagram\": \"hyroxkor\", \"organizer\": \"하이록스\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"피니셔 패치\", \"registrationSite\": \"https://hyroxsouthkorea.com/event/hyrox-seoul/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"18:00\"}'),
(495,'jeju-citrus-international-marathon','jeju-citrus-international-marathon','2026 제주감귤 국제마라톤대회','2026 제주감귤 국제마라톤대회는 아름다운 제주 해안도로와 감귤의 고장을 달리는 국내 대표 국제 마라톤 대회입니다. 풀코스, 하프코스, 10K 종목으로 운영되며, 전국의 러너들이 제주 자연과 함께 특별한 완주를 경험할 수 있습니다. 감귤의 고장 제주에서 펼쳐지는 아름다운 코스와 풍성한 기념품, 다양한 시상이 함께하는 가을 대표 마라톤 축제입니다.','마라톤',9000,'https://marathon.ihalla.com/','2026-11-15','2026-11-15',NULL,NULL,'2026-07-06','2026-09-11','제주','조천운동장','제주특별자치도 제주시 조천읍 조천리 1176-1',33.5385450,126.6421389,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"hl@ihalla.com\", \"phone\": \"064-750-2291\", \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": null}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념 티셔츠, 양말\", \"registrationSite\": \"https://marathon.ihalla.com/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(496,'24th-gochang-dolmen-marathon','24th-gochang-dolmen-marathon','제24회 고창 고인돌 마라톤대회','유네스코 세계유산 고창 고인돌의 역사와 아름다운 자연을 배경으로 펼쳐지는 제24회 고창 고인돌 마라톤대회. 고창공설운동장을 출발해 고창의 넓은 들녘과 평화로운 농촌 풍경을 달리는 지역 대표 러닝 축제입니다. 하프, 10km, 5km 종목으로 운영되어 초보 러너부터 기록에 도전하는 참가자까지 누구나 함께 즐길 수 있습니다.','마라톤',4000,'http://www.gcrun.com','2026-11-15','2026-11-15','09:00:00',NULL,'2026-07-01','2026-08-31','전북','고창공설운동장','전북특별자치도 고창군 고창읍 월암리 316',35.4325427,126.7217260,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"063-561-5211\", \"manager\": \"고창군체육회, 고창육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"고창군체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품, 황토배기 쌀, 복분자주\", \"registrationSite\": \"http://www.gcrun.com\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(497,'sangju-gotgam-marathon-2026','sangju-gotgam-marathon-2026','제24회 상주 곶감 마라톤 대회','상주의 대표 특산물인 곶감을 테마로 펼쳐지는 역사 깊은 마라톤 대회로, 상주의 여유로운 가을 풍경 속에서 달리며 건강과 지역의 매력을 함께 느낄 수 있는 특별한 러닝 축제입니다. 다양한 종목 구성으로 초보 러너부터 마라톤 애호가까지 누구나 참여할 수 있으며, 지역 특색이 살아 있는 경북 대표 가을 마라톤 행사로 많은 러너들의 관심을 받고 있습니다.','마라톤',NULL,'https://www.mara1080.com/event/c8dc2c22-a83a-4743-9e34-c884e9809dbb','2026-11-15','2026-11-15','09:00:00',NULL,NULL,NULL,'경북','상주시민운동장',NULL,36.4323510,128.1618470,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"042-638-1080\", \"manager\": \"전국마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"전국마라톤협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념성 티셔츠, 상주 곶감, 샤인머스켓\", \"registrationSite\": \"https://www.mara1080.com/event/c8dc2c22-a83a-4743-9e34-c884e9809dbb\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(498,'garmin-run-korea-2026','garmin-run-korea-2026','2026 가민런 코리아','2026 GARMIN RUN KOREA는 러닝을 사랑하는 사람들이 한자리에 모여 함께 달리며 특별한 추억을 만드는 대회입니다. 초보 러너부터 기록 향상을 목표로 하는 참가자까지 누구나 자신의 페이스에 맞춰 도전할 수 있으며, 건강한 에너지와 러닝의 즐거움을 만끽할 수 있습니다. 달리기를 통해 새로운 목표를 세우고 성취의 기쁨을 나누며, 가을의 아름다운 풍경 속에서 잊지 못할 러닝 경험을 선사하는 축제형 마라톤입니다.','마라톤',12000,'https://runable.me/product/18977?comp=18962','2026-11-15','2026-11-15','08:00:00','14:00:00','2026-07-01','2026-07-03','경기','고양종합운동장',NULL,37.6765340,126.7430870,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"러너블\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"가민\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 싱글렛, 썬캡, 팔토시\", \"registrationSite\": \"https://runable.me/product/18977?comp=18962\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": \"17:00\", \"registrationStartTime\": \"14:00\"}'),
(499,'17th-happy-trailrun-festival','17th-happy-trailrun-festival','제17회 행복 트레일런 축제','제17회 행복 트레일런 축제는 자연 속에서 달리는 즐거움과 건강한 도전을 함께 나누는 트레일 러닝 축제입니다. 아름다운 산길과 숲길을 따라 달리며 계절의 풍경을 만끽할 수 있으며, 초보자부터 숙련된 트레일 러너까지 누구나 참여할 수 있도록 다양한 코스로 운영됩니다. 가족, 친구와 함께 특별한 추억을 만들며 자연과 하나 되는 러닝의 매력을 경험해 보세요.','트레일러닝',500,'https://happytrailrun.com','2026-11-15','2026-11-15','08:30:00',NULL,'2026-06-15','2026-09-30','서울','수서역 6번출구 광장','서울 서초구 신원동 298-1',37.4516483,127.0504116,'{\"memo\": \"참가비 전액은 소아암 어린이돕기에 기부됩니다\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"yck0423@hanmail.net\", \"phone\": \"02-2647-4488\", \"manager\": \"한국마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"아시아투데이\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념품, 기록증, 배번호,\", \"registrationSite\": \"https://happytrailrun.com\", \"registrationStatus\": \"\", \"registrationEndTime\": \"16:00\", \"registrationStartTime\": null}'),
(500,'mudeungsan-trail-run-2026','mudeungsan-trail-run-2026','2026 무등산 트레일런','광주의 대표 명산 무등산을 배경으로 펼쳐지는 트레일 러닝 대회로, 울창한 숲길과 아름다운 능선을 따라 자연의 매력을 온몸으로 느낄 수 있는 특별한 러닝 이벤트입니다. 도전적인 산악 코스와 시원한 풍경이 어우러져 트레일 러너들에게 잊지 못할 완주의 감동을 선사합니다.','트레일러닝',300,'https://www.cuk-sports.com/%EB%AC%B4%EB%93%B1%EC%82%B0-%ED%8A%B8%EB%A0%88%EC%9D%BC%EB%9F%B0-%EA%B0%9C%EC%9A%94','2026-11-15','2026-11-15',NULL,NULL,'2026-05-15','2026-11-14','광주','무등산',NULL,35.1416510,126.9321470,'{\"memo\": \"UTMB/ITRA 포인트 인증대회\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"smileman4u@naver.com\", \"phone\": null, \"manager\": \"CUK스포츠\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"CUK스포츠\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"기념품, 배번호, 완주메달\", \"registrationSite\": \"https://www.cuk-sports.com/%EB%AC%B4%EB%93%B1%EC%82%B0-%ED%8A%B8%EB%A0%88%EC%9D%BC%EB%9F%B0-%EA%B0%9C%EC%9A%94\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(501,'sejong-national-marathon-2026','sejong-national-marathon-2026','제2회 세종특별자치시 전국마라톤대회','제2회 세종특별자치시 전국마라톤대회는 2026년 11월 15일 세종특별자치시민운동장에서 열리는 전국 마라톤 행사입니다. 10km 건강코스와 5km 일반부, 5km 학생부로 구성되어 만 8세 이상 남녀가 참여할 수 있습니다. 선착순 3,000명 규모로 진행되며, 참가자에게는 배번, 기념품, 완주메달, 간식, 온라인 기록증 등이 제공됩니다. 세종 지역 러너와 전국 참가자가 함께 달리는 생활체육형 러닝 대회입니다.','마라톤',3000,'https://sjrun.com/','2026-11-15','2026-11-15','09:30:00','12:30:00','2026-06-20','2026-07-30','세종','세종특별자치시민운동장',NULL,36.5956480,127.2885250,'{\"memo\": \"접수 마감 이후에는 참가 취소 및 정보수정이 불가합니다. \", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"044-862-8601\", \"manager\": \"세종특별자치시장애인육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"세종특별자치시육상연맹\"}, \"country\": \"KR\", \"program\": \"개회식, 준비체조, 시상식, 폐회식\", \"schedule\": null, \"souvenir\": \"배번, 기념품, 완주메달, 간식, 온라인 기록증, 참가자 식권\", \"registrationSite\": \"https://sjrun.com/\", \"registrationStatus\": null, \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(502,'busan-international-marathon-2026','busan-international-marathon-2026','제28회 부산 국제 마라톤대회','제28회 부산국제마라톤대회는 부산광역시와 부산일보사가 함께하는 부산 대표 국제 마라톤으로, 전국과 해외 러너들이 함께하는 대규모 러닝 축제입니다. 광안대교와 해운대, 수영강 등 부산의 아름다운 도심과 해안 풍경을 달리며 국제대회만의 특별한 분위기를 경험할 수 있습니다. 기록 도전은 물론 부산의 매력을 만끽할 수 있는 대한민국 대표 국제 마라톤 대회입니다.','마라톤',10000,'https://kjmarathon.com','2026-11-15','2026-11-15','09:00:00',NULL,'2026-07-20',NULL,'부산','다대포해수욕장','부산 사하구 다대동',35.0465263,128.9627412,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"help@sportlink.co.kr\", \"phone\": \"1522-4897\", \"manager\": \"스포츠링크\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"국제신문\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 티셔츠, 양말, 스포츠 가방, 커피쿠폰, 음료, 간식\", \"registrationSite\": \"https://kjmarathon.com\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(503,'mbn-seoul-marathon-2026','mbn-seoul-marathon-2026','2026 MBN 서울 마라톤','2026 MBN 서울마라톤은 ‘ONE MORE STEP FORWARD’라는 슬로건 아래 펼쳐지는 도심 러닝 축제로, 서울의 매력을 달리며 기록과 도전을 함께 즐길 수 있는 마라톤 대회입니다.','마라톤',25000,'https://mbn-seoulmarathon.com/','2026-11-15','2026-11-15','07:30:00',NULL,'2026-06-22',NULL,'서울','광화문 광장',NULL,37.5725760,126.9769650,'{\"memo\": \"하프 : 6.25일 오후 2시 접수, 10KM : 6.26일 오후 2시 접수\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"MBN\", \"sponsor\": null, \"instagram\": \"mbn_marathon\", \"organizer\": \"MBN\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 티셔츠, 완주증, 기념품\", \"registrationSite\": \"https://mbn-seoulmarathon.com/\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(504,'autumn-breeze-eurunning-festa-2026','autumn-breeze-eurunning-festa-2026','2026 가을바람 유러닝 페스타','2026 가을바람 유러닝 페스타는 선선한 가을의 정취 속에서 러닝의 즐거움을 만끽할 수 있는 전국 마라톤 축제입니다. 기록에 도전하는 러너부터 여유롭게 완주를 목표로 하는 참가자까지 모두가 함께 어우러져 달리며 특별한 추억을 만들 수 있습니다. 쾌적한 코스와 체계적인 운영, 다양한 이벤트가 마련되어 있어 건강과 도전, 그리고 러닝의 즐거움을 한자리에서 경험할 수 있는 의미 있는 대회입니다.','마라톤',3000,'https://urfesta.com/','2026-11-21','2026-11-21','08:30:00',NULL,'2026-07-08','2026-11-20','경기','하남미사 경정공원','경기 하남시 덕풍동 15',37.5593159,127.2070228,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": null}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 완주간식, 참가자 선물\", \"registrationSite\": \"https://urfesta.com/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(505,'2026-incheon-marathon','2026-incheon-marathon','2026 인천 마라톤','인천의 도심과 서해 바다 풍경을 동시에 즐길 수 있는 대규모 마라톤 대회로, 청라하늘대교와 공항 인근 도로를 달리는 이색 코스가 특징입니다. 풀코스부터 10km, 5km까지 다양한 종목이 운영되어 초보자부터 기록 도전 러너까지 모두 참여할 수 있는 대표 도시형 마라톤입니다.','마라톤',20000,'https://incheonmarathon.or.kr/','2026-11-22','2026-11-22',NULL,NULL,NULL,NULL,'인천','인천아시아드주경기장',NULL,37.5478370,126.6666170,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": null}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://incheonmarathon.or.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(506,'namwon-chunhyang-marathon-2026','namwon-chunhyang-marathon-2026','2026 남원 춘향 전국 마라톤대회','춘향의 고장 남원에서 가을의 정취를 느끼며 달리는 전국 마라톤대회입니다. 남원 종합스포츠타운 운동장을 출발해 풀, 하프, 10km, 5km까지 다양한 코스로 진행되어 러너 누구나 함께 즐길 수 있습니다.','마라톤',6000,'https://mara1080.com/event/c2cec79b-c38a-4832-bf4f-7ecb499cdcd5','2026-11-28','2026-11-28','08:40:00',NULL,'2026-07-15',NULL,'전북','남원 공설운동장','전북특별자치도 남원시 월락동 248',35.4302318,127.4047351,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"jeonmahyeop@naver.com\", \"phone\": \"042-638-1080\", \"manager\": \"남원시 육상연맹, 전국마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"남원시체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기능성 티셔츠, 지역 상품권 및 마라톤화 선택\", \"registrationSite\": \"https://mara1080.com/event/c2cec79b-c38a-4832-bf4f-7ecb499cdcd5\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(507,'hangang-citizen-marathon-2026','hangang-citizen-marathon-2026','제23회 한강시민 마라톤대회','제23회 한강시민 마라톤대회는 한강공원의 아름다운 풍경을 배경으로 시민 누구나 함께 즐길 수 있는 러닝 축제입니다. 한강을 따라 펼쳐지는 코스를 달리며 건강과 도전의 즐거움을 느끼고, 가족, 친구, 러닝 크루와 함께 완주의 감동을 나눌 수 있는 대회입니다. 초보 러너부터 기록 향상을 목표로 하는 참가자까지 모두가 참여할 수 있는 한강 대표 시민 마라톤으로 꾸준한 사랑을 받고 있습니다','마라톤',NULL,'http://www.hangangmarathon.kr/','2026-12-05','2026-12-05','09:00:00',NULL,'2026-08-01','2026-10-28','서울','여의도 한강공원 너른들판','서울특별시 영등포구 여의도동 83-6',37.5267106,126.9347112,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"km4219@daum.net\", \"phone\": \"1644-4219\", \"manager\": \"대한생활체육마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"대한생활체육회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"초경량 러닝 조끼, 완주메달, 간식\", \"registrationSite\": \"http://www.hangangmarathon.kr/\", \"registrationStatus\": \"\", \"registrationEndTime\": \"12:00\", \"registrationStartTime\": null}'),
(508,'goldrun-race-2026','goldrun-race-2026','2026 골드런 레이스(취소)','2026 골드런 레이스는 충남 금산에서 열리는 특별한 러닝 축제로, 자연 속 코스를 달리며 건강과 즐거움을 함께 누릴 수 있는 마라톤입니다. 12km와 5km 코스로 구성되어 초보 러너부터 가족 참가자까지 누구나 부담 없이 참여할 수 있으며, 다양한 참가 혜택과 기념품이 준비되어 더욱 특별한 추억을 선사합니다. 금산의 아름다운 풍경을 만끽하며 활기찬 에너지를 느껴보세요.','마라톤',NULL,'https://mara1080.com/event/df4b4e7d-4fbc-4843-858c-f15c032e92cb','2026-12-05','2026-12-05','09:00:00',NULL,'2026-06-30',NULL,'충남','금산세계인삼엑스포주차장','충남 금산군 금산읍 신대리 408',36.0985949,127.5043215,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"jeonmahyeop@naver.com\", \"phone\": \"042-638-1080\", \"manager\": \"전국마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"전국마라톤협회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념 티셔츠\", \"registrationSite\": \"https://mara1080.com/event/df4b4e7d-4fbc-4843-858c-f15c032e92cb\", \"registrationStatus\": \"접수마감\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(509,'busan-bridge-marathon-2026','busan-bridge-marathon-2026','2026 부산 브릿지 마라톤','2026 부산브릿지마라톤은 부산을 대표하는 랜드마크와 아름다운 해안 풍경을 달리며 특별한 추억을 만들 수 있는 대규모 도심 마라톤입니다. 새롭게 이름을 바꾼 이번 대회는 벡스코를 출발해 부산의 상징적인 다리를 달리는 코스로 구성되어, 풀코스와 10km 종목에서 부산만의 역동적인 매력을 만끽할 수 있습니다. 바다와 도시가 어우러진 특별한 러닝 경험을 선사하는 전국 대표 마라톤 축제입니다.','마라톤',12000,'https://busanmarathon.com/','2026-12-06','2026-12-06',NULL,NULL,'2026-08-24',NULL,'부산','부산 벡스코 제1전시장','부산 해운대구 우동 1500',35.1691208,129.1362768,'{\"memo\": \"Full 5,000명, 10K 7,000명 선착순 모집\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"busanmarathon@knn.co.k\", \"phone\": \"070-4111-5620\", \"manager\": \"부산광역시육상연맹\", \"sponsor\": null, \"instagram\": \"busanmarathon.official\", \"organizer\": \"부산광역시, KNN, 대한육상연맹\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": null, \"registrationSite\": \"https://ticket.yes24.com/Perf/59670\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(510,'kakao-friends-run-2026','kakao-friends-run-2026','2026 카카오프렌즈 런','2026 카카오프렌즈 런은 카카오프렌즈 캐릭터와 함께 달리는 가족 참여형 러닝 페스티벌입니다. 러닝뿐만 아니라 다양한 체험 프로그램과 포토존, 캐릭터 이벤트가 함께 운영되어 어린이부터 성인까지 모두가 즐길 수 있는 축제형 러닝 행사입니다. 카카오프렌즈의 즐거운 감성을 담아 특별한 추억을 만들 수 있는 이색 러닝 이벤트입니다.','마라톤',11000,'https://b.kakao.com/views/kakaofriendsrun','2026-10-10','2026-10-10',NULL,NULL,'2026-08-10','2026-08-17','지역 미정','성남시 탄천종합운동장',NULL,NULL,NULL,'{\"memo\": \"참가 신청 버튼을 통한 응모 후 추첨, 당첨자는 8월 20일(목) 개별 안내\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": null, \"organizer\": \"카카오\"}, \"country\": \"KR\", \"program\": \"캐릭터 러닝, 포토존, 체험 이벤트, 완주 메달 지급\", \"schedule\": null, \"souvenir\": \"티셔츠, 러닝 캡, 런 크루 삭스, 피크닉 매트 파우치 키링, 리너스 메달 스텐드\", \"registrationSite\": \"https://b.kakao.com/views/kakaofriendsrun?t_src=x_choonsik_260804\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(511,'jeongseojin-arabaetgil-marathon-2026','jeongseojin-arabaetgil-marathon-2026','제14회 정서진아라뱃길 전국마라톤대회','제14회 정서진아라뱃길 전국마라톤대회는 인천 경인아라뱃길여객터미널 아라타워 일원에서 열리는 전국 규모의 마라톤 대회입니다. Half, 10km, 5km 세 종목으로 진행되며 총 6,000명의 참가자를 모집합니다. 경인아라뱃길을 따라 달리며 정서진의 풍경을 즐길 수 있는 러닝 대회입니다.','마라톤',6000,'https://www.jeongseojin.co.kr/','2026-10-25','2026-10-25','08:30:00',NULL,'2026-08-05','2026-09-08','인천','경인아라뱃길여객터미널 아라타워','인천광역시 서구 정서진1로 41',37.5581737,126.6078480,'{\"memo\": \"Half 참가자는 대회일 기준 만 18세 이상이어야 하며, 제한시간은 Half 3시간, 10km 2시간, 5km 1시간입니다.\", \"park\": \"주차공간이 협소하여 대중교통 이용 권장\", \"hosts\": {\"blog\": [], \"email\": \"isang102@naver.com\", \"phone\": \"1866-1718\", \"manager\": \"이상커뮤니케이션즈\", \"sponsor\": \"인천광역시 서해구, 인천광역시서해구체육회, 인천일보, 하나은행\", \"instagram\": null, \"organizer\": \"(사)인천마라톤조직위원회\"}, \"country\": \"한국\", \"program\": \"Half, 10km, 5km\", \"schedule\": {\"07:30\": \"참가자 집결\", \"08:30\": \"대회 출발\"}, \"souvenir\": \"반팔티, 양말, 배번호, 완주메달, 완주간식, 온라인기록증, 기록칩\", \"registrationSite\": \"https://www.jeongseojin.co.kr/\", \"registrationStatus\": \"접수중\", \"registrationEndTime\": \"17:00\", \"registrationStartTime\": \"14:00\"}'),
(512,'chuncheon-yonhap-marathon-2026','chuncheon-yonhap-marathon-2026','2026 춘천연합마라톤','2026 춘천연합마라톤은 강원특별자치도 춘천 엘리시안 강촌과 북한강 일원에서 펼쳐지는 러닝 대회입니다. \'하늘을 달리다\'를 테마로 Half, 10km, 5km 세 종목이 운영되며 총 8,000명의 러너가 강촌의 자연과 북한강 풍경을 따라 달립니다.','마라톤',8000,'https://www.yonma.kr/','2026-10-03','2026-10-03','09:00:00',NULL,'2026-07-16','2026-08-31','강원','엘리시안 강촌 및 북한강 일원','강원특별자치도 춘천시 남산면 백양리 29-1',37.8221451,127.5899172,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"033-244-7758\", \"manager\": \"(주)더픽트, (사)한국스카우트연맹\", \"sponsor\": \"춘천시, 춘천시체육회, 엘리시안 강촌\", \"instagram\": null, \"organizer\": \"연합뉴스, 춘천시 육상연맹\"}, \"country\": \"한국\", \"program\": null, \"schedule\": {\"08:00\": \"참가자 도착 및 출발 준비\", \"09:00\": \"Half 그룹별 순차 출발\", \"09:10\": \"10km 그룹별 순차 출발\", \"09:20\": \"5km 그룹별 순차 출발\"}, \"souvenir\": \"참가 기념품, 완주 메달, 춘천 지역 상품권 10,000원\", \"registrationSite\": \"https://www.yonma.kr/application\", \"registrationStatus\": \"접수중\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(513,'bomun-night-run-with-wally-2026','bomun-night-run-with-wally-2026','2026 보문 나이트런 with 월리','2025 APEC 정상회의 1주년을 기념해 경주 보문호 일원에서 열리는 야간 러닝 행사입니다. 인기 캐릭터 \'월리를 찾아라\'와 함께하는 특별한 나이트런으로, 아름다운 보문호의 밤 풍경을 배경으로 10km 러닝과 5km 걷기 코스가 운영됩니다.','마라톤',NULL,NULL,'2026-10-31','2026-10-31','17:00:00',NULL,NULL,NULL,'경북','보덕동 행정복지센터 옆 헬기장','경북 경주시 천군동 168-10',35.8347070,129.2874336,'{\"memo\": \"판매처 및 판매 일정은 추후 공개 예정입니다.\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"경상북도문화관광공사\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"경상북도, 경주시\"}, \"country\": \"한국\", \"program\": \"10km 러닝, 5km 걷기\", \"schedule\": {}, \"souvenir\": null, \"registrationSite\": null, \"registrationStatus\": \"접수 대기\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(514,'seoul-olympic-88run-2026','seoul-olympic-88run-2026','서울올림픽기념 마라톤대회 88RUN','서울올림픽과 패럴림픽을 기념해 하남 미사경정공원에서 열리는 국민 참여형 러닝 페스티벌입니다. 10km, 5km, 가족런을 비롯해 스포츠 전시와 체험, 이벤트 부스, 무대 프로그램과 경품 추첨 등 다양한 즐길거리가 함께 운영됩니다.','마라톤',1988,'https://88run.kr/','2026-09-12','2026-09-12','07:00:00','16:00:00','2026-08-14','2026-09-11','경기','하남 미사경정공원 일원','경기 하남시 덕풍동 15',37.5593159,127.2070228,'{\"memo\": \"\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": \"경륜경정총괄본부\", \"sponsor\": \"포카리스웨트, Heisn\", \"instagram\": null, \"organizer\": \"국민체육진흥공단\"}, \"country\": \"한국\", \"program\": \"이벤트 부스, 스포츠 전시 및 체험, 스탬프투어, 무대 프로그램, 경품 추첨\", \"schedule\": {\"07:00\": \"이벤트 부스 오픈\", \"08:00\": \"개막식 및 준비운동\", \"08:30\": \"마라톤 출발\", \"10:30\": \"마라톤 종료\", \"11:00\": \"무대 및 체험 프로그램\", \"14:30\": \"경품 추첨\", \"16:00\": \"행사 종료\"}, \"souvenir\": \"기능성 티셔츠, 완주메달, 완주간식\", \"registrationSite\": \"https://88run.kr/\", \"registrationStatus\": null, \"registrationEndTime\": null, \"registrationStartTime\": \"11:00\"}'),
(515,'busan-heritage-run-2026','busan-heritage-run-2026','2026 부산 헤리티지 런','2026 부산 헤리티지 런은 피란수도 부산의 역사와 문화유산 가치를 알리고 세계유산 등재의 의미를 시민들과 함께 나누기 위해 마련된 특별한 마라톤입니다. 부산 다대포 해수욕장을 무대로 10km와 5km 코스가 운영되며, 총 10,000명의 러너가 함께하는 대규모 러닝 행사입니다.','마라톤',10000,'https://heritagerun.co.kr/','2026-11-08','2026-11-08','08:00:00',NULL,'2026-08-25','2026-09-30','부산','다대포 해수욕장 중앙공영주차장','부산 사하구 다대동 1674',35.0477878,128.9646497,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"busan.heritage.run@gmail.com\", \"phone\": \"02-338-0344\", \"manager\": null, \"sponsor\": \"부산경찰청, 사하구청, 사하경찰서\", \"instagram\": \"heritagerun_\", \"organizer\": \"아시아경제\"}, \"country\": \"한국\", \"program\": \"10km, 5km\", \"schedule\": {}, \"souvenir\": \"티셔츠, 메달, 양말, 키링\", \"registrationSite\": \"https://heritagerun.co.kr/\", \"registrationStatus\": null, \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(516,'seoul-run-with-go-2026','seoul-run-with-go-2026','2026 SEOUL PETLYMPIC & RUN WITH GO','2026 SEOUL RUN WITH GO는 서울시 2026 SEOUL PETLYMPIC과 함께 열리는 시민 참여형 기부 러닝 캠페인입니다. 서울월드컵경기장 평화의공원 평화광장에서 10K와 5K 코스로 진행되며, 참가비로 조성된 기금은 반려동물과 돌봄이 필요한 이웃을 위한 다양한 지원 사업에 활용됩니다.','마라톤',7000,'https://runwithgo.com/runwithgo/','2026-10-24','2026-10-24','07:00:00','12:00:00','2026-08-01','2026-10-23','서울','평화의공원 평화광장','서울 마포구 성산동 531',37.5650235,126.8961841,'{\"memo\": \"참가비를 통해 조성된 기금은 반려동물을 양육하는 취약계층 가구의 의료·돌봄 및 생활 지원과 돌봄이 필요한 이웃을 위한 사업에 활용됩니다.\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": \"서울시\", \"instagram\": null, \"organizer\": \"함께하는 사랑밭\"}, \"country\": \"한국\", \"program\": \"개회식, 시상식, 부대행사 및 체험부스, 비대면 온택트 버추얼런\", \"schedule\": {\"06:30\": \"참가자 집결\", \"07:00\": \"개회식\", \"07:25\": \"출발 준비\", \"07:30\": \"10K 코스 출발\", \"07:39\": \"5K 코스 출발\", \"09:00\": \"시상식\", \"10:00\": \"부대행사 및 체험부스\"}, \"souvenir\": \"기념품 티셔츠, 완주 메달, 배번호\", \"registrationSite\": \"https://runwithgo.com/runwithgo/\", \"registrationStatus\": null, \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(517,'style-run-2026','style-run-2026','2026 STYLE RUN','2026 STYLE RUN은 롯데백화점이 선보이는 대표 러닝 페스티벌로, 패션과 러닝을 결합한 스타일런의 8번째 행사입니다. 서울 잠실 롯데월드타워 월드파크와 잠실 일대를 무대로 10K와 5K 코스가 운영되며, 자신만의 스타일과 함께 달리는 특별한 러닝 축제입니다.','마라톤',7000,'https://www.lotteon.com/','2026-10-18','2026-10-18',NULL,NULL,'2026-09-01','2026-10-17','서울','잠실 롯데월드타워 잔디광장','서울 송파구 신천동 29',37.5128281,127.1043996,'{\"memo\": \"롯데백화점 온라인 몰에서 접수\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": null, \"manager\": null, \"sponsor\": null, \"instagram\": \"digdig_activity\", \"organizer\": \"롯데백화점\"}, \"country\": \"한국\", \"program\": null, \"schedule\": {}, \"souvenir\": \"스페셜 키트, 기념티, 양말, 마사지볼\", \"registrationSite\": \"https://www.lotteon.com/\", \"registrationStatus\": null, \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(518,'save-race-2026','save-race-2026','SAVE RACE 2026','SAVE RACE 2026은 카카오뱅크와 유니세프가 함께하는 친환경 기부 러닝 대회입니다. 서울 여의도공원을 출발해 10km를 달리며, 참가비 전액은 참가자 명의로 유니세프에 기부되어 기후변화로 어려움을 겪는 미래 세대를 위해 사용됩니다.','마라톤',7000,'https://www.saverace.co.kr/non/index.do','2026-11-07','2026-11-07','07:30:00',NULL,'2026-09-01','2026-09-18','서울','여의도공원 문화의마당','서울 영등포구 여의도동 17',37.5246307,126.9203361,'{\"memo\": \" 참가비 전액은 참가자 명의로 유니세프에 기부됩니다.\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"info@saverace.co.kr\", \"phone\": \"1566-1936\", \"manager\": null, \"sponsor\": \"외교부\", \"instagram\": null, \"organizer\": \"카카오뱅크, 유니세프\"}, \"country\": \"한국\", \"program\": null, \"schedule\": {\"07:00\": \"참가자 집결\", \"07:30\": \"10K 출발\"}, \"souvenir\": \"러닝 티셔츠, 윈드브레이커, 러닝 벨트, 패커블 백, 러닝 양말, 춘식이 키링\", \"registrationSite\": \"https://www.saverace.co.kr/\", \"registrationStatus\": null, \"registrationEndTime\": \"17:00\", \"registrationStartTime\": \"10:00\"}'),
(519,'sasang-eco-marathon-2026','sasang-eco-marathon-2026','2026 전국사상에코마라톤','2026 전국사상에코마라톤은 부산 사상구 삼락생태공원 일원에서 열리는 러닝 대회입니다. 10Km 로드레이스와 5Km 건강달리기, 5Km 슬로조깅으로 구성되며 총 5,000명의 참가자가 부산의 대표 생태공원을 달리는 가을 마라톤입니다.','마라톤',5000,'https://ssecorun.co.kr/','2026-11-08','2026-11-08','10:00:00',NULL,'2026-09-01',NULL,'부산','삼락생태공원 일원','부산 사상구 삼락동 29-46',35.1691343,128.9731864,'{\"memo\": \"환불신청기간 ~ 2026년 9월 10일(목) 18:00까지\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"movenation1@naver.com\", \"phone\": \"051-310-4128\", \"manager\": \"부산광역시육상연맹\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"사상구, 사상구체육회\"}, \"country\": \"한국\", \"program\": \"10Km 로드레이스, 5Km 건강달리기, 5Km 슬로조깅\", \"schedule\": {}, \"souvenir\": null, \"registrationSite\": \"https://ssecorun.co.kr/\", \"registrationStatus\": null, \"registrationEndTime\": null, \"registrationStartTime\": \"09:00\"}'),
(520,'namdong-youth-run-2026','namdong-youth-run-2026','2026 남동청년런','2026 남동청년런은 청년의 날을 기념해 인천 남동구에서 열리는 러닝 행사입니다. 인천대공원을 무대로 10km와 6km 코스가 운영되며, 러닝과 다양한 프로그램을 함께 즐길 수 있는 청년 참여형 러닝 페스티벌입니다.','마라톤',2000,'https://namdongrun.kr/','2026-09-19','2026-09-19','07:00:00','13:00:00','2026-07-28','2026-09-01','인천','인천대공원','인천 남동구 장수동 산79',37.4565909,126.7606047,'{\"memo\": \"2026년 남동구 청년의 날을 기념해 진행되는 러닝 행사입니다.\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"hiseoour@istartuplab.co.kr\", \"phone\": \"032-710-0260\", \"manager\": \"아이스타트업랩\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"디지털조선일보\"}, \"country\": \"한국\", \"program\": \"10km, 5km\", \"schedule\": {\"07:00\": \"참가자 집결 및 접수\", \"07:30\": \"워밍업 및 스트레칭\", \"08:00\": \"5KM·10KM 본선 출발\", \"10:00\": \"청년의 날 기념식\", \"11:00\": \"플리마켓·이벤트존\", \"12:00\": \"시상 및 현장 이벤트\", \"13:00\": \"행사 종료\"}, \"souvenir\": \"스포츠 마스크, 러닝 쇼츠, 러닝백, 스포츠 암슬리브, 생수 및 음료, 간식류\", \"registrationSite\": \"https://namdongrun.kr/\", \"registrationStatus\": \"접수중\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(521,'just-run10-pocheon-2026','just-run10-pocheon-2026','2026 JUST RUN10 포천','2026 JUST RUN10 포천은 경기도 포천 종합운동장에서 열리는 러닝 대회입니다. 10km와 5km 두 종목으로 진행되며, 포천의 가을 풍경과 함께 달리기를 즐길 수 있는 러닝 행사입니다.','마라톤',3000,'https://runten.co.kr/competitions/46e731b4-252b-4dce-9634-44369aceea25','2026-10-31','2026-10-31','09:00:00',NULL,'2026-08-01','2026-10-30','경기','포천 종합운동장','경기 포천시 군내면 구읍리 691',37.8880226,127.2006414,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"runningbreaker@naver.com\", \"phone\": \"042-710-2058\", \"manager\": \"전국러닝협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"러닝브레이커\"}, \"country\": \"한국\", \"program\": \"10km, 5km\", \"schedule\": {}, \"souvenir\": \"티셔츠, 간식, 완주메달,\", \"registrationSite\": \"https://runten.co.kr/competitions/46e731b4-252b-4dce-9634-44369aceea25\", \"registrationStatus\": \"접수중\", \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(522,'just-run10-cheongju-2026','just-run10-cheongju-2026','2026 JUST RUN10 청주','2026 JUST RUN10 청주는 충북 청주 무심천체육공원 일원에서 열리는 러닝 대회입니다. 10km와 5km 두 종목으로 진행되며, 무심천을 따라 청주의 가을 풍경과 함께 달리기를 즐길 수 있는 러닝 행사입니다.','마라톤',3000,NULL,'2026-10-03','2026-10-03','08:30:00',NULL,'2026-08-01','2026-10-02','충북','청주 무심천체육공원 일원','충북 청주시 서원구 사직동',36.6392629,127.4832792,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"runningbreaker@naver.com\", \"phone\": \"042-710-2058\", \"manager\": \"전국러닝협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"러닝브레이커\"}, \"country\": \"한국\", \"program\": \"10km, 5km\", \"schedule\": {}, \"souvenir\": \"티셔츠, 간식, 완주메달\", \"registrationSite\": null, \"registrationStatus\": null, \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(523,'chungju-angseong-binaegil-marathon-2026','chungju-angseong-binaegil-marathon-2026','제20회 충주 앙성 비내길 마라톤 대회','제20회 충주 앙성 비내길 마라톤 대회는 충주 앙성온천광장에서 열리는 러닝 대회입니다. 충주의 자연을 배경으로 10km와 5km 코스를 달리며, 충주시민을 위한 5km 특별 참가 종목도 함께 운영됩니다.','마라톤',1500,'https://mara1080.com/event/380079d2-ab1c-4351-b1f2-d21ccaba5cdd','2026-10-10','2026-10-10','09:00:00',NULL,'2026-08-10','2026-10-09','충북','충주 앙성온천광장','충북 충주시 앙성면 능암리 76',37.0921481,127.8009454,'{\"memo\": \"전 종목 기록칩 사용. 걸을 수 있는 유아부터 참가 가능하며 10km는 중학생 이상 신청 가능합니다.\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"042-638-1080\", \"manager\": \"전국마라톤협회\", \"sponsor\": \"충주시, 앙성면\", \"instagram\": null, \"organizer\": \"앙성면체육회\"}, \"country\": \"한국\", \"program\": \"10km, 5km, 5km 충주시민\", \"schedule\": {\"08:00\": \"참가자 집결\", \"09:00\": \"대회 출발\"}, \"souvenir\": \"티셔츠, 완주메달, 모바일기록증\", \"registrationSite\": \"https://mara1080.com/event/380079d2-ab1c-4351-b1f2-d21ccaba5cdd\", \"registrationStatus\": null, \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(524,'running-world-10km-run-2026','running-world-10km-run-2026','달리는 세상 10km 런','달리는 세상 10km 런은 대전엑스포시민광장에서 개최되는 러닝 대회입니다. 5km와 10km 종목으로 진행되며, 10km 매니아 부문도 운영됩니다. 기록 경쟁부터 가볍게 즐기는 러닝까지 함께할 수 있는 대전 러닝 행사입니다.','마라톤',3000,'https://mara1080.com/event/0674df45-473c-4182-bed4-d15582fb8c73','2026-09-13','2026-09-13','08:30:00',NULL,'2026-07-01','2026-09-12','대전','대전 엑스포시민광장','대전 서구 만년동 396',36.3680652,127.3880857,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"042-638-1080\", \"manager\": \"전국마라톤협회\", \"sponsor\": null, \"instagram\": null, \"organizer\": \"월드런\"}, \"country\": \"한국\", \"program\": \"5km, 10km, 10km 매니아\", \"schedule\": {\"08:30\": \"대회 출발\"}, \"souvenir\": \"월드런 쇼츠 블랙 & 민트, 완주메달, 모바일기록증\", \"registrationSite\": \"https://mara1080.com/event/0674df45-473c-4182-bed4-d15582fb8c73\", \"registrationStatus\": null, \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(525,'mapo-gu-mayor-marathon-2026','mapo-gu-mayor-marathon-2026','제2회 마포구청장배 마라톤 대회','제2회 마포구청장배 마라톤 대회는 서울 마포구 평화의공원 평화광장에서 개최되는 러닝 대회입니다. 10km와 5km 종목으로 진행되며, 마포구민과 일반 참가자가 함께 도심 속 공원과 한강 주변을 달리며 러닝을 즐길 수 있는 생활체육 마라톤 행사입니다.','마라톤',2000,'https://mara1080.com/event/53b338c6-d38a-47b3-9479-080b00c6113a','2026-09-20','2026-09-20','08:00:00',NULL,'2026-06-23','2026-08-20','서울','평화의공원 평화광장','서울 마포구 성산동 531',37.5650560,126.8962112,'{\"memo\": \"전 종목 기록칩 사용. 걸을 수 있는 유아부터 참가 가능하며 10km는 중학생 이상 신청 가능합니다.\", \"park\": null, \"hosts\": {\"blog\": [], \"email\": \"jeonmahyeop@naver.com\", \"phone\": \"042-638-1080\", \"manager\": \"마포구육상연맹, 전국마라톤협회\", \"sponsor\": \"마포구청\", \"instagram\": null, \"organizer\": \"마포구체육회\"}, \"country\": \"한국\", \"program\": \"10km, 5km\", \"schedule\": {\"07:00\": \"참가자 집결\", \"08:00\": \"대회 출발\"}, \"souvenir\": \"기능성 티셔츠, 완주메달, 모바일기록증\", \"registrationSite\": \"https://mara1080.com/event/53b338c6-d38a-47b3-9479-080b00c6113a\", \"registrationStatus\": null, \"registrationEndTime\": null, \"registrationStartTime\": null}'),
(526,'ulsan-run-festa-u-run-2026','ulsan-run-festa-u-run-2026','2026 울산런페스타 U-RUN','2026 울산런페스타 U-RUN은 울산 문수국제양궁장 일원에서 열리는 대규모 러닝 페스티벌입니다. 하프, 10km, 5km 코스로 총 10,000명이 참가하며, 러닝과 함께 시상식, 경품 추첨, 애프터 파티 등 다양한 프로그램이 진행됩니다.','마라톤',10000,'https://www.ulsanrunfesta.com/','2026-10-25','2026-10-25','07:00:00','13:00:00','2026-08-19','2026-09-20','울산','울산 문수국제양궁장','울산 남구 옥동 848',35.5323135,129.2711031,'{\"memo\": null, \"park\": null, \"hosts\": {\"email\": \"contact@ulsanrunfesta.com\", \"phone\": \"052-295-7779\", \"manager\": null, \"sponsor\": null, \"instagram\": \"ulsanrunfesta\", \"organizer\": \"울산MBC\"}, \"country\": \"한국\", \"program\": \"버스킹 공연, 미니게임 & 체험존, 포토존, 경품 추첨 이벤트\", \"schedule\": {\"07:00\": \"집결 및 물품 보관\", \"08:00\": \"개회식 및 내빈 소개\", \"08:20\": \"공식 준비 운동\", \"08:30\": \"하프 A그룹 출발\", \"10:30\": \"하프 시상식, 경품 추첨\", \"11:00\": \"AFTER party\", \"13:00\": \"행사장 정리 및 폐회\"}, \"souvenir\": \"기능성 티셔츠, 완주메달, 간식 키트, 에너지젤\", \"registrationSite\": \"https://www.ulsanrunfesta.com/\", \"registrationStatus\": null, \"registrationEndTime\": null, \"registrationStartTime\": \"10:00\"}'),
(527,'2027-seoul-marathon','2027-seoul-marathon','2027 서울 마라톤','대한민국을 대표하는 국제 마라톤 대회로, 도심 한복판을 달리는 상징적인 코스를 경험할 수 있는 대회입니다. 광화문을 출발해 서울 주요 랜드마크를 지나며 약 4만 명 규모의 러너들이 함께하는 국내 최고 수준의 대회로, 세계육상연맹 플래티넘 라벨을 보유한 글로벌 마라톤입니다.','마라톤',40000,'https://seoul-marathon.com','2027-03-21','2027-03-21','07:30:00',NULL,'2026-06-01','2026-06-03','서울','광화문광장',NULL,37.5725760,126.9769650,'{\"memo\": null, \"park\": null, \"hosts\": {\"blog\": [], \"email\": null, \"phone\": \"02-312-1998\", \"manager\": null, \"sponsor\": null, \"instagram\": \"seoul_marathon\", \"organizer\": \"서울마라톤 조직위원회\"}, \"country\": \"KR\", \"program\": null, \"schedule\": null, \"souvenir\": \"완주메달, 기념품\", \"registrationSite\": \"https://seoul-marathon.com\", \"registrationStatus\": \"\", \"registrationEndTime\": null, \"registrationStartTime\": null}');

INSERT INTO fixture_courses_718 (`id`, `marathon_id`, `raw_name`, `course_type`, `price`) VALUES
(1,1,'5KM','5K',49000),
(2,1,'10KM','10K',55000),
(3,2,'5KM','5K',45000),
(4,2,'10KM','10K',50000),
(5,3,'10km','10K',40000),
(6,3,'HALF','HALF',40000),
(7,3,'5km 커플런','5K',30000),
(8,3,'5km 가족런(2인)','5K',30000),
(9,3,'5km 가족런(3인)','5K',40000),
(10,3,'5km 가족런(6인)','5K',40000),
(11,3,'5km 건강달리기','5K',25000),
(626,248,'5km','5K',30000),
(627,248,'10km','10K',50000),
(628,248,'하프','HALF',50000),
(629,249,'10KM','10K',50000),
(630,249,'HALF','HALF',60000),
(631,249,'4KM 걷기','ETC',40000),
(632,251,'5km','5K',45000),
(633,251,'10km','10K',50000),
(634,251,'HALF','HALF',55000),
(635,252,'4km','ETC',30000),
(636,252,'10km','10K',45000),
(637,252,'Full','FULL',50000),
(638,252,'Half','HALF',45000),
(639,253,'10km','10K',70000),
(640,253,'HALF','HALF',80000),
(641,254,'5km','5K',40000),
(642,254,'10km','10K',40000),
(643,255,'5KM','5K',25000),
(644,255,'10KM','10K',35000),
(645,255,'HALF','HALF',40000),
(646,256,'5km','5K',25000),
(647,256,'10km','10K',45000),
(648,256,'Full','FULL',50000),
(649,256,'Half','HALF',45000),
(650,257,'10KM','10K',40000),
(651,257,'FULL','FULL',40000),
(652,257,'HALF','HALF',40000),
(653,257,'4.2km','ETC',10000),
(654,259,'4km','ETC',30000),
(655,260,'3KM','ETC',30000),
(656,260,'5KM','5K',40000),
(657,260,'10KM','10K',45000),
(658,260,'랜선스포츠','ETC',20000),
(659,261,'4km','ETC',30000),
(660,262,'5KM','5K',20000),
(661,262,'10KM','10K',35000),
(662,262,'FULL','FULL',40000),
(663,262,'HALF','HALF',40000),
(664,262,'5KM 학생부','5K',15000),
(665,264,'4km','ETC',30000),
(666,265,'5KM','5K',20000),
(667,265,'10KM','10K',35000),
(668,265,'HALF','HALF',35000),
(669,266,'5KM','5K',35000),
(670,266,'10KM','10K',35000),
(671,267,'4km','ETC',30000),
(672,268,'10km','10K',70000),
(673,269,'4km','ETC',30000),
(674,270,'10km','10K',30000),
(675,270,'5.18km','ETC',15000),
(676,271,'5KM','5K',25000),
(677,271,'10KM','10K',45000),
(678,271,'FULL','FULL',50000),
(679,271,'HALF','HALF',45000),
(680,272,'5KM','5K',45000),
(681,273,'러닝코스','ETC',15000),
(682,275,'10km','10K',70000),
(683,276,'12k','ETC',80000),
(684,276,'24k','ETC',110000),
(685,276,'37k','ETC',140000),
(686,276,'50k','ETC',170000),
(687,277,'4km','ETC',30000),
(688,278,'5km','5K',40000),
(689,278,'10km','10K',45000),
(690,278,'5km 가족런(1인)','5K',30000),
(691,278,'5km 커플런(2인)','5K',60000),
(692,279,'4km','ETC',30000),
(693,280,'5KM','5K',25000),
(694,280,'10KM','10K',35000),
(695,280,'HALF','HALF',40000),
(696,281,'2인권','ETC',60000),
(697,281,'3인권','ETC',80000),
(698,281,'4인권','ETC',90000),
(699,282,'5km','5K',55000),
(700,282,'10km','10K',59000),
(701,283,'5KM','5K',50000),
(702,283,'10KM','10K',50000),
(703,284,'5KM','5K',15000),
(704,284,'10KM','10K',35000),
(705,284,'HALF','HALF',35000),
(706,284,'가족코스','ETC',15000),
(707,285,'더블','ETC',200000),
(708,285,'싱글','ETC',200000),
(709,285,'릴레이','ETC',200000),
(710,286,'4.82KM','ETC',0),
(711,287,'5km','5K',20000),
(712,287,'10km','10K',20000),
(713,288,'5km','5K',50000),
(714,288,'10km','10K',50000),
(715,288,'HALF','HALF',50000),
(716,289,'5KM','5K',60000),
(717,289,'10km','10K',70000),
(718,289,'HALF','HALF',70000),
(719,290,'10km-1','10K',60000),
(720,290,'10km-2','10K',50000),
(721,291,'5.18km','ETC',51800),
(722,292,'5KM','5K',40000),
(723,292,'10KM','10K',50000),
(724,292,'HALF','HALF',50000),
(725,293,'3KM','ETC',35000),
(726,293,'5KM','5K',35000),
(727,294,'5KM','5K',30000),
(728,294,'10KM','10K',30000),
(729,294,'5KM 가족런','5K',30000),
(730,295,'5KM','5K',45000),
(731,295,'10km','10K',50000),
(732,296,'10K','10K',60000),
(733,296,'22K','ETC',130000),
(734,296,'50K','ETC',170000),
(735,296,'100K','ETC',240000),
(736,297,'4KM','ETC',25000),
(737,297,'10KM','10K',45000),
(738,297,'HALF','HALF',45000),
(739,298,'10KM','10K',50000),
(740,299,'4km','ETC',30000),
(741,300,'화천DMZ랠리 명품코스','ETC',50000),
(742,301,'4km','ETC',30000),
(743,302,'5KM','5K',40000),
(744,302,'10KM','10K',45000),
(745,302,'HALF','HALF',50000),
(746,303,'5km','5K',40000),
(747,303,'10km','10K',45000),
(748,304,'챌린지(6회)','ETC',15000),
(749,304,'시그니처(1회)','ETC',15000),
(750,305,'4km','ETC',30000),
(751,306,'5KM','5K',40000),
(752,306,'10KM','10K',45000),
(753,307,'4.34km(1LAP)','ETC',75000),
(754,307,'13.04km(3LAP)','ETC',85000),
(755,307,'페스티벌 패스','ETC',30000),
(756,308,'5km','5K',45000),
(757,308,'10km','10K',50000),
(758,308,'HALF','HALF',50000),
(759,309,'5km','5K',35000),
(760,309,'7km','ETC',40000),
(761,309,'10km','10K',45000),
(762,310,'5KM','5K',45000),
(763,310,'10km','10K',50000),
(764,311,'10km','10K',60000),
(765,312,'10km','10K',50000),
(766,313,'10km','10K',55000),
(767,313,'HALF','HALF',65000),
(768,314,'5KM','5K',45000),
(769,314,'10KM','10K',50000),
(770,315,'5KM','5K',55000),
(771,315,'10KM','10K',55000),
(772,316,'5KM','5K',40000),
(773,316,'10KM','10K',55000),
(774,316,'HALF','HALF',60000),
(775,317,'5KM','5K',35000),
(776,317,'10KM','10K',40000),
(777,317,'초등이하','ETC',15000),
(778,318,'P15','ETC',55000),
(779,318,'P27','ETC',95000),
(780,318,'P37','ETC',142000),
(781,318,'P62','ETC',180000),
(782,318,'P100','ETC',240000),
(783,319,'2.1km','ETC',20000),
(784,320,'16K','ETC',60000),
(785,320,'36K','ETC',90000),
(786,321,'10km','10K',30000),
(787,322,'5km','5K',50000),
(788,322,'10km','10K',50000),
(789,322,'HALF','HALF',50000),
(790,323,'5KM','5K',20000),
(791,323,'10KM','10K',30000),
(792,323,'HALF','HALF',30000),
(793,324,'10KM','10K',70000),
(794,324,'20KM','ETC',100000),
(795,325,'4KM','ETC',35000),
(796,325,'10KM','10K',45000),
(797,325,'HALF','HALF',45000),
(798,326,'5KM','5K',50000),
(799,326,'10KM','10K',50000),
(800,326,'HALF','HALF',50000),
(801,327,'5KM','5K',40000),
(802,327,'10KM','10K',40000),
(803,327,'20KM','ETC',40000),
(804,328,'10K','10K',60000),
(805,328,'36K','ETC',100000),
(806,328,'50K','ETC',150000),
(807,328,'100K','ETC',250000),
(808,328,'100M','ETC',320000),
(809,329,'12k','ETC',50000),
(810,329,'24k','ETC',60000),
(811,329,'4.4k','ETC',15000),
(812,330,'3KM','ETC',50000),
(813,330,'5KM','5K',50000),
(814,330,'10km','10K',50000),
(815,331,'10km','10K',1),
(816,332,'5KM','5K',55000),
(817,332,'10KM','10K',65000),
(818,332,'HALF','HALF',65000),
(819,333,'10km','10K',40000),
(820,333,'full','FULL',50000),
(821,333,'half','HALF',50000),
(822,334,'5km','5K',50000),
(823,334,'10km','10K',60000),
(824,334,'HALF','HALF',70000),
(825,335,'10KM','10K',50000),
(826,336,'5km','5K',39000),
(827,337,'5KM','5K',35000),
(828,337,'10KM','10K',40000),
(829,337,'HALF','HALF',50000),
(830,338,'5KM','5K',40000),
(831,338,'10KM','10K',50000),
(832,338,'HALF','HALF',50000),
(833,339,'5KM','5K',50000),
(834,339,'11KM','ETC',50000),
(835,339,'11KM 커플런','ETC',100000),
(836,340,'5KM','5K',45000),
(837,340,'10KM','10K',50000),
(838,341,'SKY Run','ETC',80000),
(839,341,'SKY Half','ETC',110000),
(840,341,'SKY Marathon','ETC',150000),
(841,342,'10KM','10K',75000),
(842,343,'5KM','5K',40000),
(843,343,'10KM','10K',50000),
(844,343,'HALF','HALF',50000),
(845,344,'10K','10K',70000),
(846,344,'30K','ETC',130000),
(847,345,'5KM','5K',35000),
(848,345,'10KM','10K',40000),
(849,345,'HALF','HALF',40000),
(850,346,'5KM','5K',50000),
(851,346,'10KM','10K',70000),
(852,346,'FULL','FULL',80000),
(853,346,'HALF','HALF',70000),
(854,347,'5KM','5K',25000),
(855,347,'10KM','10K',35000),
(856,347,'5KM(학생)','5K',20000),
(857,348,'5KM','5K',79000),
(858,348,'10KM','10K',79000),
(859,348,'HALF','HALF',79000),
(860,349,'10km','10K',35000),
(861,350,'5KM','5K',40000),
(862,350,'10KM','10K',45000),
(863,351,'5KM','5K',25000),
(864,351,'10KM','10K',35000),
(865,351,'HALF','HALF',35000),
(866,352,'5KM','5K',40000),
(867,352,'10KM','10K',50000),
(868,352,'HALF','HALF',60000),
(869,353,'5KM','5K',45000),
(870,353,'10KM','10K',45000),
(871,354,'6k','ETC',40000),
(872,355,'5KM','5K',50000),
(873,355,'10KM','10K',50000),
(874,355,'HALF','HALF',50000),
(875,356,'3KM','ETC',50000),
(876,356,'5KM','5K',50000),
(877,356,'8KM','ETC',50000),
(878,357,'5KM','5K',30000),
(879,357,'10KM','10K',40000),
(880,357,'HALF','HALF',40000),
(881,358,'5KM','5K',50000),
(882,358,'10KM','10K',50000),
(883,358,'HALF','HALF',50000),
(884,359,'3KM','ETC',30000),
(885,359,'5KM','5K',50000),
(886,359,'10KM','10K',50000),
(887,360,'5KM','5K',77000),
(888,360,'10KM','10K',88000),
(889,361,'12k','ETC',110000),
(890,361,'20k','ETC',80000),
(891,362,'5KM','5K',50000),
(892,362,'10KM','10K',50000),
(893,362,'HALF','HALF',50000),
(894,363,'7km','ETC',50000),
(895,363,'14km','ETC',60000),
(896,364,'19K','ETC',50000),
(897,364,'1박2일','ETC',70000),
(898,365,'5KM','5K',60000),
(899,365,'10KM','10K',65000),
(900,366,'5KM','5K',50000),
(901,366,'10KM','10K',50000),
(902,367,'5K','5K',50000),
(903,367,'10K','10K',60000),
(904,368,'5KM','5K',50000),
(905,368,'10KM','10K',50000),
(906,368,'HALF','HALF',50000),
(907,369,'3.8KM','ETC',25000),
(908,369,'7.87KM','ETC',35000),
(909,369,'15.38KM','ETC',40000),
(910,370,'17.5KM','ETC',100000),
(911,371,'10KM','10K',50000),
(912,371,'성인 버티컬 900m','ETC',50000),
(913,371,'키즈 버티컬 300m','ETC',50000),
(914,372,'4KM','ETC',15000),
(915,372,'8KM','ETC',15000),
(916,372,'12KM','ETC',15000),
(917,372,'24KM','ETC',15000),
(918,372,'FULL','FULL',20000),
(919,373,'아쿠아슬론','ETC',120000),
(920,374,'27KM','ETC',599000),
(921,374,'40KM','ETC',599000),
(922,375,'5km','5K',35000),
(923,375,'10km','10K',40000),
(924,375,'하프코스','HALF',45000),
(925,376,'18km','ETC',90000),
(926,377,'7K','ETC',65000),
(927,377,'17K','ETC',115000),
(928,377,'28K','ETC',138000),
(929,378,'14k','ETC',46000),
(930,378,'22k','ETC',54000),
(931,378,'42k','FULL',62000),
(932,379,'10km','10K',50000),
(933,380,'S(special) Plus','ETC',130000),
(934,380,'A-F 일반그룹','ETC',60000),
(935,380,'S(special) 그룹','ETC',80000),
(936,381,'개인 1.7Km','ETC',50000),
(937,381,'단체 2Km + 1.7Km','ETC',100000),
(938,382,'8.15KM','ETC',60000),
(939,383,'8.15KM','ETC',81500),
(940,384,'5km','5K',50000),
(941,384,'10km','10K',50000),
(942,385,'43K','ETC',120000),
(943,385,'85K','ETC',180000),
(944,386,'13K','ETC',59000),
(945,386,'37K','ETC',109000),
(946,387,'10KM','10K',40000),
(947,387,'HALF','HALF',50000),
(948,388,'13K','ETC',75000),
(949,388,'22K','ETC',95000),
(950,389,'5km','5K',30000),
(951,389,'10km','10K',50000),
(952,390,'10K','10K',75000),
(953,390,'44K','ETC',125000),
(954,390,'20.18K','ETC',100000),
(955,391,'6KM','ETC',55000),
(956,391,'10KM','10K',55000),
(957,392,'102KM','ETC',80000),
(958,393,'10km','10K',40000),
(959,393,'FULL','FULL',50000),
(960,393,'HALF','HALF',45000),
(961,393,'걷기','ETC',30000),
(962,394,'15K','ETC',75000),
(963,394,'24K','ETC',125000),
(964,394,'50K','ETC',180000),
(965,394,'32K-T','ETC',145000),
(966,394,'32K-U','ETC',145000),
(967,395,'10KM','10K',64900),
(968,396,'5KM','5K',45000),
(969,396,'10KM','10K',50000),
(970,397,'5KM','5K',50000),
(971,397,'10KM','10K',50000),
(972,398,'11KM','ETC',80000),
(973,398,'HALF','HALF',70000),
(974,399,'5KM','5K',50000),
(975,399,'10KM','10K',50000),
(976,399,'HALF','HALF',50000),
(977,400,'5km','5K',40000),
(978,400,'10km','10K',50000),
(979,400,'HALF','HALF',50000),
(980,400,'3km 가족런','ETC',30000),
(981,401,'5KM','5K',25000),
(982,401,'10KM','10K',40000),
(983,401,'HALF','HALF',40000),
(984,402,'4km','ETC',40000),
(985,402,'8km','ETC',50000),
(986,403,'5KM','5K',30000),
(987,403,'10KM','10K',45000),
(988,403,'5KM(마라톤화)','5K',79000),
(989,403,'10KM(마라톤화)','10K',79000),
(990,404,'SKY Run','ETC',80000),
(991,404,'SKY Half','ETC',110000),
(992,405,'5km','5K',40000),
(993,405,'10km','10K',45000),
(994,405,'HALF','HALF',50000),
(995,406,'16K','ETC',90000),
(996,406,'25K','ETC',110000),
(997,406,'40K','ETC',130000),
(998,406,'65K','ETC',190000),
(999,406,'100K','ETC',240000),
(1000,407,'3km','ETC',25000),
(1001,407,'5km','5K',30000),
(1002,407,'10km','10K',45000),
(1003,407,'HALF','HALF',45000),
(1004,407,'3km 걷기','ETC',10000),
(1005,408,'5KM','5K',45000),
(1006,408,'10KM','10K',45000),
(1007,409,'10KM','10K',50000),
(1008,410,'5km','5K',45000),
(1009,410,'10km','10K',50000),
(1010,411,'사과 16K','ETC',50000),
(1011,411,'오미자 5K','ETC',50000),
(1012,411,'토마토 10K','ETC',50000),
(1013,411,'장수군민, 학생','ETC',25000),
(1014,412,'12K','ETC',79000),
(1015,412,'20K','ETC',99000),
(1016,412,'30K','ETC',119000),
(1017,413,'5KM','5K',45000),
(1018,413,'10KM','10K',50000),
(1019,413,'HALF','HALF',50000),
(1020,413,'걷기','ETC',45000),
(1021,414,'5KM','5K',35000),
(1022,414,'10KM','10K',40000),
(1023,414,'HALF','HALF',50000),
(1024,415,'5km','5K',45000),
(1025,415,'10km','10K',50000),
(1026,415,'HALF','HALF',50000),
(1027,416,'5KM','5K',40000),
(1028,416,'10KM','10K',45000),
(1029,416,'HALF','HALF',45000),
(1030,417,'10KM','10K',70000),
(1031,417,'HALF','HALF',80000),
(1032,418,'JTR 5','ETC',60000),
(1033,418,'JTR 20','ETC',120000),
(1034,418,'JTR 100','ETC',250000),
(1035,418,'JTR 38P','ETC',150000),
(1036,418,'JTR 40J','ETC',160000),
(1037,418,'JTR Miler','ETC',330000),
(1038,418,'JTR Miler Relay','ETC',250000),
(1039,419,'4km','ETC',30000),
(1040,419,'10km','10K',45000),
(1041,419,'HALF','HALF',45000),
(1042,420,'RUN PACKAGE','ETC',69000),
(1043,420,'RUN & FIT PACKAGE','ETC',89000),
(1044,421,'20K','ETC',250000),
(1045,421,'50K','ETC',150000),
(1046,421,'100K','ETC',70000),
(1047,422,'10KM','10K',99900),
(1048,422,'HALF','HALF',119900),
(1049,423,'5KM','5K',50000),
(1050,423,'10KM','10K',50000),
(1051,423,'HALF','HALF',50000),
(1052,424,'5km','5K',40000),
(1053,424,'10km','10K',40000),
(1054,425,'트레일런','ETC',100000),
(1055,425,'라이트트레일','ETC',80000),
(1056,425,'팀써밋 챌린지','ETC',80000),
(1057,426,'5KM','5K',35000),
(1058,426,'10KM','10K',50000),
(1059,426,'HALF','HALF',50000),
(1060,427,'5KM','5K',45000),
(1061,427,'10KM','10K',50000),
(1062,428,'10KM','10K',50000),
(1063,428,'32KM','ETC',70000),
(1064,428,'FULL','FULL',70000),
(1065,428,'HALF','HALF',60000),
(1066,429,'5KM','5K',40000),
(1067,429,'10KM','10K',45000),
(1068,429,'HALF','HALF',50000),
(1069,429,'10KM 커플런','10K',45000),
(1070,429,'4.2KM 패밀리런','ETC',35000),
(1071,430,'6KM','ETC',50000),
(1072,430,'10KM','10K',50000),
(1073,431,'77KM','ETC',80000),
(1074,432,'5KM','5K',25000),
(1075,432,'10KM','10K',40000),
(1076,432,'HALF','HALF',40000),
(1077,433,'5KM','5K',30000),
(1078,433,'10KM','10K',30000),
(1079,433,'HALF','HALF',30000),
(1080,433,'5KM 걷기','5K',30000),
(1081,434,'5KM','5K',50000),
(1082,434,'10KM','10K',55000),
(1083,434,'HALF','HALF',55000),
(1084,435,'5KM','5K',40000),
(1085,435,'10KM','10K',50000),
(1086,435,'HALF','HALF',50000),
(1087,436,'20KM','ETC',120000),
(1088,436,'60KM','ETC',220000),
(1089,436,'104KM','ETC',300000),
(1090,436,'148KM','ETC',380000),
(1091,437,'5KM','5K',25000),
(1092,437,'10KM','10K',45000),
(1093,437,'HALF','HALF',45000),
(1094,438,'10KM','10K',80000),
(1095,439,'10K','10K',89000),
(1096,440,'6K','ETC',40000),
(1097,442,'5KM','5K',25000),
(1098,442,'10KM','10K',45000),
(1099,442,'HALF','HALF',45000),
(1100,443,'10KM','10K',80000),
(1101,443,'SC Rebel 패키지','ETC',259000),
(1102,443,'쉐이크아웃런 패키지','ETC',259000),
(1103,444,'3KM','ETC',30000),
(1104,444,'5KM','5K',50000),
(1105,444,'10km','10K',60000),
(1106,446,'5KM','5K',30000),
(1107,446,'10KM','10K',50000),
(1108,446,'FULL','FULL',60000),
(1109,446,'HALF','HALF',50000),
(1110,447,'10KM','10K',60000),
(1111,447,'HALF','HALF',80000),
(1112,448,'5KM','5K',60000),
(1113,448,'10KM','10K',70000),
(1114,448,'HALF','HALF',80000),
(1115,449,'5KM','5K',20000),
(1116,449,'10KM','10K',35000),
(1117,449,'HALF','HALF',35000),
(1118,450,'10KM','10K',45000),
(1119,450,'HALF','HALF',45000),
(1120,450,'5KM 건강코스','5K',25000),
(1121,450,'10KM 단체전(1팀)','10K',225000),
(1122,451,'5K','5K',59000),
(1123,451,'10K','10K',59000),
(1124,451,'HALF','HALF',69000),
(1125,452,'10.9KM','ETC',75000),
(1126,452,'5.15KM','ETC',55000),
(1127,453,'10KM','10K',40000),
(1128,453,'하프','HALF',40000),
(1129,453,'하프단체전','HALF',200000),
(1130,453,'4.7KM 건강달리기','ETC',30000),
(1131,454,'4KM','ETC',30000),
(1132,454,'10KM','10K',45000),
(1133,454,'HALF','HALF',45000),
(1134,455,'5KM','5K',50000),
(1135,455,'10KM','10K',50000),
(1136,456,'10KM','10K',40000),
(1137,456,'30KM','ETC',40000),
(1138,456,'HALF','HALF',40000),
(1139,456,'5.18KM','ETC',10000),
(1140,456,'2KM 걷기','ETC',10000),
(1141,457,'5KM','5K',30000),
(1142,457,'10KM','10K',35000),
(1143,457,'HALF','HALF',40000),
(1144,458,'10km','10K',70000),
(1145,458,'HALF','HALF',80000),
(1146,459,'5KM','5K',20000),
(1147,459,'10KM','10K',40000),
(1148,459,'FULL','FULL',40000),
(1149,459,'HALF','HALF',40000),
(1150,460,'5KM','5K',50000),
(1151,460,'10KM','10K',60000),
(1152,461,'5KM','5K',NULL),
(1153,461,'10KM','10K',NULL),
(1154,461,'HALF','HALF',NULL),
(1155,462,'25KM','ETC',120000),
(1156,462,'50KM','ETC',160000),
(1157,462,'키즈런','ETC',30000),
(1158,463,'5KM','5K',35000),
(1159,463,'10KM','10K',40000),
(1160,463,'HALF','HALF',40000),
(1161,463,'5KM(가족 2인)','5K',60000),
(1162,463,'5KM(커플 2인)','5K',60000),
(1163,464,'20K','ETC',50000),
(1164,465,'10KM','10K',40000),
(1165,465,'FULL','FULL',60000),
(1166,465,'HALF','HALF',50000),
(1167,466,'5KM','5K',50000),
(1168,466,'11.9KM','ETC',50000),
(1169,467,'5km','5K',25000),
(1170,467,'10km','10K',45000),
(1171,467,'FULL','FULL',45000),
(1172,467,'HALF','HALF',45000),
(1173,468,'4KM','ETC',25000),
(1174,468,'10KM','10K',45000),
(1175,468,'HALF','HALF',45000),
(1176,468,'1KM 휠체어','ETC',0),
(1177,469,'5KM','5K',15000),
(1178,469,'10KM','10K',25000),
(1179,470,'10KM','10K',60000),
(1180,470,'HALF','HALF',80000),
(1181,471,'5km','5K',40000),
(1182,471,'10km','10K',50000),
(1183,471,'5km(공무원)','5K',30000),
(1184,471,'10km(공무원)','10K',40000),
(1185,472,'10K','10K',90000),
(1186,472,'18K','ETC',120000),
(1187,472,'26K','ETC',140000),
(1188,473,'5KM','5K',50000),
(1189,473,'10KM','10K',50000),
(1190,474,'5KM','5K',25000),
(1191,474,'10KM','10K',25000),
(1192,475,'5KM','5K',NULL),
(1193,475,'10KM','10K',NULL),
(1194,475,'버추얼런2차(모아나)','ETC',40000),
(1195,475,'버추얼런3차(주토피아)','ETC',40000),
(1196,475,'버추얼런1차(토이스토리)','ETC',40000),
(1197,476,'18K','ETC',50000),
(1198,476,'24K','ETC',100000),
(1199,476,'6.5K','ETC',30000),
(1200,477,'5KM','5K',30000),
(1201,477,'10km','10K',45000),
(1202,477,'HALF','HALF',45000),
(1203,477,'5KM 커플런(2인)','5K',40000),
(1204,478,'10km','10K',70000),
(1205,479,'5KM','5K',50000),
(1206,479,'10KM','10K',60000),
(1207,479,'15KM','ETC',70000),
(1208,480,'5KM','5K',30000),
(1209,480,'10KM','10K',50000),
(1210,480,'HALF','HALF',50000),
(1211,481,'10KM','10K',100000),
(1212,481,'FULL','FULL',150000),
(1213,482,'10km','10K',45000),
(1214,482,'5.9km','ETC',25000),
(1215,482,'하프','HALF',45000),
(1216,483,'2피크','ETC',120000),
(1217,483,'5피크','ETC',180000),
(1218,483,'7피크','ETC',280000),
(1219,483,'9피크','ETC',330000),
(1220,484,'10km','10K',100000),
(1221,484,'FULL','FULL',150000),
(1222,485,'5KM','5K',20000),
(1223,485,'10KM','10K',40000),
(1224,485,'HALF','HALF',40000),
(1225,485,'5KM 김천시민','5K',10000),
(1226,486,'5KM','5K',30000),
(1227,486,'10KM','10K',35000),
(1228,486,'HALF','HALF',35000),
(1229,486,'5KM 가족런','5K',30000),
(1230,487,'5KM','5K',30000),
(1231,487,'10KM','10K',45000),
(1232,488,'10KM','10K',40000),
(1233,488,'HALF','HALF',40000),
(1234,488,'5KM 건강달리기','5K',20000),
(1235,489,'5KM','5K',30000),
(1236,489,'10km','10K',45000),
(1237,489,'FULL','FULL',50000),
(1238,489,'HALF','HALF',45000),
(1239,489,'5KM(부여군민)','5K',20000),
(1240,491,'5km','5K',45000),
(1241,491,'10km','10K',50000),
(1242,492,'5KM','5K',40000),
(1243,492,'10KM','10K',50000),
(1244,493,'5KM','5K',30000),
(1245,493,'10KM','10K',50000),
(1246,494,'개인전','ETC',215360),
(1247,494,'관람권','ETC',22000),
(1248,494,'2인 팀전','ETC',204589),
(1249,494,'릴레이 팀전','ETC',161519),
(1250,495,'10KM','10K',40000),
(1251,495,'FULL','FULL',55000),
(1252,495,'HALF','HALF',45000),
(1253,496,'5KM','5K',10000),
(1254,496,'10KM','10K',35000),
(1255,496,'HALF','HALF',35000),
(1256,497,'10KM','10K',50000),
(1257,497,'FULL','FULL',55000),
(1258,497,'HALF','HALF',50000),
(1259,498,'10KM','10K',60000),
(1260,498,'HALF','HALF',80000),
(1261,499,'10KM','10K',60000),
(1262,499,'20KM','ETC',70000),
(1263,500,'16KM','ETC',90000),
(1264,500,'36KM','ETC',120000),
(1265,500,'47KM','ETC',150000),
(1266,501,'10km','10K',55000),
(1267,501,'5km 일반부','5K',50000),
(1268,501,'5km 학생부','5K',45000),
(1269,502,'5KM','5K',40000),
(1270,502,'10KM','10K',50000),
(1271,502,'HALF','HALF',50000),
(1272,503,'10KM','10K',70000),
(1273,503,'HALF','HALF',100000),
(1274,504,'5KM','5K',50000),
(1275,504,'10KM','10K',50000),
(1276,505,'5KM','5K',0),
(1277,505,'10KM','10K',0),
(1278,505,'FULL','FULL',0),
(1279,506,'5KM','5K',30000),
(1280,506,'10KM','10K',45000),
(1281,506,'FULL','FULL',50000),
(1282,506,'HALF','HALF',45000),
(1283,506,'5KM(남원시민)','5K',20000),
(1284,507,'5KM','5K',50000),
(1285,507,'10KM','10K',50000),
(1286,507,'HALF','HALF',50000),
(1287,508,'5KM','5K',30000),
(1288,508,'12KM','ETC',45000),
(1289,509,'10KM','10K',60000),
(1290,509,'FULL','FULL',80000),
(1291,510,'5KM','5K',80000),
(1292,510,'10KM','10K',80000),
(1293,511,'5km','5K',45000),
(1294,511,'10km','10K',50000),
(1295,511,'하프','HALF',50000),
(1296,512,'하프','HALF',80000),
(1297,512,'10km','10K',65000),
(1298,512,'5km','5K',55000),
(1299,513,'10km','10K',66000),
(1300,513,'5km 걷기','5K',55000),
(1301,514,'10km','10K',10000),
(1302,514,'5km','5K',10000),
(1303,514,'가족런','ETC',10000),
(1304,515,'10km','10K',50000),
(1305,515,'5km','5K',40000),
(1306,516,'10K','10K',40000),
(1307,516,'5K','5K',40000),
(1308,517,'10K','10K',80000),
(1309,517,'5K','5K',80000),
(1310,518,'10K','10K',50000),
(1311,519,'10Km','10K',50000),
(1312,519,'5Km 건강달리기','5K',40000),
(1313,519,'5Km 슬로조깅','5K',40000),
(1314,520,'10km','10K',50000),
(1315,520,'5km','5K',45000),
(1316,521,'10km','10K',50000),
(1317,521,'5km','5K',45000),
(1318,522,'10km','10K',50000),
(1319,522,'5km','5K',45000),
(1320,523,'10km','10K',45000),
(1321,523,'5km','5K',30000),
(1322,523,'5km 충주시민','5K',20000),
(1323,524,'5km','5K',30000),
(1324,524,'10km','10K',45000),
(1325,524,'10km 매니아','10K',35000),
(1326,525,'10km','10K',50000),
(1327,525,'5km','5K',30000),
(1328,526,'HALF','HALF',50000),
(1329,526,'10km','10K',45000),
(1330,526,'5km','5K',40000),
(1331,527,'10KM','10K',100000),
(1332,527,'FULL','FULL',150000);

START TRANSACTION;
SELECT COUNT(*) INTO @race_conflicts_280
FROM fixture_races_280 f JOIN marathons m
  ON m.id = f.id OR m.external_id = f.external_id OR m.slug = f.slug
WHERE m.id <> f.id OR m.external_id <> f.external_id OR m.slug <> f.slug;

SELECT COUNT(*) INTO @course_conflicts_718
FROM fixture_courses_718 f JOIN marathon_courses c ON c.id = f.id
WHERE NOT (c.marathon_id <=> f.marathon_id) OR NOT (c.raw_name <=> f.raw_name)
   OR NOT (c.course_type <=> f.course_type);

SET @ok_280 = @race_conflicts_280 = 0 AND @course_conflicts_718 = 0
    AND (SELECT COUNT(*) FROM fixture_races_280) = 280
    AND (SELECT COUNT(*) FROM fixture_courses_718) = 718;

INSERT INTO marathons (`id`, `external_id`, `slug`, `name`, `description`, `type`, `scale`, `official_site`, `start_date`, `end_date`, `start_time`, `end_time`, `reg_start_date`, `reg_end_date`, `region`, `venue`, `address`, `latitude`, `longitude`, `extra_info`)
SELECT f.`id`, f.`external_id`, f.`slug`, f.`name`, f.`description`, f.`type`, f.`scale`, f.`official_site`, f.`start_date`, f.`end_date`, f.`start_time`, f.`end_time`, f.`reg_start_date`, f.`reg_end_date`, f.`region`, f.`venue`, f.`address`, f.`latitude`, f.`longitude`, f.`extra_info`
FROM fixture_races_280 f
LEFT JOIN marathons m ON m.id = f.id
WHERE @ok_280 AND m.id IS NULL;
SET @added_races_280 = ROW_COUNT();

INSERT INTO marathon_courses (`id`, `marathon_id`, `raw_name`, `course_type`, `price`)
SELECT f.`id`, f.`marathon_id`, f.`raw_name`, f.`course_type`, f.`price`
FROM fixture_courses_718 f
LEFT JOIN marathon_courses c ON c.id = f.id
WHERE @ok_280 AND c.id IS NULL;
SET @added_courses_718 = ROW_COUNT();
COMMIT;

DROP TEMPORARY TABLE fixture_courses_718, fixture_races_280;

-- ============================================================================
-- STEP 4. 기존 DB 경주벚꽃마라톤 일시 교정 (marathon-date-fix.sql)
-- ============================================================================
UPDATE marathons
SET start_date = '2026-04-04', end_date = '2026-04-04', start_time = '08:00:00'
WHERE external_id = 'gyeongju-cherry-marathon-2026'
  AND slug = 'gyeongju-cherry-marathon-2026'
  AND start_date = '2026-04-02'
  AND end_date = '2026-04-02'
  AND start_time = '20:00:00';
SET @fixed_gyeongju_date = ROW_COUNT();

-- ============================================================================
-- STEP 5. 2027년 대회 26개 및 종목 66개 적재 (marathon-data-2027.sql)
-- ============================================================================
DROP TEMPORARY TABLE IF EXISTS fixture_courses_2027, fixture_races_2027;
CREATE TEMPORARY TABLE fixture_races_2027 LIKE marathons;
CREATE TEMPORARY TABLE fixture_courses_2027 LIKE marathon_courses;

INSERT INTO fixture_races_2027 (`id`, `external_id`, `slug`, `name`, `description`, `type`, `scale`, `official_site`, `start_date`, `end_date`, `start_time`, `end_time`, `reg_start_date`, `reg_end_date`, `region`, `venue`, `address`, `latitude`, `longitude`, `extra_info`) VALUES
-- 528 https://www.culture.go.kr/portal/cltBnf/cltSup/view.do?indRow=114&menuNo=200104&rcrtSn=257720&sWord=&selectType=&viewTp=3&weekju=&yearmonth=
(528,'2027-gangjin-half-half','2027-gangjin-half-half','2027 강진 반반 러닝페스타',NULL,'마라톤',800,NULL,'2027-01-02','2027-01-02','10:00:00',NULL,'2026-12-07','2026-12-23','전남','강진만생태공원',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":\"061-434-7330\",\"manager\":null,\"sponsor\":\"강진군, 강진군의회, 강진경찰서, 강진교육지원청, 강진군육상연맹\",\"instagram\":null,\"organizer\":\"강진군체육회, 강진군문화관광재단\"},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":\"완주메달, 기록증, 기념품\",\"registrationSite\":null,\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 529 https://kihogprun.co.kr/info/rally
(529,'2027-hwaseong-gungpyeong','2027-hwaseong-gungpyeong','2027 경기도 화성 궁평항 동계 훈련 마라톤대회',NULL,'마라톤',3000,'https://kihogprun.co.kr/info/rally','2027-01-30','2027-01-30','09:30:00',NULL,NULL,NULL,'경기','궁평항 에코팜 테마파크',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":\"road42195@naver.com\",\"phone\":\"1600-3962\",\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":\"후드티, 배번호, 완주메달, RTAA 영상기록증, 온라인기록증\",\"registrationSite\":null,\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 530 https://runable.me/comp/21523
(530,'2027-goguryeo','2027-goguryeo','2027 고구려마라톤',NULL,'마라톤',NULL,'https://runable.me/comp/21523','2027-02-21','2027-02-21','09:00:00','13:40:00','2026-12-08',NULL,'서울','성북구 우이천 다목적광장','서울시 성북구 석관동 3',NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":\"젝시믹스\",\"instagram\":null,\"organizer\":\"러너블\"},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://runable.me/comp/21523\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":\"14:00:00\"}'),
-- 531 https://aims-worldrunning.org/races/698.html
(531,'2027-daegu','2027-daegu','2027 대구마라톤',NULL,'마라톤',NULL,'https://daegu.go.kr/daegumarathon/','2027-02-28','2027-02-28',NULL,NULL,NULL,NULL,'대구',NULL,NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":null,\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 532 https://www.g2b.go.kr/pn/pnp/pnpe/UntyAtchFile/downloadFile.do?bidPbancNo=R26BK01864288&bidPbancOrd=000&fileSeq=2&fileType=&prcmBsneSeCd=03#page=2
(532,'2027-bulls-race','2027-bulls-race','제18회 금융투자인 마라톤 대회(2027 Bulls Race)',NULL,'마라톤',NULL,NULL,'2027-03-13','2027-03-13',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":null,\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 533 https://smart.hc.go.kr/mobile/contents/mobile/alm/02/alm.01.001.motion?bmode=newDetail&ijAllimSeq=29031898
(533,'2027-hapcheon-cherry-blossom','2027-hapcheon-cherry-blossom','제26회 합천벚꽃마라톤대회',NULL,'마라톤',10000,NULL,'2027-03-28','2027-03-28',NULL,NULL,NULL,NULL,'경남','합천공설운동장 및 백리벚꽃길',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":\"합천군체육회\",\"sponsor\":null,\"instagram\":null,\"organizer\":\"합천군\"},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":null,\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 534 https://marathon.jejumbc.com/
(534,'2027-jeju-mbc-peace','2027-jeju-mbc-peace','제주MBC 국제평화마라톤',NULL,'마라톤',NULL,'https://marathon.jejumbc.com/','2027-03-28','2027-03-28',NULL,NULL,NULL,NULL,'제주','한림종합운동장',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":null,\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 535 https://bankimoonmarathon.kr/bbs/board.php?bo_table=board01_8044&wr_id=89
(535,'2027-ban-ki-moon','2027-ban-ki-moon','제21회 반기문마라톤대회',NULL,'마라톤',NULL,'https://bankimoonmarathon.kr/','2027-04-25','2027-04-25',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":null,\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 536 https://runable.me/magazine/172
(536,'2027-goyang-half','2027-goyang-half','2027 고양특례시하프마라톤',NULL,'마라톤',NULL,NULL,NULL,NULL,NULL,NULL,NULL,NULL,'경기',NULL,NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":null,\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 전국마라톤협회 https://mara1080.com/ 주요 대회 일정 및 개별 대회 공지 기준. 표시된 종목만 수록.
-- 539 예정 장소 제외. 552는 2027년으로 연기된 대회로 명칭은 원문 유지.
-- 537 https://mara1080.com/event/2c881231-b5dd-4ae8-a587-c02d539566af
(537,'2027-kma-new-year','2027-kma-new-year','2027 전마협 새해 동계 마라톤대회',NULL,'마라톤',NULL,'https://mara1080.com/event/2c881231-b5dd-4ae8-a587-c02d539566af','2027-01-10','2027-01-10',NULL,NULL,NULL,NULL,'충남','금산 인삼 엑스포 주차장',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/2c881231-b5dd-4ae8-a587-c02d539566af\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 538 https://mara1080.com/event/f3c362bc-532f-4f3c-bc21-76d3023bfb3a
(538,'2027-jeju-4full','2027-jeju-4full','2027 전국마라톤협회 제주 4Full 마라톤',NULL,'마라톤',NULL,'https://mara1080.com/event/f3c362bc-532f-4f3c-bc21-76d3023bfb3a','2027-01-22',NULL,NULL,NULL,NULL,NULL,'제주','제주도',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/f3c362bc-532f-4f3c-bc21-76d3023bfb3a\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 539 https://mara1080.com/event/15658a1d-d102-42e7-8123-9e20c73aa767
(539,'2027-jeju-10k','2027-jeju-10k','2027 전국마라톤협회 제주 10km 마라톤',NULL,'마라톤',NULL,'https://mara1080.com/event/15658a1d-d102-42e7-8123-9e20c73aa767','2027-01-24','2027-01-24',NULL,NULL,NULL,NULL,'제주',NULL,NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/15658a1d-d102-42e7-8123-9e20c73aa767\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 540 https://mara1080.com/event/d243ad5f-f193-4e72-9c7e-c46969437cf8
(540,'2027-daegwallyeong','2027-daegwallyeong','2027 대관령 알몸 마라톤대회',NULL,'마라톤',NULL,'https://mara1080.com/event/d243ad5f-f193-4e72-9c7e-c46969437cf8','2027-01-31','2027-01-31',NULL,NULL,NULL,NULL,'강원','대관령',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/d243ad5f-f193-4e72-9c7e-c46969437cf8\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 541 https://mara1080.com/event/c0c0a4a4-eb54-4f93-a0b8-f21d9b2bd168
(541,'2027-goheung-nuri','2027-goheung-nuri','2027 전마협 고흥 누리호 마라톤',NULL,'마라톤',NULL,'https://mara1080.com/event/c0c0a4a4-eb54-4f93-a0b8-f21d9b2bd168','2027-02-13','2027-02-13',NULL,NULL,NULL,NULL,'전남','고흥만 수변노을공원',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/c0c0a4a4-eb54-4f93-a0b8-f21d9b2bd168\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 542 https://mara1080.com/event/b8949d3b-ed3e-4cc5-86d1-49f7e1b02546
(542,'2027-musimcheon-sunset','2027-musimcheon-sunset','2027 전마협 청주 무심천 노을 마라톤대회 (토)',NULL,'마라톤',NULL,'https://mara1080.com/event/b8949d3b-ed3e-4cc5-86d1-49f7e1b02546','2027-02-20','2027-02-20',NULL,NULL,NULL,NULL,'충북','청주 무심천 롤러스케이트장',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/b8949d3b-ed3e-4cc5-86d1-49f7e1b02546\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 543 https://mara1080.com/event/3a1225a6-b473-4fb7-8f26-cda304cff617
(543,'2027-musimcheon-sat','2027-musimcheon-sat','2027 전마협 청주 무심천 투데이 마라톤대회 (토)',NULL,'마라톤',NULL,'https://mara1080.com/event/3a1225a6-b473-4fb7-8f26-cda304cff617','2027-02-20','2027-02-20',NULL,NULL,NULL,NULL,'충북','청주 무심천 롤러스케이트장',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/3a1225a6-b473-4fb7-8f26-cda304cff617\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 544 https://mara1080.com/event/b1aef378-cf4a-43b9-b2fd-a2d1ae33bc15
(544,'2027-musimcheon-sun','2027-musimcheon-sun','2027 전마협 청주 무심천 투데이 마라톤대회 (일)',NULL,'마라톤',NULL,'https://mara1080.com/event/b1aef378-cf4a-43b9-b2fd-a2d1ae33bc15','2027-02-21','2027-02-21',NULL,NULL,NULL,NULL,'충북','청주 무심천 롤러스케이트장',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/b1aef378-cf4a-43b9-b2fd-a2d1ae33bc15\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 545 https://mara1080.com/event/83acaaf1-1e30-411a-ac71-5e909ba1f7d9
(545,'2027-mtn-march1','2027-mtn-march1','2027 머니투데이방송 3·1절 마라톤대회',NULL,'마라톤',NULL,'https://mara1080.com/event/83acaaf1-1e30-411a-ac71-5e909ba1f7d9','2027-03-01','2027-03-01',NULL,NULL,NULL,NULL,'서울','뚝섬 한강공원 수변무대',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/83acaaf1-1e30-411a-ac71-5e909ba1f7d9\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 546 https://mara1080.com/event/6b68a627-24cf-4844-ac1d-9358b2a54227
(546,'2027-muju-firefly','2027-muju-firefly','2027 무주 반딧불 하프마라톤대회',NULL,'마라톤',NULL,'https://mara1080.com/event/6b68a627-24cf-4844-ac1d-9358b2a54227','2027-03-07','2027-03-07',NULL,NULL,NULL,NULL,'전북','무주 등나무운동장',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/6b68a627-24cf-4844-ac1d-9358b2a54227\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 547 https://mara1080.com/event/6397382b-be8d-4aee-b724-68f9fad03f29
(547,'2027-geumsan-ginseng','2027-geumsan-ginseng','2027 금산 인삼 웰빙 마라톤대회',NULL,'마라톤',NULL,'https://mara1080.com/event/6397382b-be8d-4aee-b724-68f9fad03f29','2027-03-13','2027-03-13',NULL,NULL,NULL,NULL,'충남','금산인삼엑스포주차장',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/6397382b-be8d-4aee-b724-68f9fad03f29\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 548 https://mara1080.com/event/2b3a03c4-4fc6-4d34-8a33-2449fafcaa23
(548,'2027-icheon-ceramic','2027-icheon-ceramic','제28회 이천 도자기 마라톤대회',NULL,'마라톤',NULL,'https://mara1080.com/event/2b3a03c4-4fc6-4d34-8a33-2449fafcaa23','2027-03-14','2027-03-14',NULL,NULL,NULL,NULL,'경기','이천종합운동장',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/2b3a03c4-4fc6-4d34-8a33-2449fafcaa23\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 549 https://mara1080.com/event/92394e8e-a27c-4c3a-b286-7233340a9e7a
(549,'2027-yeonggwang','2027-yeonggwang','제3회 영광 광풍 마라톤대회',NULL,'마라톤',NULL,'https://mara1080.com/event/92394e8e-a27c-4c3a-b286-7233340a9e7a','2027-03-28','2027-03-28',NULL,NULL,NULL,NULL,'전남','영광 스포티움',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/92394e8e-a27c-4c3a-b286-7233340a9e7a\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 550 https://mara1080.com/event/3dfc6737-6633-40a0-bffb-0d07c69d638a
(550,'2027-worldrun-festa','2027-worldrun-festa','2027 월드런 마라톤 페스타',NULL,'마라톤',NULL,'https://mara1080.com/event/3dfc6737-6633-40a0-bffb-0d07c69d638a','2027-04-10','2027-04-10',NULL,NULL,NULL,NULL,'충남','금산 인삼 엑스포 광장',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/3dfc6737-6633-40a0-bffb-0d07c69d638a\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 551 https://mara1080.com/event/8f263431-f721-425d-b16a-e20727c3e11e
(551,'2027-muan-sunset','2027-muan-sunset','2027 전마협 무안 해안 노을길 전국 걷기 및 마라톤대회',NULL,'마라톤',NULL,'https://mara1080.com/event/8f263431-f721-425d-b16a-e20727c3e11e','2027-04-17','2027-04-17',NULL,NULL,NULL,NULL,'전남','무안 낙지공원',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/8f263431-f721-425d-b16a-e20727c3e11e\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 552 https://mara1080.com/event/ccf77de8-1b14-4170-afcb-c2eeaee1a78d
(552,'2027-sawe-festival','2027-sawe-festival','사바스티안 사웨 2027 월드 레코드 국제 마라톤 축제',NULL,'마라톤',NULL,'https://mara1080.com/event/ccf77de8-1b14-4170-afcb-c2eeaee1a78d','2027-05-15',NULL,NULL,NULL,NULL,NULL,'충남','금산세계인삼엑스포광장',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/ccf77de8-1b14-4170-afcb-c2eeaee1a78d\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
-- 553 https://31day.co.kr/ https://www.kihoilbo.co.kr/news/articleView.html?idxno=3044646
(553,'2027-incheon-march1','2027-incheon-march1','2027 3·1절 108주년 기념 마라톤',NULL,'마라톤',NULL,'https://31day.co.kr/','2027-03-01','2027-03-01','08:30:00',NULL,NULL,NULL,'인천','국립인천대학교 정문(동문) 앞',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":\"1600-3962\",\"manager\":\"로드스포츠\",\"sponsor\":null,\"instagram\":null,\"organizer\":\"기호일보, 인천광역시육상연맹\"},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":\"러닝 웜업, 완주메달, 배번호, 태극머리띠, 기록칩 및 온라인기록증(5㎞ 제외)\",\"registrationSite\":\"https://31day.co.kr/\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}');

INSERT INTO fixture_courses_2027 (`id`, `marathon_id`, `raw_name`, `course_type`, `price`) VALUES
(1333,528,'10KM','10K',40000),
(1334,528,'5KM','5K',25000),
(1335,529,'32km 코스','ETC',60000),
(1336,529,'하프코스','HALF',60000),
(1337,529,'10km 코스','10K',60000),
(1338,530,'Full','FULL',NULL),
(1339,530,'32K','ETC',NULL),
(1340,530,'Half','HALF',NULL),
(1341,530,'10K','10K',NULL),
(1342,531,'Marathon','FULL',NULL),
(1343,533,'풀','FULL',50000),
(1344,533,'하프','HALF',45000),
(1345,533,'10km','10K',40000),
(1346,533,'5km','5K',20000),
(1347,536,'하프','HALF',NULL),
(1348,537,'5km','5K',NULL),
(1349,537,'10km','10K',NULL),
(1350,537,'10km(3인 1조)','10K',NULL),
(1351,538,'Full 1회','FULL',NULL),
(1352,538,'Full 2회','FULL',NULL),
(1353,538,'Full 3회','FULL',NULL),
(1354,539,'10km','10K',NULL),
(1355,540,'5km','5K',NULL),
(1356,540,'10km','10K',NULL),
(1357,540,'10km(짝꿍런)','10K',NULL),
(1358,541,'5km','5K',NULL),
(1359,541,'10km','10K',NULL),
(1360,541,'10km(짝꿍런)','10K',NULL),
(1361,542,'10km','10K',NULL),
(1362,542,'5km','5K',NULL),
(1363,543,'5km','5K',NULL),
(1364,543,'10km','10K',NULL),
(1365,543,'Half','HALF',NULL),
(1366,544,'5km','5K',NULL),
(1367,544,'10km','10K',NULL),
(1368,544,'Half','HALF',NULL),
(1369,545,'5km','5K',NULL),
(1370,545,'10km','10K',NULL),
(1371,545,'Half','HALF',NULL),
(1372,546,'5km(무주군민)','5K',NULL),
(1373,546,'5km(타지역)','5K',NULL),
(1374,546,'10km','10K',NULL),
(1375,546,'하프','HALF',NULL),
(1376,547,'5km','5K',NULL),
(1377,547,'10km','10K',NULL),
(1378,547,'Half','HALF',NULL),
(1379,548,'5km','5K',NULL),
(1380,548,'Half','HALF',NULL),
(1381,548,'5km(이천시민)','5K',NULL),
(1382,549,'5km','5K',NULL),
(1383,549,'10km','10K',NULL),
(1384,549,'Half','HALF',NULL),
(1385,550,'Half','HALF',NULL),
(1386,550,'Full','FULL',NULL),
(1387,550,'4km','ETC',NULL),
(1388,551,'10km(짝꿍런)','10K',NULL),
(1389,551,'HALF','HALF',NULL),
(1390,551,'5km','5K',NULL),
(1391,553,'하프','HALF',55000),
(1392,553,'10㎞','10K',55000),
(1393,553,'커플런(10㎞)','10K',110000),
(1394,553,'5㎞','5K',50000),
(1395,553,'2인 가족런(5㎞)','5K',90000),
(1396,553,'3인 가족런(5㎞)','5K',130000),
(1397,553,'4인 가족런(5㎞)','5K',160000),
(1398,553,'5인 가족런(5㎞)','5K',190000);

START TRANSACTION;
SELECT COUNT(*) INTO @race_conflicts_2027
FROM fixture_races_2027 f JOIN marathons m
  ON m.id = f.id OR m.external_id = f.external_id OR m.slug = f.slug
WHERE m.id <> f.id OR m.external_id <> f.external_id OR m.slug <> f.slug;

SELECT COUNT(*) INTO @course_conflicts_2027
FROM fixture_courses_2027 f JOIN marathon_courses c ON c.id = f.id
WHERE NOT (c.marathon_id <=> f.marathon_id) OR NOT (c.raw_name <=> f.raw_name)
   OR NOT (c.course_type <=> f.course_type);

SET @ok_2027 = @race_conflicts_2027 = 0 AND @course_conflicts_2027 = 0
    AND (SELECT COUNT(*) FROM fixture_races_2027) = 26
    AND (SELECT COUNT(*) FROM fixture_courses_2027) = 66;

INSERT INTO marathons (`id`, `external_id`, `slug`, `name`, `description`, `type`, `scale`, `official_site`, `start_date`, `end_date`, `start_time`, `end_time`, `reg_start_date`, `reg_end_date`, `region`, `venue`, `address`, `latitude`, `longitude`, `extra_info`)
SELECT f.`id`, f.`external_id`, f.`slug`, f.`name`, f.`description`, f.`type`, f.`scale`, f.`official_site`, f.`start_date`, f.`end_date`, f.`start_time`, f.`end_time`, f.`reg_start_date`, f.`reg_end_date`, f.`region`, f.`venue`, f.`address`, f.`latitude`, f.`longitude`, f.`extra_info`
FROM fixture_races_2027 f
LEFT JOIN marathons m ON m.id = f.id
WHERE @ok_2027 AND m.id IS NULL;
SET @added_races_2027 = ROW_COUNT();

INSERT INTO marathon_courses (`id`, `marathon_id`, `raw_name`, `course_type`, `price`)
SELECT f.`id`, f.`marathon_id`, f.`raw_name`, f.`course_type`, f.`price`
FROM fixture_courses_2027 f
LEFT JOIN marathon_courses c ON c.id = f.id
WHERE @ok_2027 AND c.id IS NULL;
SET @added_courses_2027 = ROW_COUNT();
COMMIT;

DROP TEMPORARY TABLE fixture_courses_2027, fixture_races_2027;

-- ============================================================================
-- STEP 6. 역대/누락 연도 대회 15개 적재 (marathon-history.sql)
-- ============================================================================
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
SET @history_ready = EXISTS(SELECT 1 FROM marathons WHERE id = 553 AND external_id = '2027-incheon-march1');
INSERT INTO marathons (external_id, slug, name, type, start_date, end_date, region, venue, official_site, extra_info)
SELECT h.external_id, h.external_id, h.name, '마라톤', h.race_date, h.race_date, h.region, h.venue, h.official_site,
       JSON_OBJECT('country', 'KR', 'sourceUrl', h.source_url, 'verifiedAt', '2026-12-22')
FROM history_input h
WHERE @history_ready AND NOT EXISTS (
    SELECT 1 FROM marathons m
    WHERE m.external_id = h.external_id
       OR m.slug = h.external_id
       OR (m.start_date = h.race_date
           AND REGEXP_REPLACE(m.name, '[[:space:]]', '') = REGEXP_REPLACE(h.name, '[[:space:]]', ''))
)
ORDER BY h.race_date, h.external_id;
SET @added_history_races = ROW_COUNT();
COMMIT;

DROP TEMPORARY TABLE history_input;

-- ============================================================================
-- STEP 7. 마라톤 시리즈 및 연도별 에디션 매핑 (marathon-series.sql)
-- ============================================================================
DROP TEMPORARY TABLE IF EXISTS resolved_editions, verified_editions;
CREATE TEMPORARY TABLE verified_editions (
    series_id VARCHAR(100), name VARCHAR(200), edition_year SMALLINT, external_id VARCHAR(255),
    PRIMARY KEY(series_id, edition_year), UNIQUE(external_id)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

INSERT INTO verified_editions VALUES
('seoul-marathon','서울마라톤',2024,'2024-seoul-marathon'),
('seoul-marathon','서울마라톤',2025,'2025-seoul-marathon'),
('seoul-marathon','서울마라톤',2026,'2026-seoul-marathon'),
('seoul-marathon','서울마라톤',2027,'2027-seoul-marathon'),
('daegu','대구마라톤',2024,'2024-daegu'),
('daegu','대구마라톤',2025,'2025-daegu'),
('daegu','대구마라톤',2026,'2026-daegu'),
('daegu','대구마라톤',2027,'2027-daegu'),
('goguryeo','고구려마라톤',2026,'2026-goguryeo'),
('goguryeo','고구려마라톤',2027,'2027-goguryeo'),
('jeju-mbc-peace','제주MBC 국제평화마라톤',2026,'2026-jeju-mbc-peace'),
('jeju-mbc-peace','제주MBC 국제평화마라톤',2027,'2027-jeju-mbc-peace'),
('hapcheon-cherry-blossom','합천벚꽃마라톤',2026,'2026-hapcheon-cherry-blossom'),
('hapcheon-cherry-blossom','합천벚꽃마라톤',2027,'2027-hapcheon-cherry-blossom'),
('goyang-half','고양특례시 하프마라톤',2026,'2026-goyang-half'),
('goyang-half','고양특례시 하프마라톤',2027,'2027-goyang-half'),
('icheon-ceramic','이천 도자기 마라톤',2026,'2026-icheon-ceramic'),
('icheon-ceramic','이천 도자기 마라톤',2027,'2027-icheon-ceramic'),
('yeonggwang','영광 광풍 마라톤',2026,'2026-yeonggwang'),
('yeonggwang','영광 광풍 마라톤',2027,'2027-yeonggwang'),
('jecheon','제천 의림지 삼한초록길 알몸마라톤',2026,'2026-jecheon'),
('jecheon','제천 의림지 삼한초록길 알몸마라톤',2027,'2027-jecheon'),
('gyeongju-cherry','경주벚꽃마라톤',2026,'gyeongju-cherry-marathon-2026'),
('gyeongju-cherry','경주벚꽃마라톤',2027,'2027-gyeongju-cherry'),
('ban-ki-moon','반기문 마라톤대회',2026,'ban-ki-moon-marathon-2026'),
('ban-ki-moon','반기문 마라톤대회',2027,'2027-ban-ki-moon'),
('muan-sunset','무안 해안 노을길 전국 걷기 및 마라톤대회',2026,'muan-sunset-coastal-walking-marathon-2026'),
('muan-sunset','무안 해안 노을길 전국 걷기 및 마라톤대회',2027,'2027-muan-sunset');

CREATE TEMPORARY TABLE resolved_editions AS
SELECT v.*, m.id AS resolved_id
FROM verified_editions v
LEFT JOIN marathons m ON m.external_id = v.external_id
    AND (YEAR(m.start_date) = v.edition_year
         OR (m.start_date IS NULL AND v.external_id = '2027-goyang-half' AND v.edition_year = 2027));

START TRANSACTION;
INSERT INTO marathon_series (series_id, name)
SELECT DISTINCT v.series_id, v.name
FROM resolved_editions v
JOIN marathons m ON m.id = v.resolved_id
LEFT JOIN marathon_series s ON s.series_id = v.series_id
WHERE s.series_id IS NULL;
SET @added_series = ROW_COUNT();

INSERT INTO marathon_editions (marathon_id, series_id, edition_year)
SELECT m.id, v.series_id, v.edition_year
FROM resolved_editions v
JOIN marathons m ON m.id = v.resolved_id
JOIN marathon_series s ON s.series_id = v.series_id AND s.name = v.name
LEFT JOIN marathon_editions e ON e.marathon_id = m.id
LEFT JOIN marathon_editions y ON y.series_id = v.series_id AND y.edition_year = v.edition_year
WHERE e.marathon_id IS NULL AND y.marathon_id IS NULL;
SET @added_editions = ROW_COUNT();
COMMIT;

DROP TEMPORARY TABLE resolved_editions, verified_editions;

-- ============================================================================
-- STEP 8. 지역/대회별 가상 후기 500건 적재 (marathon-review-test.sql)
-- ============================================================================
START TRANSACTION;
INSERT INTO board_posts (member_id, marathon_id, author_name, region, title, content, view_count, created_at, updated_at)
SELECT NULL, m.id, r.nickname, m.region, r.title, r.content, r.views,
       TIMESTAMPADD(MINUTE, r.delay_minutes, DATE_ADD(m.end_date, INTERVAL 1 DAY)),
       TIMESTAMPADD(MINUTE, r.delay_minutes, DATE_ADD(m.end_date, INTERVAL 1 DAY))
FROM (
    -- 대회 251 · 후기 5개
    SELECT 251 AS race, '호반한바퀴' AS nickname, '송암에서 만난 아버지' AS title, '아버지는 5키로, 저는 하프 뛰었습니다. 들어오면서 저보다 먼저 완주한 아버지가 폰 들고 뛰어오시는 걸 보고 빵 터졌네요.' AS content, 612 AS delay_minutes, 44 AS views
    UNION ALL SELECT 251 AS race, '주말의정석' AS nickname, '춘천 가는 첫차' AS title, '기차에서 좀 자려 했는데 옆자리도 러너라 신발 얘기 하다 보니 도착. 10km 내내 졸리더니 집에 오는 길은 기억도 없어요.' AS content, 7949 AS delay_minutes, 85 AS views
    UNION ALL SELECT 251 AS race, '후평동자몽' AS nickname, '자원봉사자분 감사합니다' AS title, '출발 전에 헤매는데 직접 걸어와서 방향 알려 주셨어요. 송암은 몇 번 와 봤어도 대회 날엔 영 낯설더군요.' AS content, 3766 AS delay_minutes, 126 AS views
    UNION ALL SELECT 251 AS race, '춘천가는길' AS nickname, '혼자 뛰러 왔다가' AS title, '하프 17km쯤부터 서로 조금씩 앞서거니 하던 분이랑 끝나고 인사했습니다. 다음 춘천 대회 때 또 뵈면 좋겠네요.' AS content, 11103 AS delay_minutes, 3 AS views
    UNION ALL SELECT 251 AS race, '춘천일기' AS nickname, '송암 가는 택시 합승' AS title, '역 앞에서 운동화 보고 혹시나 하고 여쭤봤는데 같은 하프 참가자셨어요. 덕분에 택시비도 반으로 줄었네요.' AS content, 4779 AS delay_minutes, 5 AS views
    -- 대회 256 · 후기 2개
    UNION ALL SELECT 256 AS race, '동해댁' AS nickname, '삼척에서 첫 풀' AS title, '엑스포광장을 다시 보는데 울컥하더라고요. 서른다섯 넘어가면서 한 번씩 걷긴 했어도 제 발로 끝까지 왔습니다.' AS content, 2600 AS delay_minutes, 44 AS views
    UNION ALL SELECT 256 AS race, '고등어조림' AS nickname, '딱 30초 모자람' AS title, '10키로 50분 벽 진짜 높네요 ㅋㅋ 초반에 사람 사이로 너무 왔다 갔다 했나 봐요. 시계엔 10.2 찍힘.' AS content, 9937 AS delay_minutes, 85 AS views
    -- 대회 282 · 후기 9개
    UNION ALL SELECT 282 AS race, '라떼는두샷' AS nickname, '경포호 옆에서 몸풀기' AS title, '평소엔 강릉 오면 커피부터 마시는데 오늘은 일단 뛰고 마셨습니다. 빈속에 5km가 딱 좋았어요.' AS content, 7759 AS delay_minutes, 126 AS views
    UNION ALL SELECT 282 AS race, '초당순두부' AS nickname, '같은 모자가 너무 많아' AS title, '경포호수광장에서 검정 모자 쓴 친구 찾다가 출발도 전에 진 빠짐. 다음엔 사진 찍어서 위치 보내기로 했어요.' AS content, 3576 AS delay_minutes, 3 AS views
    UNION ALL SELECT 282 AS race, '콜드브루92' AS nickname, '경포 아침 냄새' AS title, '바다 냄새 날 줄 알았더니 광장에선 커피 향이 먼저 나더라구요.' AS content, 562 AS delay_minutes, 66 AS views
    UNION ALL SELECT 282 AS race, '밀가루요정' AS nickname, '빵빵런 이름 보고 왔다가' AS title, '빵 좋아하는 친구 따라갔다가 얼떨결에 생애 첫 10키로를 뛰었습니다. 종아리는 아직도 낯가리는 중.' AS content, 7865 AS delay_minutes, 127 AS views
    UNION ALL SELECT 282 AS race, '동서울막차' AS nickname, '강릉 당일치기 후기' AS title, '서울 올라오는 버스에서 둘 다 기절해서 휴게소도 못 들렀어요. 이럴 거면 하루 자고 올걸.' AS content, 3648 AS delay_minutes, 9 AS views
    UNION ALL SELECT 282 AS race, '호수위오리' AS nickname, '호수 옆에서 페이스 조절' AS title, '물결 보고 멍 때리다 첫 1km가 평소보다 한참 느렸어요. 덕분에 뒤가 편했습니다.' AS content, 10951 AS delay_minutes, 70 AS views
    UNION ALL SELECT 282 AS race, '달리는유자' AS nickname, '5K 앞머리 실종' AS title, '출발 전엔 멀쩡했는데 도착해서 찍은 사진은 앞머리가 쉼표 하나로 뭉쳤네요 ㅠ' AS content, 6734 AS delay_minutes, 131 AS views
    UNION ALL SELECT 282 AS race, '낚시와산책' AS nickname, '우리 부부 강릉 여행 규칙' AS title, '하루는 남편 낚시 하루는 제 달리기. 이번엔 남편도 5km 신청하더니 이쪽이 더 재밌대요.' AS content, 2517 AS delay_minutes, 13 AS views
    UNION ALL SELECT 282 AS race, '아아두잔' AS nickname, '커피는 조금만' AS title, '긴장 풀겠다고 아침에 아아 두 잔 마셨다가 화장실 위치만 줄줄 외우고 왔습니다.' AS content, 9820 AS delay_minutes, 74 AS views
    -- 대회 327 · 후기 8개
    UNION ALL SELECT 327 AS race, '봄내살이' AS nickname, '20km라서 골랐어요' AS title, '하프보다 조금 짧은 게 뭐 그리 다를까 했는데 막판에 다리가 풀려서 딱 여기까지가 좋았습니다. 춘천 시내에서 이런 거리 뛸 일이 또 있을까요.' AS content, 6593 AS delay_minutes, 44 AS views
    UNION ALL SELECT 327 AS race, '오후네시' AS nickname, '시청 앞 지나갈 때마다' AS title, '늘 버스 기다리던 데서 다 같이 준비운동 하는 게 신기했어요. 출근길 생각날까 봐 걱정한 건 기우였음.' AS content, 2410 AS delay_minutes, 85 AS views
    UNION ALL SELECT 327 AS race, '김춘식' AS nickname, '시청 앞 응원단' AS title, '친구들이 제 고등학교 졸업 사진을 뽑아 왔어요. 얼른 그 앞을 벗어나려고 초반 최고 속도 찍었습니다.' AS content, 5603 AS delay_minutes, 135 AS views
    UNION ALL SELECT 327 AS race, '막판스퍼트' AS nickname, '춘천에서 20까지' AS title, '연습으로 15까지는 가봤는데 그 다음부터는 진짜 한 발씩 갔네요. 19 알림이 그렇게 반가울 수가.' AS content, 491 AS delay_minutes, 17 AS views
    UNION ALL SELECT 327 AS race, '가족랭킹' AS nickname, '봄내 10km 가족 대결' AS title, '매형을 이겼는데 누나한테 졌습니다. 집안 서열은 여전하네요.' AS content, 7794 AS delay_minutes, 78 AS views
    UNION ALL SELECT 327 AS race, '막국수사리' AS nickname, '동네 한복판에서 뛰니' AS title, '건물 하나 지날 때마다 아는 밥집 보여서 배고팠어요. 끝나자마자 막국수 먹으러 갔습니다.' AS content, 3577 AS delay_minutes, 139 AS views
    UNION ALL SELECT 327 AS race, '쥬니맘' AS nickname, '내 첫 대회는 봄내' AS title, '5킬로 완주하고 아들한테 전화했는데 첫마디가 엄마 몇 등 했어 ㅋㅋ 엄마도 몰라.' AS content, 10880 AS delay_minutes, 21 AS views
    UNION ALL SELECT 327 AS race, '끈단단히' AS nickname, '출발 직전 끈 점검' AS title, '시청 근처에서 신발끈 고쳐 매는데 옆 분이 이중 매듭 알려주셨어요. 이번엔 끝까지 안 풀렸습니다.' AS content, 6663 AS delay_minutes, 82 AS views
    -- 대회 339 · 후기 5개
    UNION ALL SELECT 339 AS race, '둘이서천천히' AS nickname, '11K 커플런의 교훈' AS title, '같이 뛰자던 사람이 옥계해변에서부터 신나서 먼저 가더라고요. 제가 차 키 들고 있다고 하니까 돌아옴 ㅋㅋ' AS content, 3987 AS delay_minutes, 126 AS views
    UNION ALL SELECT 339 AS race, '파도소리' AS nickname, '바람 소리까지 녹음됐네요' AS title, '헌화로에서 짧게 영상 남겼는데 제 헉헉대는 소리랑 바람밖에 안 들려요. 화면은 진짜 예쁩니다.' AS content, 11324 AS delay_minutes, 3 AS views
    UNION ALL SELECT 339 AS race, '빼빼로데이' AS nickname, '옥계까지 온 이유' AS title, '11km라는 애매한 숫자가 마음에 들어서 신청. 딱 11월 11일에 만난 저희 둘한텐 의미 있었어요.' AS content, 2446 AS delay_minutes, 143 AS views
    UNION ALL SELECT 339 AS race, '바다담기' AS nickname, '헌화로 시선 처리' AS title, '옆으로 고개 돌려 바다 보다가 자꾸 발이 옆으로 가길래 아예 서서 보고 갔습니다.' AS content, 9749 AS delay_minutes, 25 AS views
    UNION ALL SELECT 339 AS race, '물수건' AS nickname, '5키로도 좋던데요' AS title, '거리 짧다고 고민했던 게 무색하게 옥계해변에 한참 더 있다 왔어요. 발 씻을 수건 챙겨 가세요.' AS content, 5532 AS delay_minutes, 86 AS views
    -- 대회 1 · 후기 6개
    UNION ALL SELECT 1 AS race, '망월동산책자' AS nickname, '미사에서 드디어 안 걷고 5K' AS title, '경정공원 산책하다 뛰기 시작한 지 넉 달 만입니다. 맨날 쉬던 벤치 지나칠 때가 제일 뿌듯했어요.' AS content, 3386 AS delay_minutes, 44 AS views
    UNION ALL SELECT 1 AS race, '정대리퇴근해' AS nickname, '마지막 직선이 길어요' AS title, '멀리까지 보여서 다 왔다 싶을 때부터가 고비였습니다. 10km 뛰신 분들 마지막에 어떻게 그렇게 속도를 내시죠?' AS content, 10723 AS delay_minutes, 85 AS views
    UNION ALL SELECT 1 AS race, '하남토끼' AS nickname, '미사 공원 생각보다 큽니다' AS title, '가족들한테 공원에서 보자고 했더니 서로 다른 주차장에서 기다리고 있었음.' AS content, 1315 AS delay_minutes, 147 AS views
    UNION ALL SELECT 1 AS race, '형광별' AS nickname, '10K 후반 추월의 맛' AS title, '초반에 저를 앞서가던 형광 민소매를 마지막에 딱 따라잡았어요. 혼자 라이벌 삼아서 죄송합니다 ㅎㅎ' AS content, 7723 AS delay_minutes, 29 AS views
    UNION ALL SELECT 1 AS race, '일요일버스' AS nickname, '하남까지 버스로' AS title, '환승 한 번이라 편했습니다. 다만 뛰고 돌아갈 때는 버스 정류장 의자가 그렇게 귀하네요.' AS content, 3506 AS delay_minutes, 90 AS views
    UNION ALL SELECT 1 AS race, '생일빵' AS nickname, '생일 선물로 받은 참가권' AS title, '동생한테 갖고 싶은 거 없다 했더니 같이 뛸 기회를 줬습니다. 내년엔 그냥 케이크로 부탁한다.' AS content, 10809 AS delay_minutes, 151 AS views
    -- 대회 2 · 후기 7개
    UNION ALL SELECT 2 AS race, '별내곰' AS nickname, '도농까지 자전거로' AS title, '워밍업 삼아 자전거 타고 가서 10km 뛰고 왔습니다. 집에 올 때 오르막에서 결국 내려서 끌고 왔네요.' AS content, 7980 AS delay_minutes, 126 AS views
    UNION ALL SELECT 2 AS race, '다섯발짝' AS nickname, '5키로 29분대!' AS title, '남양주에서 첫 30분 컷. 끝나고 인증샷 찍는데 숨차서 손가락으로 2랑 9만 만들었네요.' AS content, 3797 AS delay_minutes, 3 AS views
    UNION ALL SELECT 2 AS race, '육공부부' AS nickname, '도농에서 환갑 기념' AS title, '남편 예순 기념으로 둘이 합쳐 10km 채우고 왔습니다. 내년엔 각자 10이 목표입니다.' AS content, 6592 AS delay_minutes, 33 AS views
    UNION ALL SELECT 2 AS race, '마라탕후루' AS nickname, '남양주 10K 페이스표' AS title, '손등에 2키로마다 목표 시간 적어 갔습니다. 땀 닦고 나니 얼굴로 옮겨가 있더군요.' AS content, 2375 AS delay_minutes, 94 AS views
    UNION ALL SELECT 2 AS race, '끈질긴발목' AS nickname, '운동장에 앉아서 신발 교체' AS title, '새 신발 신고 갈까 하다 늘 신던 걸로 골랐는데 발 편한 게 최고네요. 물집 없이 잘 마침.' AS content, 9678 AS delay_minutes, 155 AS views
    UNION ALL SELECT 2 AS race, '느릿한산책' AS nickname, '뒤에서 출발해 보니' AS title, '5K 처음 나오는 분들이 서로 격려하면서 달리는 분위기가 좋았어요. 마지막에 저까지 같이 파이팅 했습니다.' AS content, 5461 AS delay_minutes, 37 AS views
    UNION ALL SELECT 2 AS race, '도농역장' AS nickname, '저스트런 두 번째' AS title, '지난번엔 보관할 짐이 많아 정신없어서 이번엔 허리벨트 하나로 끝냈어요. 훨씬 홀가분했습니다.' AS content, 1244 AS delay_minutes, 98 AS views
    -- 대회 3 · 후기 8개
    UNION ALL SELECT 3 AS race, '엄마도뛴다' AS nickname, '화성 가족런 셋이서' AS title, '막내가 중간에 힘들다고 할까 봐 초콜릿 챙겨 갔는데 제가 먹었어요. 마지막엔 애가 제 손 끌고 들어갔습니다.' AS content, 1054 AS delay_minutes, 44 AS views
    UNION ALL SELECT 3 AS race, '반송동철수' AS nickname, '효 마라톤 이름값 했어요' AS title, '어머니랑 5km 걸어도 좋다고 나갔는데 어머니가 자꾸 뛰자고 하심. 내년엔 동생네까지 여섯 명 맞춰 보려고요.' AS content, 8391 AS delay_minutes, 85 AS views
    UNION ALL SELECT 3 AS race, '향남사거리' AS nickname, '우리는 6인 가족런' AS title, '단체사진에서 여섯 명 전부 눈 뜬 사진 찾기가 완주보다 어렵네요. 할머니가 액자 주문하셨대요.' AS content, 4208 AS delay_minutes, 126 AS views
    UNION ALL SELECT 3 AS race, '느린우체통' AS nickname, '커플 5K 신청하신 분들' AS title, '저희는 걷는 속도부터 달라 전날 동네에서 맞춰 보고 왔어요. 손잡고 골인하자는 약속 지켰습니다.' AS content, 10670 AS delay_minutes, 3 AS views
    UNION ALL SELECT 3 AS race, '우동한그릇' AS nickname, '하프 뛰고 다시 출발선으로' AS title, '가족들이 찍어 놓은 출발 영상 보니 제가 제일 신나게 손 흔들고 있더라고요. 결승 사진은 차마 못 올리겠어요.' AS content, 6487 AS delay_minutes, 44 AS views
    UNION ALL SELECT 3 AS race, '경기남부82' AS nickname, '화성 주차하고 걸어갈 때' AS title, '경기타운 안에서도 꽤 걸어야 해서 내린 곳을 지도에 찍어 뒀습니다. 끝나고 차 찾을 때 유용했어요.' AS content, 2304 AS delay_minutes, 85 AS views
    UNION ALL SELECT 3 AS race, '세아이와나' AS nickname, '가족런 나름의 규칙' AS title, '제일 느린 사람보다 열 걸음 이상 앞서가지 않기. 막판엔 제가 기준이 될 줄은 몰랐습니다.' AS content, 9641 AS delay_minutes, 126 AS views
    UNION ALL SELECT 3 AS race, '사위사랑' AS nickname, '화성에서 장인어른과' AS title, '두 분만 다녀오라는 아내 말에 어색할까 걱정했는데 군대 얘기 한 번에 5km 순삭이네요.' AS content, 8547 AS delay_minutes, 159 AS views
    -- 대회 290 · 후기 10개
    UNION ALL SELECT 290 AS race, '밤열한시' AS nickname, '날짜가 바뀐 10km' AS title, '미사에서 밤에 뛰는 건 처음입니다. 출발한 날이랑 운동 저장한 날이 달라서 하루 빠진 줄 알고 한참 뒤졌어요.' AS content, 4018 AS delay_minutes, 3 AS views
    UNION ALL SELECT 290 AS race, '야근탈출' AS nickname, '늦은 저녁은 피할걸' AS title, '밤에 달린다고 퇴근하고 국수 한 그릇 비우고 갔더니 계속 부대꼈습니다. 경정공원 밤공기는 진짜 좋았는데 아깝다.' AS content, 11355 AS delay_minutes, 44 AS views
    UNION ALL SELECT 290 AS race, '낮잠자두' AS nickname, '점심에 낮잠 필수' AS title, '늦게 출발하는 골드러시라 두 시간 자고 나왔습니다. 다 뛰고 나니 오히려 눈이 말똥말똥.' AS content, 3435 AS delay_minutes, 41 AS views
    UNION ALL SELECT 290 AS race, '물빛미사' AS nickname, '미사 야간 첫 참가' AS title, '경정공원 불빛 물에 비친 거 보고 다들 감탄했어요. 카메라가 눈만큼 못 담는 게 아쉽네요.' AS content, 10738 AS delay_minutes, 102 AS views
    UNION ALL SELECT 290 AS race, '계란두알' AS nickname, '야식 약속이 큰 힘' AS title, '친구가 끝나고 라면 먹자고 해서 마지막 2키로는 계란 넣을까 말까만 생각했습니다.' AS content, 6521 AS delay_minutes, 163 AS views
    UNION ALL SELECT 290 AS race, '자정산책' AS nickname, '자정을 넘긴 운동 기록' AS title, '금요일도 아닌데 자정 넘겨 밖에 있는 게 얼마 만인지. 열심히 놀다 온 기분이에요.' AS content, 2304 AS delay_minutes, 45 AS views
    UNION ALL SELECT 290 AS race, '안경잡이태훈' AS nickname, '안경 쓰시는 분들' AS title, '밤에 땀 묻은 렌즈로 조명 보니까 빛이 번져서 중간에 닦고 갔어요. 작은 수건 유용했습니다.' AS content, 9607 AS delay_minutes, 106 AS views
    UNION ALL SELECT 290 AS race, '카풀원정대' AS nickname, '골드러시 귀가 작전' AS title, '일행 넷이 차 한 대로 움직였어요. 막차 시간 안 봐도 되니 마음 편하더군요.' AS content, 5390 AS delay_minutes, 167 AS views
    UNION ALL SELECT 290 AS race, '졸린눈' AS nickname, '밤 열 시의 준비운동' AS title, '평소면 누워서 폰 볼 시간에 공원에서 제자리 뛰기라니. 엄마한테 사진 보냈더니 안 자냐고 답 왔네요.' AS content, 1173 AS delay_minutes, 49 AS views
    UNION ALL SELECT 290 AS race, '반짝팔찌' AS nickname, '팔에 찬 반사띠' AS title, '동생이 제 거 찍어 준다더니 영상에 빛나는 팔만 둥둥 떠다녀요. 덕분에 금방 알아봤다네요.' AS content, 8476 AS delay_minutes, 110 AS views
    -- 대회 278 · 후기 5개
    UNION ALL SELECT 278 AS race, '처인구민' AS nickname, '시청까지 가볍게 조깅' AS title, '용인시청이 집에서 가까워서 뛰어갔습니다. 갈 때 2km가 본 경기 5km보다 빨랐네요. 힘 어디다 쓰고 온 건지.' AS content, 537 AS delay_minutes, 85 AS views
    UNION ALL SELECT 278 AS race, '단팥소보로' AS nickname, '첫 커플런 성공' AS title, '남편이 자꾸 시계 보길래 아예 화면 가려 버렸어요. 덕분에 얘기하면서 5키로 같이 들어왔습니다.' AS content, 7874 AS delay_minutes, 126 AS views
    UNION ALL SELECT 278 AS race, '안전핀하나' AS nickname, '용인시청 앞 첫 단추' AS title, '출발 전에 번호표 거꾸로 단 걸 초등학생이 알려줬어요. 꼬마 선생님 고마워요.' AS content, 3364 AS delay_minutes, 171 AS views
    UNION ALL SELECT 278 AS race, '냉장고달력' AS nickname, '10키로 훈련 일지 마감' AS title, '냉장고에 붙여 둔 여덟 주짜리 표에 마지막 동그라미 쳤습니다. 그 옆에 완주 사진도 붙이려고요.' AS content, 10667 AS delay_minutes, 53 AS views
    UNION ALL SELECT 278 AS race, '우리각자' AS nickname, '우리 집은 각자 뛰기' AS title, '부부라도 속도 다르면 따로 가는 게 평화롭습니다. 만나서 서로 기록 칭찬까지 해 줌.' AS content, 6450 AS delay_minutes, 114 AS views
    -- 대회 262 · 후기 3개
    UNION ALL SELECT 262 AS race, '의령망개' AS nickname, '망개떡은 완주 뒤에' AS title, '의령 와서 떡부터 사 놓고 하프 뛰었어요. 후반에는 차에 있는 떡 생각만 났습니다.' AS content, 3691 AS delay_minutes, 3 AS views
    UNION ALL SELECT 262 AS race, '열일곱바퀴' AS nickname, '아들이랑 학생부 일반부 따로' AS title, '같은 5km면 비슷하게 들어오겠지 했는데 아들이 먼저 씻고 나올 기세더군요. 공설운동장에서 한참 기다렸답니다.' AS content, 11028 AS delay_minutes, 44 AS views
    UNION ALL SELECT 262 AS race, '맏형의위엄' AS nickname, '의령에서 형제 대결' AS title, '동생이 먼저 들어오는 건 예상했는데 공설운동장에서 신발까지 갈아 신고 기다릴 줄은 몰랐네요.' AS content, 2233 AS delay_minutes, 175 AS views
    -- 대회 266 · 후기 2개
    UNION ALL SELECT 266 AS race, '초록계단' AS nickname, '다랑논 앞에서 기록 포기' AS title, '남해까지 와서 땅만 보고 가기 싫어 중간중간 멈춰서 구경했어요. 10km 사진이 지난달 여행 때보다 많네요.' AS content, 1085 AS delay_minutes, 85 AS views
    UNION ALL SELECT 266 AS race, '미조항갈매기' AS nickname, '회룡마을 아침' AS title, '일행이 길을 잘못 들어서 마을 도착하자마자 뛰었습니다. 다음에는 전날 근처에서 자고 여유 있게 출발하려고요.' AS content, 8422 AS delay_minutes, 126 AS views
    -- 대회 273 · 후기 3개
    UNION ALL SELECT 273 AS race, '딸기꼭지' AS nickname, '거창에서 빨간 옷 입은 날' AS title, '드레스코드 맞춘다고 친구들이랑 빨간 티에 초록 양말 신고 갔어요. 따로 찍은 사진보다 넷이 같이 찍은 게 훨씬 귀엽습니다.' AS content, 1924 AS delay_minutes, 3 AS views
    UNION ALL SELECT 273 AS race, '서현이네' AS nickname, '베리베리런 덕에 생긴 취미' AS title, '딸기 좋아하는 동생 꼬셔서 같이 다녀왔는데 월요일에 먼저 뛰러 가자고 연락 왔네요. 이걸 노렸지!' AS content, 9261 AS delay_minutes, 44 AS views
    UNION ALL SELECT 273 AS race, '코바늘취미' AS nickname, '딸기 핀 하나씩' AS title, '거창 가기 전에 동생이 뜨개질로 만든 딸기 달고 뛰었어요. 어디서 받냐고 몇 분이 물으셔서 괜히 뿌듯.' AS content, 9536 AS delay_minutes, 57 AS views
    -- 대회 295 · 후기 9개
    UNION ALL SELECT 295 AS race, '물금너구리' AS nickname, '가산수변공원에서 10K' AS title, '양산 살면서도 이쪽은 처음 와 봐요. 혼자 뛰던 길이 지겨웠는데 주말에 종종 이리로 오려고요.' AS content, 2198 AS delay_minutes, 85 AS views
    UNION ALL SELECT 295 AS race, '쫑알쫑알' AS nickname, '말하면서 뛰는 속도' AS title, '친구랑 얘기하면서 가자는 약속은 2키로쯤 깨졌습니다. 둘 다 조용해지고 발소리만 들려서 웃겼어요.' AS content, 9535 AS delay_minutes, 126 AS views
    UNION ALL SELECT 295 AS race, '물금이웃' AS nickname, '가산에서 만난 이웃' AS title, '같은 동 사시는 분을 양산 대회에서 처음 인사했네요. 이제 엘리베이터에서 할 얘기가 생겼습니다.' AS content, 5319 AS delay_minutes, 118 AS views
    UNION ALL SELECT 295 AS race, '그늘한칸' AS nickname, '수변공원 햇살' AS title, '그늘에 있을 땐 몰랐는데 달리기 시작하니 금방 더워졌어요. 얇은 옷으로 갈아입고 나오길 잘했습니다.' AS content, 1102 AS delay_minutes, 179 AS views
    UNION ALL SELECT 295 AS race, '선두구경꾼' AS nickname, '5K 끝나고 한참 구경' AS title, '10키로 선두 들어오는 걸 가까이서 처음 봤습니다. 발이 땅에 머무는 시간이 저랑 아예 달라요.' AS content, 8405 AS delay_minutes, 61 AS views
    UNION ALL SELECT 295 AS race, '양산큰딸' AS nickname, '양산에서 신기록 하나' AS title, '가족 중 가장 빠른 10km 기록을 제가 가져왔습니다. 아빠가 다음 대회 알아보는 중이래요.' AS content, 4188 AS delay_minutes, 122 AS views
    UNION ALL SELECT 295 AS race, '미라클선데이' AS nickname, '아침잠과 맞바꾼 주말' AS title, '알람 세 개 맞춰 놓고 갔는데 다 뛰고 집에 와도 오전이라 신기. 주말이 길어졌어요.' AS content, 10596 AS delay_minutes, 183 AS views
    UNION ALL SELECT 295 AS race, '핀네개' AS nickname, '강바람에 날아갈 뻔' AS title, '배번호 아랫부분 안 고정했더니 내내 펄럭거려서 손으로 잡고 뛰었습니다. 핀은 네 개 다 씁시다.' AS content, 6379 AS delay_minutes, 65 AS views
    UNION ALL SELECT 295 AS race, '재잘이네' AS nickname, 'JUST RUN 이름대로' AS title, '이어폰 두고 와서 그냥 달렸어요. 물가에서 새 소리 들으며 가는 것도 꽤 괜찮더군요.' AS content, 2162 AS delay_minutes, 126 AS views
    -- 대회 318 · 후기 9개
    UNION ALL SELECT 318 AS race, '산타는직장인' AS nickname, 'P27 선택 잘했네요' AS title, '거제 오기 전엔 P37 할걸 싶었는데 오르막 두 번 겪고 마음 싹 바뀌었습니다. 내려올 때 허벅지가 덜덜 떨렸어요.' AS content, 3912 AS delay_minutes, 3 AS views
    UNION ALL SELECT 318 AS race, '돌멩이수집가' AS nickname, 'P15도 만만치 않음' AS title, '로드 15 생각하고 왔다가 크게 배웠습니다. 케이블카 쪽에서 위를 올려다보니 제가 저길 다녀왔다는 게 안 믿겼어요.' AS content, 11249 AS delay_minutes, 44 AS views
    UNION ALL SELECT 318 AS race, '케이블카타고싶다' AS nickname, 'P37 마치고 신발 벗으니' AS title, '양말 색이 아예 바뀌어 있네요. 거제 흙길 실컷 누비고 왔습니다. 게이터 하고 오신 분들이 부러웠어요.' AS content, 7066 AS delay_minutes, 85 AS views
    UNION ALL SELECT 318 AS race, '파노라마J' AS nickname, 'P62 끝에 남은 것' AS title, '배낭 어깨끈 자국 두 줄이랑 거제 바다 사진 세 장. 힘들다고 투덜댄 것치고는 또 가고 싶습니다.' AS content, 9465 AS delay_minutes, 8 AS views
    UNION ALL SELECT 318 AS race, '섬너머산' AS nickname, '케이블카 아래서 위를 보니' AS title, '출발 전엔 저 위까지 언제 가나 싶었는데 어느새 바다가 저 아래더라고요. P27 잘 다녀왔습니다.' AS content, 5248 AS delay_minutes, 69 AS views
    UNION ALL SELECT 318 AS race, '느긋한염소' AS nickname, '거제 내리막에서 양보' AS title, '좁은 길에서 뒤에 빠른 분 오면 먼저 보내고 쉬었어요. 덕분에 숨 고를 핑계가 생겼네요.' AS content, 1031 AS delay_minutes, 130 AS views
    UNION ALL SELECT 318 AS race, '형바라기' AS nickname, 'P100 기다린 가족 입장' AS title, '저는 P15 끝내고 형을 기다렸는데 기다리는 것도 체력전입니다. 형 들어올 때 목이 다 쉬게 소리 질렀어요.' AS content, 8334 AS delay_minutes, 12 AS views
    UNION ALL SELECT 318 AS race, '돌멩이하나' AS nickname, '진흙보다 무서운 잔돌' AS title, '발에 뭐 들어간 느낌이 나면 바로 털어야겠어요. 참고 내려오다 양말에 구멍 하나 냈습니다.' AS content, 4117 AS delay_minutes, 73 AS views
    UNION ALL SELECT 318 AS race, '참치마요' AS nickname, '산에서 먹은 주먹밥' AS title, '단것만 챙기다 이번에 김 주먹밥 작게 싸 왔는데 P37 중간에 제일 먼저 동났습니다.' AS content, 11420 AS delay_minutes, 134 AS views
    -- 대회 248 · 후기 10개
    UNION ALL SELECT 248 AS race, '경주빵한봉' AS nickname, '꽃잎이 신발 속까지' AS title, '경주 벚꽃 보러 몇 번 왔는데 달리면서 보니 또 다르네요. 집에서 깔창 빼다 분홍 꽃잎 한 장 발견했어요.' AS content, 4888 AS delay_minutes, 126 AS views
    UNION ALL SELECT 248 AS race, '보문동느림보' AS nickname, '하프보다 길었던 귀갓길' AS title, '뛸 때는 기분 좋았는데 끝나고 일행이랑 엇갈려서 한참 걸었어요. 보덕동 쪽에서 만날 분들은 건물 입구까지 정해 두세요.' AS content, 705 AS delay_minutes, 3 AS views
    UNION ALL SELECT 248 AS race, '봄비그친뒤' AS nickname, '경주 숙소 잡을 때 참고' AS title, '지도에서 보문 쪽 가깝다고 생각했는데 걸어가기는 애매했어요. 내년엔 아예 출발지까지 도보 경로부터 보고 예약하려고요.' AS content, 8042 AS delay_minutes, 44 AS views
    UNION ALL SELECT 248 AS race, '민트초코런' AS nickname, '벚꽃보다 사람 구경' AS title, '친구랑 분홍색으로 맞춰 입으면 눈에 잘 띄겠지 했는데 다들 같은 생각이었나 봐요 ㅋㅋ' AS content, 3859 AS delay_minutes, 85 AS views
    UNION ALL SELECT 248 AS race, '반월성야옹' AS nickname, '경주 10키로 후반에 힘냈어요' AS title, '앞에 가시던 분 등에 손글씨로 응원 문구가 붙어 있었어요. 읽으려고 바짝 따라가다 보니 이번 시즌 최고 기록입니다.' AS content, 11196 AS delay_minutes, 126 AS views
    UNION ALL SELECT 248 AS race, '꾸준할결심' AS nickname, '벚꽃길에선 이어폰 빼기' AS title, '한쪽 빼고 뛰다 나중엔 아예 주머니에 넣었어요. 사람들 박수 소리에 맞춰 뛰는 재미가 있더군요.' AS content, 7013 AS delay_minutes, 3 AS views
    UNION ALL SELECT 248 AS race, '경주최씨' AS nickname, '가방 찾는 곳이 헷갈렸어요' AS title, '다 뛰고 나니 정신이 없어서 맡긴 곳 반대편으로 갔습니다. 입구 사진 한 장 찍어 두면 좋겠더라고요.' AS content, 1955 AS delay_minutes, 44 AS views
    UNION ALL SELECT 248 AS race, '벚꽃엔딩아님' AS nickname, '올해도 언니랑 한 장' AS title, '작년에 섰던 나무를 사진 보며 겨우 찾았어요. 올해는 둘 다 5분씩 줄이고 얼굴이 한결 멀쩡합니다.' AS content, 9292 AS delay_minutes, 85 AS views
    UNION ALL SELECT 248 AS race, '신경주역' AS nickname, '하프 뛰고 바로 기차는 무리' AS title, '여유 있게 잡았다고 생각했는데 씻고 밥 먹고 이동하니 빠듯했습니다. 경주역에서 또 뛰었네요.' AS content, 5109 AS delay_minutes, 126 AS views
    UNION ALL SELECT 248 AS race, '은하수76' AS nickname, '첫 5K 무사히 마쳤습니다' AS title, '걷는 분들도 계셔서 부담 덜고 출발했어요. 꽃잎 밟는 소리까지 기억해 두고 싶었던 아침이었습니다.' AS content, 926 AS delay_minutes, 3 AS views
    -- 대회 255 · 후기 10개
    UNION ALL SELECT 255 AS race, '해병대아님' AS nickname, '종합운동장 근처에서 길 잃음' AS title, '포항 사는 친구만 믿고 따라갔다가 몸풀기 제대로 했습니다. 하프 출발 전부터 만 보 채울 뻔.' AS content, 6823 AS delay_minutes, 44 AS views
    UNION ALL SELECT 255 AS race, '포항댁영희' AS nickname, '아침 운동반 첫 단체 출전' AS title, '매일 다섯 명이 모여 걷다가 통일기원 5km 신청했어요. 마지막 분 들어오실 때 다 같이 이름 불러 드렸습니다.' AS content, 2640 AS delay_minutes, 85 AS views
    UNION ALL SELECT 255 AS race, '할매팬클럽' AS nickname, '포항에서 첫 가족 응원' AS title, '결승 근처에서 할머니가 우산 들고 기다리셨어요. 손 한번 흔들었더니 동네방네 자랑하셨다고.' AS content, 6308 AS delay_minutes, 16 AS views
    UNION ALL SELECT 255 AS race, '무알콜맥주' AS nickname, '하프 2주 전부터 금주' AS title, '약속 다 미루고 준비했는데 1분 줄었네요. 이 1분이 뭐라고 저녁 내내 기록표만 봤습니다.' AS content, 2091 AS delay_minutes, 77 AS views
    UNION ALL SELECT 255 AS race, '긴팔원숭이' AS nickname, '운동장 봄바람' AS title, '운동장에선 쌀쌀해서 긴팔 입었는데 2키로 만에 허리에 묶었어요. 사진에선 치마처럼 나왔네.' AS content, 9394 AS delay_minutes, 138 AS views
    UNION ALL SELECT 255 AS race, '등번호열둘' AS nickname, '다른 팀 응원도 받았어요' AS title, '제가 힘들어 보였는지 모르는 분들이 제 배번호 부르면서 박수 쳐 주셨어요. 꽤 먼 데까지 들렸습니다.' AS content, 5177 AS delay_minutes, 20 AS views
    UNION ALL SELECT 255 AS race, '이긴사람운전' AS nickname, '아내가 고른 포항 코스' AS title, '전 10km 뛰고 아내는 5km 다녀와서 만나기로 했어요. 먼저 들어온 사람이 운전하기로 한 건 잘한 결정입니다.' AS content, 960 AS delay_minutes, 81 AS views
    UNION ALL SELECT 255 AS race, '접이식방석' AS nickname, '첫 참가 준비물 하나' AS title, '종합운동장 바닥에 앉아 신발 갈아 신을 때 작은 방석이 요긴했습니다. 다음에도 챙겨갈래요.' AS content, 8263 AS delay_minutes, 142 AS views
    UNION ALL SELECT 255 AS race, '총무박씨' AS nickname, '통일기원 대회 동기 모임' AS title, '고등학교 동기들끼리 신청해서 꼴찌가 커피 샀어요. 제가 샀냐고요? 네.' AS content, 4046 AS delay_minutes, 24 AS views
    UNION ALL SELECT 255 AS race, '일등보단완주' AS nickname, '기록증을 본 아들의 질문' AS title, '엄마는 왜 달리면서 돈을 내냐고 하네요. 한참 설명하다 그냥 재밌어서라고 했습니다.' AS content, 11349 AS delay_minutes, 85 AS views
    -- 대회 345 · 후기 4개
    UNION ALL SELECT 345 AS race, '대게좋아' AS nickname, '고래불 바다 보며 10km' AS title, '영덕은 늘 겨울에만 왔는데 여름 바다 색이 이렇군요. 모자 챙이 자꾸 들려서 나중엔 거꾸로 쓰고 달렸어요.' AS content, 1337 AS delay_minutes, 126 AS views
    UNION ALL SELECT 345 AS race, '오십분벽' AS nickname, '해변 하프 욕심냈네요' AS title, '바다 가까우면 시원할 줄 알았는데 땀이 장난 아니었습니다. 15 넘어서는 페이스 알림 끄고 그냥 완주에 만족했어요.' AS content, 7799 AS delay_minutes, 3 AS views
    UNION ALL SELECT 345 AS race, '고래불바람' AS nickname, '고래불에서 모자 교환' AS title, '제 건 자꾸 벗겨지고 남편 건 너무 조인다길래 바꿔 썼더니 딱입니다. 이대로 소유권 이전.' AS content, 6237 AS delay_minutes, 146 AS views
    UNION ALL SELECT 345 AS race, '휴게소호두' AS nickname, '영덕 내려가는 길에' AS title, '휴게소마다 비슷한 옷차림이라 반가웠어요. 설마 했는데 아침에 본 분을 해변에서 또 만났습니다.' AS content, 2020 AS delay_minutes, 28 AS views
    -- 대회 346 · 후기 9개
    UNION ALL SELECT 346 AS race, '섬마을우체부' AS nickname, '배 타고 와서 뛰는 맛' AS title, '울릉도 가는 배에서부터 배번호 단 가방이 보이니 반갑더라고요. 5km 끝나고는 운동화 그대로 섬 구경 다녔습니다.' AS content, 5056 AS delay_minutes, 44 AS views
    UNION ALL SELECT 346 AS race, '울렁울렁' AS nickname, '울릉 하프 완주 신고' AS title, '배멀미 때문에 전날 저녁을 거의 못 먹었어요. 초반부터 속도를 낮추고 갔더니 오히려 끝에 여력이 남았습니다.' AS content, 873 AS delay_minutes, 85 AS views
    UNION ALL SELECT 346 AS race, '버킷리스트' AS nickname, '울릉도 풀 버킷리스트' AS title, '몇 년째 방 벽에 붙여 둔 목록에서 드디어 하나 지웠습니다. 한동안 섬 사진만 봐도 그때 생각날 것 같네요.' AS content, 9323 AS delay_minutes, 89 AS views
    UNION ALL SELECT 346 AS race, '박옷걸이' AS nickname, '섬으로 가는 짐 꾸리기' AS title, '운동복 널 곳이 마땅치 않아 옷걸이 두 개가 그렇게 아쉬웠어요. 다음 울릉 원정 땐 챙깁니다.' AS content, 5106 AS delay_minutes, 150 AS views
    UNION ALL SELECT 346 AS race, '섬푸른날' AS nickname, '바다가 그렇게 파랄 수가' AS title, '10키로 뛰다 수평선 보느라 속도가 저절로 느려졌습니다. 여행 겸 신청한 거라 대만족.' AS content, 889 AS delay_minutes, 32 AS views
    UNION ALL SELECT 346 AS race, '나혼자원정' AS nickname, '배편부터 잡고 참가' AS title, '같이 오려던 사람들이 일정 조율에 실패해 혼자 왔습니다. 그래도 완주 사진 찍어 줄 동행은 현지에서 생겼어요.' AS content, 8192 AS delay_minutes, 93 AS views
    UNION ALL SELECT 346 AS race, '달구벌곰' AS nickname, '울릉에서 만난 동향 사람' AS title, '말투 듣고 혹시 대구에서 왔냐고 하시더니 옆 동네 분이셨습니다. 육지에서 같이 뛰기로 했어요.' AS content, 3975 AS delay_minutes, 154 AS views
    UNION ALL SELECT 346 AS race, '명이장아찌' AS nickname, '달리고 먹는 명이나물' AS title, '섬에 왔으니 특별한 걸 먹자 해 놓고 결국 공깃밥에 명이나물만 계속 싸 먹었어요. 하프 뒤엔 밥이 최고.' AS content, 11278 AS delay_minutes, 36 AS views
    UNION ALL SELECT 346 AS race, '작아진우리' AS nickname, '문화체험장 앞 단체샷' AS title, '찍어 주신 분이 배경 살리려고 한참을 뒤로 가 주셨습니다. 작게 나온 우리보다 울릉도가 주인공이에요.' AS content, 7061 AS delay_minutes, 97 AS views
    -- 대회 347 · 후기 3개
    UNION ALL SELECT 347 AS race, '철의다리' AS nickname, '송도에서 아들과 한판' AS title, '철강마라톤 학생 5km 나간 아들이 아빠는 10이라 두 배 힘들겠다고 하더군요. 막상 기록 보니 아들 두 배보다도 늦네요.' AS content, 9650 AS delay_minutes, 126 AS views
    UNION ALL SELECT 347 AS race, '물회곱빼기' AS nickname, '골인하고 바로 점심' AS title, '포항수협 쪽에서 출발하는 걸 보고 메뉴는 진작 정해 놨죠. 열심히 달리고 먹는 물회 한 그릇 최고였습니다.' AS content, 5467 AS delay_minutes, 3 AS views
    UNION ALL SELECT 347 AS race, '송도아침' AS nickname, '송도 바닷가 뛰는 토박이' AS title, '늘 저녁에만 보던 회센터 근처가 러너들로 가득하니 낯설었어요. 이른 시간에 보는 바다도 좋네요.' AS content, 1949 AS delay_minutes, 158 AS views
    -- 대회 270 · 후기 3개
    UNION ALL SELECT 270 AS race, '오월의편지' AS nickname, '5.18km를 걸음 섞어' AS title, '어머니와 민주묘지에 들렀다 왔습니다. 평소엔 기록부터 확인하는데 오늘은 집에 와서야 시계를 봤네요.' AS content, 5604 AS delay_minutes, 44 AS views
    UNION ALL SELECT 270 AS race, '평일조깅' AS nickname, '오래 기억할 광주 10km' AS title, '혼자 신청해 조용히 다녀왔어요. 돌아가는 차에서 아버지한테 오늘 어디서 달렸는지 말씀드리니 한참 이야기를 해 주셨습니다.' AS content, 546 AS delay_minutes, 85 AS views
    UNION ALL SELECT 270 AS race, '기억의숲' AS nickname, '조용히 다녀온 오월' AS title, '10km 뛰고 바로 집에 가려다가 민주묘지에 조금 더 머물렀습니다. 다음에는 아이와 함께 오고 싶어요.' AS content, 7883 AS delay_minutes, 126 AS views
    -- 대회 291 · 후기 4개
    UNION ALL SELECT 291 AS race, '금남로기억' AS nickname, '전남대에서 출발하며' AS title, '학창 시절 다녔던 길을 딸과 함께 달렸어요. 도청 가는 길이라는 이름 덕분에 집에서도 오월에 관한 대화가 이어졌습니다.' AS content, 10900 AS delay_minutes, 3 AS views
    UNION ALL SELECT 291 AS race, '소금꽃' AS nickname, '5.18을 시계에 남겼습니다' AS title, '평소처럼 5에서 끌 뻔했는데 오늘은 마지막 180미터까지 꼭 채우고 싶더라고요.' AS content, 6717 AS delay_minutes, 44 AS views
    UNION ALL SELECT 291 AS race, '저녁노을빛' AS nickname, '함께 걸어 준 친구' AS title, '전남대에서부터 제 걸음에 맞춰 준 친구에게 고맙습니다. 둘이 도청 가는 길을 다시 걸어 보기로 했어요.' AS content, 9252 AS delay_minutes, 40 AS views
    UNION ALL SELECT 291 AS race, '전대후문' AS nickname, '짧은 거리 긴 여운' AS title, '5.18km가 끝나고도 한참 대화를 나눴어요. 광주에서 자란 제게는 올해 가장 기억에 남을 달리기였습니다.' AS content, 5035 AS delay_minutes, 101 AS views
    -- 대회 312 · 후기 3개
    UNION ALL SELECT 312 AS race, '풍암동야옹' AS nickname, '월드컵경기장 앞 10K' AS title, '집 앞 코스인데 배번호 하나 달았다고 심박이 이렇게 오르나요. 3km 지나서야 평소 리듬이 돌아왔어요.' AS content, 9734 AS delay_minutes, 85 AS views
    UNION ALL SELECT 312 AS race, '은빛운동화' AS nickname, '광주에서 1시간 벽 넘김' AS title, '59분 48초. 시계 누르는 손이 떨려서 랩 버튼만 두 번 눌렀습니다 ㅎㅎ' AS content, 5551 AS delay_minutes, 126 AS views
    UNION ALL SELECT 312 AS race, '광주맑음' AS nickname, '광주 더레이스 첫 출전' AS title, '연습을 트레드밀로만 하다 밖에 나오니 속도 맞추기가 어렵더군요. 그래도 월드컵경기장 앞에서 시작하는 맛이 있었습니다.' AS content, 818 AS delay_minutes, 162 AS views
    -- 대회 319 · 후기 10개
    UNION ALL SELECT 319 AS race, '한층만더' AS nickname, '광주대 계단에서 협상' AS title, '한 층만 더 가고 쉬자고 저랑 계속 협상했습니다. 2.1km 보고 가볍게 생각했던 과거의 나 반성해라.' AS content, 10573 AS delay_minutes, 3 AS views
    UNION ALL SELECT 319 AS race, '계단은한칸씩' AS nickname, '수직 마라톤 다음 날' AS title, '학교에서 계단 두 칸씩 오르던 버릇 나와서 초반에 퍼졌습니다. 오늘 출근길엔 엘리베이터만 탔어요.' AS content, 6390 AS delay_minutes, 44 AS views
    UNION ALL SELECT 319 AS race, '허벅지살려' AS nickname, '계단에서 손을 어디에' AS title, '처음엔 팔 휘두르고 갔는데 나중엔 양손으로 제 허벅지를 밀면서 올라갔습니다. 웃을 힘도 없었어요.' AS content, 8121 AS delay_minutes, 44 AS views
    UNION ALL SELECT 319 AS race, '2점1' AS nickname, '짧아서 더 매운 2.1' AS title, '운동 앱에 찍힌 거리 보고 동생이 왜 벌써 왔냐길래 내년에 같이 가자고 했습니다.' AS content, 3904 AS delay_minutes, 105 AS views
    UNION ALL SELECT 319 AS race, '캠퍼스투어' AS nickname, '광주대 후배랑 나란히' AS title, '동아리 후배한테 학교 구경 제대로 시켜 달랬더니 수직 마라톤을 소개해 주더군요. 잊을 수 없는 캠퍼스 투어였습니다.' AS content, 11207 AS delay_minutes, 166 AS views
    UNION ALL SELECT 319 AS race, '숫자세기' AS nickname, '층수 세다가 놓침' AS title, '머릿속으로 숫자 세면 좀 덜 힘들 줄 알았어요. 중간부터는 같은 숫자만 계속 세고 있었네요.' AS content, 6990 AS delay_minutes, 48 AS views
    UNION ALL SELECT 319 AS race, '햄스트링K' AS nickname, '평지 연습만 한 결과' AS title, '숨보다 앞벅지가 먼저 비명을 지르네요. 뛰던 자세 그대로 올라가려 했던 게 패인인 듯.' AS content, 2773 AS delay_minutes, 109 AS views
    UNION ALL SELECT 319 AS race, '한계단더' AS nickname, '아파트 계단파의 도전' AS title, '매일 집까지 걸어 올라가는 사람인데도 여긴 달랐어요. 앞사람 속도에 자꾸 휘말리더라고요.' AS content, 9181 AS delay_minutes, 170 AS views
    UNION ALL SELECT 319 AS race, '가벼운양손' AS nickname, '짐은 최대한 가볍게' AS title, '손에 물병 든 게 은근 거슬렸습니다. 수직은 양손 자유롭게 가는 게 제일 편하네요.' AS content, 4964 AS delay_minutes, 52 AS views
    UNION ALL SELECT 319 AS race, '심박주의보' AS nickname, '광주대에서 찍은 최고 심박' AS title, '2.1km 기록에 심박 그래프가 무슨 로켓 발사 같음. 저녁에 가족들한테 보여 주니 다들 웃었습니다.' AS content, 747 AS delay_minutes, 113 AS views
    -- 대회 500 · 후기 7개
    UNION ALL SELECT 500 AS race, '서석대구름' AS nickname, '무등산 16K의 마지막 3km' AS title, '올라갈 땐 괜찮았는데 내리막에서 발가락이 앞에 닿아 속도를 못 냈어요. 다음엔 끈을 다시 묶고 내려가야겠습니다.' AS content, 9407 AS delay_minutes, 85 AS views
    UNION ALL SELECT 500 AS race, '등산화벗고' AS nickname, '36 끝내니 해방감이' AS title, '무등산은 익숙해서 자신 있었는데 달리는 사람 따라가다간 큰일 나겠더라고요. 중간부터 제 걸음으로 바꾸고 경치도 좀 봤습니다.' AS content, 5224 AS delay_minutes, 126 AS views
    UNION ALL SELECT 500 AS race, '구름비행' AS nickname, '무등산 47 마친 소감' AS title, '마지막 몇 킬로는 경사 조금만 있어도 한숨부터 나오더군요. 다 지나고 나니 산에서 본 구름만 기억납니다.' AS content, 8050 AS delay_minutes, 174 AS views
    UNION ALL SELECT 500 AS race, '여분한켤레' AS nickname, '16도 산은 산' AS title, '친구가 챙겨 준 여벌 양말을 반쯤 갔을 때 꺼냈어요. 그 작은 봉지가 그렇게 고마울 줄이야.' AS content, 3833 AS delay_minutes, 56 AS views
    UNION ALL SELECT 500 AS race, '오래된등산객' AS nickname, '광주 내려와서 첫 트레일' AS title, '등산할 때 쉬던 자리에서 이번에도 쉬었습니다. 습관 무섭네요.' AS content, 11136 AS delay_minutes, 117 AS views
    UNION ALL SELECT 500 AS race, '양보감사' AS nickname, '길 비켜 주시던 분들' AS title, '올라가며 마주친 등산객들이 힘내라고 길을 내주셨어요. 숨이 차서 인사를 못 드린 분들이 마음에 걸립니다.' AS content, 6919 AS delay_minutes, 178 AS views
    UNION ALL SELECT 500 AS race, '발끝시선' AS nickname, '무등산 사진이 온통 바닥' AS title, '가슴에 달아 둔 카메라 각도를 너무 내렸네요. 세 시간짜리 등산화 리뷰가 됐습니다.' AS content, 2702 AS delay_minutes, 60 AS views
    -- 대회 299 · 후기 2개
    UNION ALL SELECT 299 AS race, '두류동아빠' AS nickname, '4km 중 제일 빠른 건' AS title, '야외음악당에서 사진 찍자니까 도망가는 둘째였습니다. 다 뛰고도 놀 힘이 남았다니 부럽네요.' AS content, 11121 AS delay_minutes, 3 AS views
    UNION ALL SELECT 299 AS race, '노란우산' AS nickname, '아이 눈높이에서 본 대회' AS title, '손잡고 출발했는데 나중엔 옆 친구랑 나란히 가더라고요. 뒤에서 둘이 얘기하며 걷는 모습만 찍어 왔습니다.' AS content, 6938 AS delay_minutes, 44 AS views
    -- 대회 310 · 후기 4개
    UNION ALL SELECT 310 AS race, '침산동참새' AS nickname, '노원체육공원 잔디 옆에서' AS title, '몸 풀 공간 찾느라 조금 헤맸어요. 10키로 출발 전에 친구랑 가볍게 한 바퀴 돈 게 큰 도움 됐네요.' AS content, 7075 AS delay_minutes, 85 AS views
    UNION ALL SELECT 310 AS race, '오분삼십초' AS nickname, '양말 짝짝이로 개인 최고' AS title, '대구 5km 출발 직전에 발견했습니다. 사진엔 티 나지만 기록이 좋아서 당분간 이렇게 신을까 봐요.' AS content, 2017 AS delay_minutes, 126 AS views
    UNION ALL SELECT 310 AS race, '풋살말고런' AS nickname, '노원체육공원 가는 길' AS title, '아침에 축구하러 가시는 분들 따라가니 바로 찾았어요. 운동복 입은 사람은 전부 대회 나가는 줄.' AS content, 9110 AS delay_minutes, 121 AS views
    UNION ALL SELECT 310 AS race, '막내의반란' AS nickname, '대구 10km에 동생 입문' AS title, '마지막엔 동생이 저보고 먼저 가라더니 골인 직전 저를 제쳤어요. 아직도 억울함.' AS content, 4893 AS delay_minutes, 182 AS views
    -- 대회 335 · 후기 6개
    UNION ALL SELECT 335 AS race, '마일리지제로' AS nickname, '더레이스 대구 복귀전' AS title, '두 달 쉬고 나간 첫 10K입니다. 반쯤 가니 숨보다 다리가 먼저 무거워져서 마지막엔 살살 뛰었습니다.' AS content, 10794 AS delay_minutes, 3 AS views
    UNION ALL SELECT 335 AS race, '현진입니다' AS nickname, '자매끼리 10키로' AS title, '먼저 들어가면 커피 사기로 했는데 동생이 진심으로 뛰더군요. 졌지만 비싼 걸로 얻어먹었어요.' AS content, 6611 AS delay_minutes, 44 AS views
    UNION ALL SELECT 335 AS race, '둘씩다섯' AS nickname, '10키로를 다섯 번으로' AS title, '2km씩 다섯 구간이라고 쪼개 생각하니 버틸 만했습니다. 마지막 한 구간은 생각할 정신도 없었지만요.' AS content, 676 AS delay_minutes, 64 AS views
    UNION ALL SELECT 335 AS race, '단체사진담당' AS nickname, '대구 원정의 수확' AS title, '동호회 유니폼 맞추고 처음 같이 뛰었습니다. 스타트 전에 열두 명 모인 사진 한 장으로 회비 뽑았어요.' AS content, 7979 AS delay_minutes, 125 AS views
    UNION ALL SELECT 335 AS race, '배터리3퍼' AS nickname, '손목시계 대신 친구' AS title, '시계 충전을 깜빡했는데 친구가 매번 시간 알려 줬습니다. 끝나고 배터리 좀 충전하고 살라고 잔소리 들었어요.' AS content, 3762 AS delay_minutes, 7 AS views
    UNION ALL SELECT 335 AS race, '십키로의맛' AS nickname, '일요일엔 늦잠파였는데' AS title, '요즘은 주말마다 대회 검색하네요. 대구 더레이스에서 10km 끊고 나니 다음 기록이 궁금해져요.' AS content, 11065 AS delay_minutes, 68 AS views
    -- 대회 445 · 후기 7개
    UNION ALL SELECT 445 AS race, '달서구민' AS nickname, '호림강나루에서 만난 옛 동료' AS title, '이직하고 삼 년 만에 만난 대리님이랑 출발 전까지 수다 떨었습니다. 후반에 다시 만나 같이 들어온 게 제일 신기해요.' AS content, 11068 AS delay_minutes, 85 AS views
    UNION ALL SELECT 445 AS race, '가을전어' AS nickname, '달서에서 하프 첫 완주' AS title, '마지막 1키로쯤 눈앞에 있는 분만 따라가자 했어요. 끝나고 감사하다고 하고 싶었는데 사람들 속에 사라지셨네요.' AS content, 6885 AS delay_minutes, 126 AS views
    UNION ALL SELECT 445 AS race, '성서공단' AS nickname, '달서에서 만난 페이스 친구' AS title, '말 걸 힘은 없어서 손짓으로만 앞뒤 바꿔 가며 달렸습니다. 마지막에 둘 다 웃으며 들어와서 기분 좋네요.' AS content, 2702 AS delay_minutes, 3 AS views
    UNION ALL SELECT 445 AS race, '크레파스' AS nickname, '호림강나루에서 기다리던 딸' AS title, '딸이 스케치북에 아빠 이름을 너무 조그맣게 써 와서 집에 와서야 읽었습니다. 지금 책상 앞에 붙여 놨어요.' AS content, 6848 AS delay_minutes, 129 AS views
    UNION ALL SELECT 445 AS race, '가을햇빛' AS nickname, '달서 가을 아침' AS title, '출발할 땐 긴장해서 몰랐는데 몸 풀리고 나니 달리기 참 좋은 날이었네요. 오랜만에 선선한 바람 실컷 맞았습니다.' AS content, 2631 AS delay_minutes, 11 AS views
    UNION ALL SELECT 445 AS race, '무사귀환' AS nickname, '이번엔 안 쥐났어요' AS title, '작년 하프에서 막판에 다리가 굳어서 고생했어요. 달서에서는 조금씩 속도를 올렸더니 끝까지 편안했습니다.' AS content, 9934 AS delay_minutes, 72 AS views
    UNION ALL SELECT 445 AS race, '야근없는팀장' AS nickname, '직장 선배 따라 나간 날' AS title, '퇴근 때마다 같이 뛰자는 선배를 피해 다녔는데 이제 제가 먼저 메신저 보냅니다. 대회 효과가 크네요.' AS content, 4822 AS delay_minutes, 133 AS views
    -- 대회 469 · 후기 8개
    UNION ALL SELECT 469 AS race, '산격동두부' AS nickname, '금호강에서 엄마랑 5km' AS title, '산격야영장에 돗자리 챙겨 가길 잘했어요. 다 뛰고 둘이 앉아서 싸 온 김밥 먹는데 소풍 같았습니다.' AS content, 9164 AS delay_minutes, 44 AS views
    UNION ALL SELECT 469 AS race, '발바닥불남' AS nickname, '북구사랑 10K 후기' AS title, '강변에서 혼자 뛸 때보다 페이스가 20초 빨랐어요. 대신 돌아올 때는 계단 내려가기가 영 불편했네요.' AS content, 4981 AS delay_minutes, 85 AS views
    UNION ALL SELECT 469 AS race, '산격캠퍼' AS nickname, '산격야영장에서 만난 텐트들' AS title, '소풍 온 것 같은 분위기에 신나서 사진부터 찍었어요. 막상 10km 뛰고 나니 누울 자리부터 찾게 되네요.' AS content, 605 AS delay_minutes, 15 AS views
    UNION ALL SELECT 469 AS race, '자유시간중' AS nickname, '금호강 옆 혼자만의 시간' AS title, '아이 낳고 처음으로 혼자 아침을 통째로 썼습니다. 5키로가 짧게 느껴진 건 오늘이 처음이에요.' AS content, 7908 AS delay_minutes, 76 AS views
    UNION ALL SELECT 469 AS race, '슬로모션' AS nickname, '북구사랑 막판 200' AS title, '친구가 저 앞에서 카메라 들고 뛰어오길래 웃으며 들어갔는데 동영상이 슬로모션이었답니다. 볼살까지 출렁출렁.' AS content, 3691 AS delay_minutes, 137 AS views
    UNION ALL SELECT 469 AS race, '새보는사람' AS nickname, '금호강에 오리 있던데' AS title, '뛰다 새 구경 하느라 친구 놓쳤어요. 다 끝나고 보니 친구도 다른 데서 새 찍고 있었음.' AS content, 10994 AS delay_minutes, 19 AS views
    UNION ALL SELECT 469 AS race, '점심은내가' AS nickname, '북구에서 뛴 우리 부서' AS title, '점심 내기라 다들 진심이었어요. 부장님이 제일 빨라서 누가 계산할지 눈치 봤네요.' AS content, 6777 AS delay_minutes, 80 AS views
    UNION ALL SELECT 469 AS race, '이모네집' AS nickname, '대구 사는 이모 덕분에' AS title, '전날 이모네 자고 걸어서 대회장 갔습니다. 끝나고도 걸어가면 된다고 큰소리쳤다가 결국 마중 부탁드렸어요.' AS content, 2560 AS delay_minutes, 141 AS views
    -- 대회 284 · 후기 6개
    UNION ALL SELECT 284 AS race, '갑천오리' AS nickname, '세 하천만큼 긴 하프' AS title, '엑스포 시민광장에 도착하니 익숙한 얼굴이 여기저기 보여서 힘이 났습니다. 주말마다 갑천 뛰시는 분들 다 오신 듯.' AS content, 10878 AS delay_minutes, 126 AS views
    UNION ALL SELECT 284 AS race, '손잡고한걸음' AS nickname, '가족코스로 다녀왔어요' AS title, '아이가 제 배번호를 달아 주느라 옷에 구멍을 여럿 냈네요. 집에 와서도 자기가 또 달아 주겠답니다.' AS content, 6695 AS delay_minutes, 3 AS views
    UNION ALL SELECT 284 AS race, '오리발대신' AS nickname, '수영반 사람들과 갑천 나들이' AS title, '물속에선 제가 제일 빠른데 밖에선 꼴찌네요. 저 기다려 준다고 다들 고생 많았습니다.' AS content, 2512 AS delay_minutes, 44 AS views
    UNION ALL SELECT 284 AS race, '물한모금더' AS nickname, '3대하천 10K에 재도전' AS title, '작년에는 걷고 뛰고를 반복했는데 이번엔 물 마실 때 빼고 계속 달렸어요. 그걸로 충분한 하루.' AS content, 9863 AS delay_minutes, 23 AS views
    UNION ALL SELECT 284 AS race, '응원석일열' AS nickname, '엑스포 광장에서 헤어진 세 식구' AS title, '아빠는 하프 엄마는 10 저는 5. 혼자 기다리기 심심할까 봐 책 가져갔는데 응원하느라 한 장도 못 읽음.' AS content, 5646 AS delay_minutes, 84 AS views
    UNION ALL SELECT 284 AS race, '책한장' AS nickname, '가족코스 유니폼은 잠옷 색깔' AS title, '아이들이 골라서 다 같이 연보라색 입고 갔어요. 멀리서도 금방 눈에 들어와서 의외로 편했습니다.' AS content, 534 AS delay_minutes, 145 AS views
    -- 대회 287 · 후기 6개
    UNION ALL SELECT 287 AS race, '풀잎관찰자' AS nickname, '다다다런 중에 새 구경' AS title, '과학관 앞에서 만난 친구가 새 이름을 줄줄 알아서 5키로 내내 해설 들으며 뛰었어요. 러닝보다 탐조에 더 소질 있을지도.' AS content, 2649 AS delay_minutes, 85 AS views
    UNION ALL SELECT 287 AS race, '연구소막내' AS nickname, '실험실 단체 10km' AS title, '다들 운동 안 한다더니 저만 진심으로 안 했습니다. 월요일부터 점심시간 산책이라도 끼워 달라고 했어요.' AS content, 9986 AS delay_minutes, 126 AS views
    UNION ALL SELECT 287 AS race, '견학온어른' AS nickname, '과학관에 운동복 입고' AS title, '학생 때 견학 왔던 과학관에서 이제는 배번호 달고 있다니 시간 참 빠르네요.' AS content, 7837 AS delay_minutes, 27 AS views
    UNION ALL SELECT 287 AS race, '도감수집가' AS nickname, '생물다양성이라는 말' AS title, '대회 이름이 어려워서 애한테 설명해 주다 같이 도감 찾아봤습니다. 뛰고 난 뒤에도 얘깃거리가 남아서 좋아요.' AS content, 3620 AS delay_minutes, 88 AS views
    UNION ALL SELECT 287 AS race, '칠판글씨' AS nickname, '다다다런 10K 기록 공개' AS title, '1시간 3분입니다. 실험실 칠판에 적어 놨더니 누가 내년 목표 59분이라고 밑에 써 놨어요.' AS content, 10923 AS delay_minutes, 149 AS views
    UNION ALL SELECT 287 AS race, '초록연구원' AS nickname, '연구단지 주말 풍경' AS title, '출근할 땐 회색 건물만 보이더니 뛰면서 보니 나무가 참 많더라고요. 집에 가는 길도 일부러 돌아갔습니다.' AS content, 6706 AS delay_minutes, 31 AS views
    -- 대회 297 · 후기 9개
    UNION ALL SELECT 297 AS race, '밥심으로' AS nickname, '4km라 친구 설득 성공' AS title, '5는 싫다던 친구가 4라니까 왔어요. 시민광장에 돌아와서는 다음에 10도 가자네요. 증인 구합니다.' AS content, 7808 AS delay_minutes, 3 AS views
    UNION ALL SELECT 297 AS race, '유성온천' AS nickname, '식품안전 하프와 아침밥' AS title, '처음으로 아침에 밥 반 공기 먹고 출발했어요. 늘 16km 근처에서 오던 허기가 덜해서 마지막까지 집중했습니다.' AS content, 3625 AS delay_minutes, 44 AS views
    UNION ALL SELECT 297 AS race, '만보내기' AS nickname, '식품안전 4키로 후기' AS title, '초등 동창하고 만보 걷기 내기하다 여기까지 왔어요. 오늘은 둘 다 만 보 넘겨서 무승부입니다.' AS content, 2489 AS delay_minutes, 92 AS views
    UNION ALL SELECT 297 AS race, '초코바반쪽' AS nickname, '간식 주머니 비우기' AS title, '하프 뛰면서 먹으려고 챙긴 것들을 출발 전에 절반이나 먹었습니다. 긴장하면 뭐가 자꾸 당기네요.' AS content, 9792 AS delay_minutes, 153 AS views
    UNION ALL SELECT 297 AS race, '키재기' AS nickname, '광장 바닥에 그려진 우리 그림자' AS title, '아들이랑 손잡고 찍은 그림자 사진 하나 남겼어요. 몇 년 뒤에 누가 더 큰지 다시 찍어 보려고요.' AS content, 5575 AS delay_minutes, 35 AS views
    UNION ALL SELECT 297 AS race, '오늘부터하프' AS nickname, '대전 하프에서 처음 본 숫자' AS title, '시계에 21 찍힌 걸 보니 신기해서 달리면서 화면 사진까지 남겼습니다. 사진은 전부 흐릿하지만요.' AS content, 463 AS delay_minutes, 96 AS views
    UNION ALL SELECT 297 AS race, '졸업생A' AS nickname, '동아리에서 단체로 간 식품안전런' AS title, '과 행사처럼 신청했는데 졸업한 선배들까지 오셨어요. 달리고 나서 급 동문회 열린 게 재밌었습니다.' AS content, 7766 AS delay_minutes, 157 AS views
    UNION ALL SELECT 297 AS race, '열쇠소리' AS nickname, '반바지 주머니의 함정' AS title, '열 키로 내내 차 키가 허벅지를 때렸어요. 다음엔 지퍼 달린 허리 주머니로 갑니다.' AS content, 3549 AS delay_minutes, 39 AS views
    UNION ALL SELECT 297 AS race, '갈마동택시' AS nickname, '대전역까지는 택시로' AS title, '갈 때는 시민광장까지 버스로 잘 갔는데 완주 후엔 환승할 자신이 없었습니다. 셋이 나눠 내니 괜찮았어요.' AS content, 10852 AS delay_minutes, 100 AS views
    -- 대회 298 · 후기 9개
    UNION ALL SELECT 298 AS race, '벚꽃없는벚꽃한터' AS nickname, '벚꽃한터 집결 팁' AS title, '같은 장소라도 지도 앱마다 찍히는 위치가 조금 달랐어요. 친구한테 위치 공유하고 나니 금방 만났습니다.' AS content, 882 AS delay_minutes, 85 AS views
    UNION ALL SELECT 298 AS race, '분홍초시계' AS nickname, '대전 10K 반반 전략' AS title, '전반 30분 후반 28분. 앞에서 다들 지나갈 때 참는 게 제일 힘들었습니다.' AS content, 8219 AS delay_minutes, 126 AS views
    UNION ALL SELECT 298 AS race, '한터기록장' AS nickname, '벚꽃한터라는 이름 때문에' AS title, '벚꽃 시즌에 찍어 둔 예전 사진 찾아서 같은 자리에서 한 장 더 남겼습니다. 풍경이 완전 달라요.' AS content, 6635 AS delay_minutes, 161 AS views
    UNION ALL SELECT 298 AS race, '반만왔다' AS nickname, '첫 10K를 대전에서' AS title, '5km까진 별거 아니라고 생각했어요. 그걸 한 번 더 해야 한다는 사실을 깨닫기 전까지는요.' AS content, 2418 AS delay_minutes, 43 AS views
    UNION ALL SELECT 298 AS race, '영상감독님' AS nickname, '더레이스 비공식 사진사' AS title, '남편보다 제가 7분 일찍 들어와서 카메라 준비할 여유가 있었어요. 남편은 제가 뒤에 있는 줄 알고 계속 뒤만 보더군요.' AS content, 9721 AS delay_minutes, 104 AS views
    UNION ALL SELECT 298 AS race, '오십팔분대' AS nickname, '세 번 만에 드디어' AS title, '앞선 두 번 모두 60분 몇 초였는데 이번 대전에서 58분까지 줄였어요. 기분 좋아서 집까지 걸었습니다.' AS content, 5504 AS delay_minutes, 165 AS views
    UNION ALL SELECT 298 AS race, '양쪽매듭' AS nickname, '양쪽 신발끈 길이가 다르면' AS title, '괜히 신경 쓰이는 사람 저뿐인가요. 출발 직전에 다시 묶는데 옆 사람도 똑같이 하고 있어 웃었습니다.' AS content, 1287 AS delay_minutes, 47 AS views
    UNION ALL SELECT 298 AS race, '미역국한상' AS nickname, '대전 친구 집에서 합숙' AS title, '아침에 미역국 끓여 준 친구 어머니 감사합니다. 덕분에 든든하게 완주하고 왔어요.' AS content, 7695 AS delay_minutes, 108 AS views
    UNION ALL SELECT 298 AS race, '톡방무음' AS nickname, '달리는 동안 폰 알림' AS title, '워치에 단체방 메시지가 계속 떠서 급한 일인가 했더니 다들 어디서 점심 먹을지 정하고 있었네요.' AS content, 3478 AS delay_minutes, 169 AS views
    -- 대회 317 · 후기 2개
    UNION ALL SELECT 317 AS race, '한밭새싹' AS nickname, '걷다가 뛰다가 같이' AS title, '초등학생 조카가 뛰면 뛰고 걸으면 걸었어요. 엑스포 쪽에선 다리 아프다더니 집에 와서 또 축구하러 가네요.' AS content, 8356 AS delay_minutes, 3 AS views
    UNION ALL SELECT 317 AS race, '국수세그릇' AS nickname, '런앤워크 이름대로' AS title, '무리 없이 5km 다녀왔습니다. 같이 걷는 분들이 꽤 있어 혼자 신청했는데도 편했어요.' AS content, 4173 AS delay_minutes, 44 AS views
    -- 대회 272 · 후기 3개
    UNION ALL SELECT 272 AS race, '치킨무추가' AS nickname, '오븐런 옷 고르기 실패' AS title, '대저생태공원에 흰 양말 신고 갔다가 제대로 흙 묻혀 왔습니다. 5키로 뛰는 내내 친구가 치킨 얘기만 했어요.' AS content, 3435 AS delay_minutes, 85 AS views
    UNION ALL SELECT 272 AS race, '낙동강바람' AS nickname, '부산 5K 전력으로' AS title, '짧은 거리라 처음부터 밀었는데 끝에 가니 입에서 단내 나네요. 기다리던 동생이 얼굴 보고 물부터 줬어요.' AS content, 10772 AS delay_minutes, 126 AS views
    UNION ALL SELECT 272 AS race, '균형잡기' AS nickname, '대저에서 닭다리 포즈' AS title, '친구가 오븐런 왔으면 이건 해야 된다고 해서 다 같이 한쪽 다리 들고 찍었습니다. 균형 잡기가 더 어려웠어요.' AS content, 10781 AS delay_minutes, 51 AS views
    -- 대회 276 · 후기 4개
    UNION ALL SELECT 276 AS race, '구포계단' AS nickname, '신라대에서 시작한 24K' AS title, '대학 때 지각할까 봐 뛰던 곳을 돈 내고 다시 뛰다니요. 그때보다 배낭은 가벼운데 다리는 훨씬 무겁습니다.' AS content, 829 AS delay_minutes, 3 AS views
    UNION ALL SELECT 276 AS race, '파란배낭' AS nickname, '부산50K 중 12K 후기' AS title, '긴 거리 나간 팀원들 기다리면서 옷 갈아입고 밥도 먹고 왔습니다. 다음엔 저도 24까지 욕심내 봅니다.' AS content, 8166 AS delay_minutes, 44 AS views
    UNION ALL SELECT 276 AS race, '신라대산책' AS nickname, '부산에서 산을 처음 뛰었어요' AS title, '바다 보러 왔다가 신라대에서 출발하는 12K에 반했습니다. 흙길에서 보폭 맞추는 재미가 있네요.' AS content, 6564 AS delay_minutes, 112 AS views
    UNION ALL SELECT 276 AS race, '계단네칸' AS nickname, '37K 끝에 만난 계단' AS title, '집 올라가는 계단 네 칸이 오늘 제일 높은 산이었습니다. 배낭도 현관에 내려놓고 그대로 누웠어요.' AS content, 2347 AS delay_minutes, 173 AS views
    -- 대회 311 · 후기 6개
    UNION ALL SELECT 311 AS race, '북항산책' AS nickname, '야반도주라는 말이 딱' AS title, '퇴근하고 옷만 갈아입고 북항으로 튀었습니다. 불 켜진 건물들이 물에 비치는데 이 맛에 밤에 뛰나 봐요.' AS content, 8303 AS delay_minutes, 85 AS views
    UNION ALL SELECT 311 AS race, '필름한장' AS nickname, '야경은 눈으로만' AS title, '야간 10km 사진 욕심에 폰 들고 뛰었는데 다 흔들림. 그나마 친구가 출발 전에 찍어 준 한 장 건졌어요.' AS content, 4120 AS delay_minutes, 126 AS views
    UNION ALL SELECT 311 AS race, '야근은내일' AS nickname, '북항 조명에 반한 밤' AS title, '낮에 일하던 사무실 불빛이 저 멀리 보이더군요. 오늘만큼은 야근하는 동료들한테 조금 미안했습니다.' AS content, 9650 AS delay_minutes, 55 AS views
    UNION ALL SELECT 311 AS race, '검은콩넷' AS nickname, '야반도주 드레스코드' AS title, '넷이 검정으로 맞췄는데 사진에 사람이 잘 안 보여요. 다음 야간런은 무조건 밝은색!' AS content, 5433 AS delay_minutes, 116 AS views
    UNION ALL SELECT 311 AS race, '칼퇴성공' AS nickname, '퇴근 가방 들고 북항으로' AS title, '노트북은 회사에 두고 오길 잘했어요. 젖은 옷을 담을 봉지를 안 가져온 게 유일한 실수.' AS content, 1216 AS delay_minutes, 177 AS views
    UNION ALL SELECT 311 AS race, '저녁열시' AS nickname, '열 시만 되면 졸린 사람' AS title, '친수공원 바람 맞으며 10km 뛰고 나니 집에 와서 새벽까지 또렷했습니다. 다음 날 일정은 비워 두는 게 좋겠네요.' AS content, 8519 AS delay_minutes, 59 AS views
    -- 대회 380 · 후기 6개
    UNION ALL SELECT 380 AS race, '수영구토박이' AS nickname, '광안리 밤을 다 같이' AS title, '늘 보던 바다인데 주위에서 한꺼번에 환호하니 소름이 돋았습니다. 집에 가서도 한참 잠이 안 오더군요.' AS content, 6262 AS delay_minutes, 3 AS views
    UNION ALL SELECT 380 AS race, '소리없는발' AS nickname, '일반 그룹에서 뛰었어요' AS title, '친구랑 그룹이 갈려서 따로 뛰었습니다. 끝나고 광안리에서 만나자고만 했더니 찾는 데 이십 분 걸렸어요.' AS content, 2079 AS delay_minutes, 44 AS views
    UNION ALL SELECT 380 AS race, '광안대교너머' AS nickname, '부산 야간런은 처음' AS title, '출발 기다리다 보니 은근 오래 서 있더라고요. 일찍 와서 모래밭에서 한참 논 게 뒤늦게 다리에 왔습니다.' AS content, 9416 AS delay_minutes, 85 AS views
    UNION ALL SELECT 380 AS race, '퇴근후바다' AS nickname, '사진 한 장 부탁드렸는데' AS title, '뒤에 계신 분이 연사로 스무 장쯤 찍어 주셨어요. 광안리 야경 배경으로 드디어 마음에 드는 사진 생겼습니다.' AS content, 5233 AS delay_minutes, 126 AS views
    UNION ALL SELECT 380 AS race, '남천동식빵' AS nickname, '집 갈 때까지가 레이스' AS title, '다들 끝나는 시간이 비슷해서 택시가 잘 안 잡혔어요. 친구랑 수다 떨면서 조금 걸어 나갔습니다.' AS content, 1050 AS delay_minutes, 3 AS views
    UNION ALL SELECT 380 AS race, '토요일의파랑' AS nickname, '플러스 그룹 혼자 다녀옴' AS title, '혼자 가면 심심할까 봐 걱정했는데 바다 보고 음악 듣다 보니 어느새 출발이었어요. 다음에도 혼자 갈 만합니다.' AS content, 8387 AS delay_minutes, 44 AS views
    -- 대회 431 · 후기 2개
    UNION ALL SELECT 431 AS race, '다리일곱' AS nickname, '77이라는 숫자' AS title, '세븐 브릿지 신청할 때는 숫자가 재밌었는데 40 넘어가니까 하나도 안 웃깁니다. 마지막엔 1km씩만 세면서 갔어요.' AS content, 8524 AS delay_minutes, 85 AS views
    UNION ALL SELECT 431 AS race, '부산원정대' AS nickname, '긴 하루를 마치고' AS title, '다리 위에서 본 부산 풍경이 아직도 선해요. 장거리라 먹는 걸 조금씩 나눴는데 후반엔 단맛이 지겨워졌습니다.' AS content, 3466 AS delay_minutes, 126 AS views
    -- 대회 249 · 후기 9개
    UNION ALL SELECT 249 AS race, '마포감자' AS nickname, '평화광장 4km 걷기' AS title, '아빠가 무릎 때문에 걷기로 신청하셨는데 제가 못 따라갈 정도로 빠르시네요. 다음엔 저도 팔 좀 흔들면서 걸어야겠어요.' AS content, 2163 AS delay_minutes, 3 AS views
    UNION ALL SELECT 249 AS race, '성산동주민' AS nickname, '대한경제 10km 혼자 참가' AS title, '평화의공원은 워낙 넓어서 가방 맡기고 친구 만나기가 쉽지 않았어요. 결국 따로 뛰고 점심에 합류했습니다.' AS content, 9500 AS delay_minutes, 44 AS views
    UNION ALL SELECT 249 AS race, '초록신호' AS nickname, '공원 입구에서 길을 물었더니' AS title, '같은 대회 나오신 분이 평화광장까지 같이 가 주셨어요. 덕분에 늦지 않게 짐도 맡겼습니다.' AS content, 5317 AS delay_minutes, 85 AS views
    UNION ALL SELECT 249 AS race, '여섯시기상' AS nickname, '하프 목표는 두 시간 십 분' AS title, '첫 10을 너무 잘 뛰어서 은근 두 시간 기대했는데 역시 욕심이었네요. 2시간 8분으로 목표는 달성!' AS content, 1134 AS delay_minutes, 126 AS views
    UNION ALL SELECT 249 AS race, '고무줄페이스' AS nickname, '10K 구간 기록이 널뛰네요' AS title, '사람 몰릴 때마다 서두른 게 오히려 손해였어요. 다음엔 추월할 생각 말고 빈자리 생길 때까지 기다려 보려고요.' AS content, 8471 AS delay_minutes, 3 AS views
    UNION ALL SELECT 249 AS race, '상암동꽃집' AS nickname, '아침 장사 쉬고 다녀왔어요' AS title, '일요일에 가게 비우는 게 쉽진 않았지만 같이 일하는 동생이랑 걷기 코스로 좋은 추억 만들었습니다.' AS content, 3413 AS delay_minutes, 44 AS views
    UNION ALL SELECT 249 AS race, '걷기왕김씨' AS nickname, '4km도 기록 남겨 봤어요' AS title, '아내랑 매일 동네 돌던 게 전부였는데 배번호 달고 걸으니 자꾸 시계 보게 되네요. 집에 와서 둘이 기록 비교했습니다.' AS content, 10750 AS delay_minutes, 85 AS views
    UNION ALL SELECT 249 AS race, '왼발먼저' AS nickname, '평화의공원 벤치에서' AS title, '일행 올 때까지 잠깐 앉아 있다가 옆자리 분이랑 다음 대회 정보 교환했어요. 좋은 코스 하나 알아 갑니다.' AS content, 6567 AS delay_minutes, 126 AS views
    UNION ALL SELECT 249 AS race, '고라니출몰' AS nickname, '주말 아침에 이런 활기가' AS title, '하프 응원하러 온 강아지가 지나가는 사람마다 꼬리를 흔들어 줘서 힘 빠질 때 한 번 웃었습니다.' AS content, 2384 AS delay_minutes, 3 AS views
    -- 대회 253 · 후기 9개
    UNION ALL SELECT 253 AS race, '광화문출근러' AS nickname, '출근길을 운동화로' AS title, '늘 버스 창문으로 보던 광화문을 도로 한가운데서 보니 기분이 묘했습니다. 첫 하프라 긴장했는데 그 순간 싹 풀렸어요.' AS content, 3961 AS delay_minutes, 44 AS views
    UNION ALL SELECT 253 AS race, '매일한강' AS nickname, '서하마 10K 짧은 후기' AS title, '시계 켜는 걸 잊고 뛰다 1키로쯤 뒤늦게 시작했습니다. 기록 앱엔 9키로밖에 없지만 제 마음속엔 완주입니다.' AS content, 11298 AS delay_minutes, 85 AS views
    UNION ALL SELECT 253 AS race, '회사앞횡단보도' AS nickname, '광화문역부터 긴장' AS title, '개찰구 나가자마자 러닝복 천지라 그때부터 실감 났어요. 긴장하면 배 아픈 편이라 일찍 오길 잘했습니다.' AS content, 6240 AS delay_minutes, 126 AS views
    UNION ALL SELECT 253 AS race, '서촌막내' AS nickname, '출발 전 화장실 시간' AS title, '친구 기다리다 같이 줄 섰더니 준비운동할 시간이 부족했어요. 먼저 볼일 보고 만나는 걸 추천합니다.' AS content, 2057 AS delay_minutes, 3 AS views
    UNION ALL SELECT 253 AS race, '하프너머' AS nickname, '두 번째 서하마' AS title, '작년에는 앞만 보고 달렸는데 이번엔 고개 들고 서울 구경도 꽤 했습니다. 기록은 오히려 2분 단축됐어요.' AS content, 9394 AS delay_minutes, 44 AS views
    UNION ALL SELECT 253 AS race, '종이컵한모금' AS nickname, '급수 받을 때' AS title, '첫 테이블에 사람이 몰려서 살짝 지나쳐 받았습니다. 선 채로 한 모금 마시고 가니 옷 안 젖고 좋네요.' AS content, 5211 AS delay_minutes, 85 AS views
    UNION ALL SELECT 253 AS race, '안국역세권' AS nickname, '우리 동네가 출발지' AS title, '집에서 걸어나가서 출발하는 기분 최고. 문제는 끝나고 집에 오는 게 생각보다 멀었다는 점입니다.' AS content, 1028 AS delay_minutes, 126 AS views
    UNION ALL SELECT 253 AS race, '덕수궁돌담' AS nickname, '시계랑 건물 사이' AS title, '도심만 들어가면 순간 페이스가 자꾸 튀어서 그냥 1km마다 시간만 봤어요. 덕분에 덜 조급해졌습니다.' AS content, 8365 AS delay_minutes, 3 AS views
    UNION ALL SELECT 253 AS race, '손가락사진' AS nickname, '광화문 한가운데에서' AS title, '사진 찍겠다고 팔을 들었는데 화면에 제 손가락만 크게 나왔습니다. 다시 보러 내년에도 신청해야겠어요.' AS content, 3407 AS delay_minutes, 120 AS views
    -- 대회 260 · 후기 10개
    UNION ALL SELECT 260 AS race, '언니따라' AS nickname, '여성마라톤 세 자매 출동' AS title, '막내는 3, 둘째는 5, 저는 10 뛰었습니다. 평화광장에 도착했더니 둘이 벌써 간식 다 먹고 있더군요.' AS content, 2742 AS delay_minutes, 44 AS views
    UNION ALL SELECT 260 AS race, '망원빵순이' AS nickname, '엄마가 먼저 신청한 5km' AS title, '딸이랑 같이 뛰는 게 소원이라고 하셔서 갔는데 제가 더 신났어요. 내년에도 같은 티 입고 사진 남기기로 했습니다.' AS content, 9204 AS delay_minutes, 85 AS views
    UNION ALL SELECT 260 AS race, '견주아님' AS nickname, '딸이랑 3km가 이렇게 길다니' AS title, '평화광장에서 만나는 강아지마다 인사하느라 한참 걸렸어요. 딸은 오늘이 세상에서 제일 좋았대요.' AS content, 10710 AS delay_minutes, 181 AS views
    UNION ALL SELECT 260 AS race, '여유한스푼' AS nickname, '10km 신청한 나 칭찬해' AS title, '처음엔 5로 바꾸고 싶었는데 끝나고 보니 조금 더 뛰어도 되겠더라고요. 하프 생각이 솔솔 납니다.' AS content, 6493 AS delay_minutes, 63 AS views
    UNION ALL SELECT 260 AS race, '대화의발견' AS nickname, '엄마 모임 첫 외출' AS title, '아이들 없이 넷이 모인 게 처음이에요. 여성마라톤 끝나고 점심 먹으면서 다음 달 일정까지 잡았습니다.' AS content, 2276 AS delay_minutes, 124 AS views
    UNION ALL SELECT 260 AS race, '첫발디딤' AS nickname, '3km에서 시작한 운동' AS title, '작년엔 친구 응원만 했어요. 올해는 제 이름으로 신청해서 출발선에 섰다는 것만으로도 기분이 묘했습니다.' AS content, 9579 AS delay_minutes, 6 AS views
    UNION ALL SELECT 260 AS race, '셀카삼각대' AS nickname, '평화광장에서 셀프 타이머' AS title, '휴대폰 세워 놓고 열 번은 왔다 갔다 했습니다. 달리기보다 사진에 진심인 우리 반 친구들.' AS content, 5362 AS delay_minutes, 67 AS views
    UNION ALL SELECT 260 AS race, '왕리본' AS nickname, '분홍 리본 덕분에' AS title, '엄마가 가방에 리본을 크게 달아 주셨는데 짐 찾을 때 한눈에 보였어요. 왜 그리 큰 걸 달았나 했더니.' AS content, 1145 AS delay_minutes, 128 AS views
    UNION ALL SELECT 260 AS race, '페이스친구' AS nickname, '여성마라톤 5km 친구 페이서' AS title, '늘 저 혼자 기록 욕심냈는데 오늘은 옆에서 시간만 불러 줬어요. 친구가 해냈다고 웃는 게 더 좋았습니다.' AS content, 8448 AS delay_minutes, 10 AS views
    UNION ALL SELECT 260 AS race, '산책앱' AS nickname, '친정엄마의 첫 운동 앱' AS title, '기록 저장하는 법 알려 드렸더니 집에 오자마자 동네 한 바퀴 또 돌고 인증 보내셨어요. 체력은 저보다 좋으시네요.' AS content, 4231 AS delay_minutes, 71 AS views
    -- 대회 268 · 후기 5개
    UNION ALL SELECT 268 AS race, '연두색끈' AS nickname, '문화비축기지에서 두근두근' AS title, '하트시그널이라고 친구가 소개팅 하냐고 놀렸는데 심장이 제일 빨리 뛴 건 마지막 500m였습니다.' AS content, 5021 AS delay_minutes, 126 AS views
    UNION ALL SELECT 268 AS race, '혼자서도잘해' AS nickname, '10km 끝나고 한 바퀴 더' AS title, '뛰면서는 주변을 못 봐서 끝나고 문화비축기지를 천천히 걸었어요. 사진 좋아하시는 분들은 시간 좀 남겨 가세요.' AS content, 838 AS delay_minutes, 3 AS views
    UNION ALL SELECT 268 AS race, '기지탐험' AS nickname, '탱크 앞에서 길 찾기' AS title, '문화비축기지에서 탱크 앞이라고만 하면 안 됩니다. 각자 다른 데 서 있다 통화하고 알았어요.' AS content, 10639 AS delay_minutes, 132 AS views
    UNION ALL SELECT 268 AS race, '반쪽하트' AS nickname, '하트시그널 손하트 실패' AS title, '친구랑 골인할 때 큰 하트 만들기로 했는데 저는 오른쪽 친구도 오른쪽. 사진에 반쪽 하트 두 개 남았어요.' AS content, 6422 AS delay_minutes, 14 AS views
    UNION ALL SELECT 268 AS race, '세번째데이트' AS nickname, '10K도 데이트가 되네요' AS title, '소개받은 분이랑 세 번째 만남이 대회였습니다. 대화는 거의 못 했지만 다음에 같이 뛸 약속은 잡았어요.' AS content, 2205 AS delay_minutes, 75 AS views
    -- 대회 275 · 후기 5개
    UNION ALL SELECT 275 AS race, '영수는아님' AS nickname, '여의도에서 진짜 혼자 뜀' AS title, '같이 신청한 형이 늦잠 자서 대회 이름대로 나 홀로 10km. 점심은 형한테 얻어먹었습니다.' AS content, 6735 AS delay_minutes, 44 AS views
    UNION ALL SELECT 275 AS race, '러닝은직진' AS nickname, '여의도공원에서 별명으로' AS title, '러닝 모임 사람들 닉네임만 알아서 문화의마당에서 큰 소리로 부르는데 좀 민망했어요. 그래도 한 번에 찾음.' AS content, 2552 AS delay_minutes, 85 AS views
    UNION ALL SELECT 275 AS race, '같은신발' AS nickname, '솔로런에 커플 운동화' AS title, '여의도에서 처음 만난 분이랑 신발이 색까지 같았습니다. 사이즈도 비슷해서 서로 신발 얘기만 한참 했네요.' AS content, 9508 AS delay_minutes, 136 AS views
    UNION ALL SELECT 275 AS race, '여의도솔로' AS nickname, '문화의마당 뒷줄에서' AS title, '혼자 온 사람이 저밖에 없을 줄 알았는데 같이 사진 찍어 주다 금방 친해졌어요. 여의도에 달리기 친구 생겼습니다.' AS content, 5291 AS delay_minutes, 18 AS views
    UNION ALL SELECT 275 AS race, '직진만세' AS nickname, '나는 솔로 기록도 솔로' AS title, '10km 내내 아는 얼굴이 안 보여서 온전히 혼자 뛰었어요. 끝나고 보니 일행이 저보다 한참 뒤에 있었음.' AS content, 1074 AS delay_minutes, 79 AS views
    -- 대회 396 · 후기 6개
    UNION ALL SELECT 396 AS race, '금강수달' AS nickname, '마루공원 아래서 10K' AS title, '금강변 자전거로 지나다닐 때는 짧아 보였는데 뛰어 보니 한참이네요. 돌아올 때 바람이 얼굴로 와서 꽤 힘들었어요.' AS content, 11329 AS delay_minutes, 126 AS views
    UNION ALL SELECT 396 AS race, '조치원복숭아' AS nickname, '첫 5km에 엄마 초대' AS title, '어디 서 계실지 몰라서 지나가는 분들 얼굴만 보고 뛰었어요. 엄마는 제가 못 보고 간 줄 알고 계속 손 흔드셨대요.' AS content, 6271 AS delay_minutes, 3 AS views
    UNION ALL SELECT 396 AS race, '입다물자' AS nickname, '물가에선 벌레 조심' AS title, '금강변에서 입 벌리고 뛰다 작은 날벌레랑 정면충돌했습니다. 뒤에 친구가 웃다가 똑같이 당함.' AS content, 8377 AS delay_minutes, 140 AS views
    UNION ALL SELECT 396 AS race, '강물사진' AS nickname, '세종 출근 전 연습하던 곳' AS title, '늘 혼자 찍던 금강 사진에 오늘은 사람들이 빼곡하네요. 자주 뛰던 길이라 덜 긴장했습니다.' AS content, 4160 AS delay_minutes, 22 AS views
    UNION ALL SELECT 396 AS race, '꼬마운동화' AS nickname, '마루공원까지 걸어 내려가며' AS title, '아이가 제 운동화랑 똑같은 걸 신었다며 발만 모아 사진 찍자더군요. 그 사진이 오늘 제일 마음에 들어요.' AS content, 10568 AS delay_minutes, 83 AS views
    UNION ALL SELECT 396 AS race, '앞사람따라' AS nickname, '저스트런 5키로 끝' AS title, '앞에 세 분이 일정하게 가셔서 졸졸 따라갔어요. 덕분에 처음부터 끝까지 한 번도 안 쉬었습니다.' AS content, 6351 AS delay_minutes, 144 AS views
    -- 대회 452 · 후기 8개
    UNION ALL SELECT 452 AS race, '한글사랑' AS nickname, '10.9라는 거리' AS title, '10에서 버릇처럼 시계 끌 뻔했습니다. 한글날 생각하면서 남은 900미터 더 뛰었어요. 거리 정한 분 센스 좋네요.' AS content, 2088 AS delay_minutes, 44 AS views
    UNION ALL SELECT 452 AS race, '가온누리' AS nickname, '5.15 완주했습니다' AS title, '세종중앙공원에서 아이가 왜 5.15냐고 묻길래 같이 찾아봤습니다. 집에 와서 배번호 뒤에 자기 이름도 한글로 크게 적어 놨네요.' AS content, 9425 AS delay_minutes, 85 AS views
    UNION ALL SELECT 452 AS race, '한글날생일' AS nickname, '생일 기념 한글런' AS title, '생일이 거리랑 같아서 꼭 뛰어 보고 싶었어요. 오늘 운동 기록은 별표 찍어서 저장했습니다.' AS content, 5242 AS delay_minutes, 126 AS views
    UNION ALL SELECT 452 AS race, '나랏말싸미' AS nickname, '남은 150m의 힘' AS title, '5km 개인 기록 깨고 좋아하다가 아직 안 끝난 걸 깨달았어요. 마지막에 표정 관리가 안 됐네요.' AS content, 1059 AS delay_minutes, 3 AS views
    UNION ALL SELECT 452 AS race, '세종책벌레' AS nickname, '가족끼리 한글 이름으로' AS title, '순우리말 이름 가진 조카랑 같이 걸었습니다. 다른 분들 등에 적힌 글자 읽어 가며 심심할 틈이 없었어요.' AS content, 8396 AS delay_minutes, 44 AS views
    UNION ALL SELECT 452 AS race, '먹물한방울' AS nickname, '이름 석 자를 크게' AS title, '한글런이라 배번호 옆에 제 이름을 붓펜으로 써 붙였습니다. 지나가다 이름 불러 주신 분들 덕에 힘 났어요.' AS content, 2134 AS delay_minutes, 26 AS views
    UNION ALL SELECT 452 AS race, '시월아홉' AS nickname, '10월 9일에 10.9' AS title, '운동 기록을 10.90에 딱 맞추고 싶었는데 정작 시계 멈추는 걸 깜빡했네요. 집 가는 길까지 저장됐어요.' AS content, 9437 AS delay_minutes, 87 AS views
    UNION ALL SELECT 452 AS race, '활자중독' AS nickname, '책 모임에서 달리기 모임으로' AS title, '한글 관련 책 한 권 읽고 다 같이 참가했어요. 5.15코스 걷는 동안 독서 토론도 마쳤습니다.' AS content, 5220 AS delay_minutes, 148 AS views
    -- 대회 466 · 후기 8개
    UNION ALL SELECT 466 AS race, '불꽃양말' AS nickname, '11.9km의 의미' AS title, '평소 10에서 멈추던 저한테 남은 1.9km가 길게 느껴졌어요. 메모리얼런 취지를 떠올리며 걸음을 이어 갔습니다.' AS content, 1333 AS delay_minutes, 85 AS views
    UNION ALL SELECT 466 AS race, '나성동하루' AS nickname, '동료들과 5km' AS title, '교대 때문에 같이 운동할 일이 드문데 이번엔 넷이 시간을 맞췄습니다. 중앙공원에서 찍은 단체사진 바로 인화했어요.' AS content, 7795 AS delay_minutes, 126 AS views
    UNION ALL SELECT 466 AS race, '주황편지' AS nickname, '소방관 형 생각하며' AS title, '교대라 못 온 형 대신 사진 많이 남겨 왔어요. 완주하자마자 영상 통화해서 세종중앙공원 분위기 보여 줬습니다.' AS content, 1003 AS delay_minutes, 30 AS views
    UNION ALL SELECT 466 AS race, '천천한걸음' AS nickname, '기억에 남을 119' AS title, '옷에 작은 주황 리본을 달고 친구 셋이 같은 속도로 갔습니다. 기록 안 보고 달린 건 정말 오랜만이네요.' AS content, 8306 AS delay_minutes, 91 AS views
    UNION ALL SELECT 466 AS race, '열두번째키로' AS nickname, '11.9 끝에 100m 더' AS title, '운동 앱에 12를 채우고 싶어서 한쪽으로 나와 조금 더 천천히 뛰었습니다. 동료들이 참 유난이라고 웃네요.' AS content, 4089 AS delay_minutes, 152 AS views
    UNION ALL SELECT 466 AS race, '가만한빛' AS nickname, '중앙공원에 혼자 서서' AS title, '메모리얼런이라는 이름을 다시 한번 생각하게 됐습니다. 다음번에는 저희 팀원들과 같이 오려고요.' AS content, 11392 AS delay_minutes, 34 AS views
    UNION ALL SELECT 466 AS race, '물음표네' AS nickname, '어른 둘 초등 둘' AS title, '5km를 아이들과 걸으며 소방서에서 어떤 일을 하는지 얘기했어요. 집에 가서도 물음표가 끊이질 않네요.' AS content, 6280 AS delay_minutes, 95 AS views
    UNION ALL SELECT 466 AS race, '라디오꺼짐' AS nickname, '올해 제일 조용한 출발 준비' AS title, '평소엔 음악부터 트는데 오늘은 일행이랑 말없이 신발끈만 묶었습니다. 오래 기억하고 싶은 아침입니다.' AS content, 2063 AS delay_minutes, 156 AS views
    -- 대회 471 · 후기 7개
    UNION ALL SELECT 471 AS race, '회의는짧게' AS nickname, '런26 동료들과 참가' AS title, '회의실에서만 보던 분들을 반바지 차림으로 중앙공원에서 만나니 어색하더라고요. 5키로 지나니 존댓말 할 숨도 없었음.' AS content, 10812 AS delay_minutes, 3 AS views
    UNION ALL SELECT 471 AS race, '대평동라라' AS nickname, '세종 5km 조용히 완주' AS title, '사람 많은 거 부담돼서 한참 뒤에서 갔습니다. 공원 산책할 때랑 비슷한 느낌이라 다음에는 10도 괜찮겠다 싶어요.' AS content, 6629 AS delay_minutes, 44 AS views
    UNION ALL SELECT 471 AS race, '칼퇴주무관' AS nickname, '부서 막내의 야심' AS title, '공무원 10km 신청하고 과장님은 이겨 보겠다고 큰소리쳤는데 오늘부터 존경하기로 했습니다.' AS content, 9366 AS delay_minutes, 38 AS views
    UNION ALL SELECT 471 AS race, '프로필김씨' AS nickname, '런26에서 실물 영접' AS title, '평소 메신저 프로필로만 보던 다른 지사 분들을 중앙공원에서 만났어요. 얼굴보다 목소리가 더 익숙했습니다.' AS content, 5149 AS delay_minutes, 99 AS views
    UNION ALL SELECT 471 AS race, '일하는세친구' AS nickname, '세종 5km 워킹맘 셋' AS title, '하루 전까지 누가 아이 맡길 수 있나 톡이 바빴는데 결국 전원 참석했습니다. 그게 오늘의 최고 성과예요.' AS content, 932 AS delay_minutes, 160 AS views
    UNION ALL SELECT 471 AS race, '사번대신' AS nickname, '명찰 대신 배번호' AS title, '같이 일할 땐 몰랐던 동료의 승부욕을 봤어요. 마지막 직선에서 자세부터 달라지던데요.' AS content, 8235 AS delay_minutes, 42 AS views
    UNION ALL SELECT 471 AS race, '공원투표' AS nickname, '달린 뒤 돗자리 회의' AS title, '다음에는 어느 대회 나갈지 중앙공원 잔디 옆에서 투표했습니다. 회사 회의도 이렇게 빨리 끝났으면.' AS content, 4018 AS delay_minutes, 103 AS views
    -- 대회 501 · 후기 2개
    UNION ALL SELECT 501 AS race, '조치원역' AS nickname, '시민운동장 트랙이 반가웠어요' AS title, '전국대회라는 말에 살짝 겁먹었는데 저처럼 천천히 가는 분들도 많더군요. 10km 내내 덜 외로웠습니다.' AS content, 11086 AS delay_minutes, 85 AS views
    UNION ALL SELECT 501 AS race, '달려라민재' AS nickname, '학생부 5K 엄마 후기' AS title, '아들이 운동장 들어오기 전에 영상 찍을 준비 다 해놨는데 카메라가 제 얼굴 쪽이었어요. 아들한테 한 달 놀림감 생겼네요.' AS content, 6903 AS delay_minutes, 126 AS views
    -- 대회 323 · 후기 10개
    UNION ALL SELECT 323 AS race, '태화강왜가리' AS nickname, '고래 마라톤 첫 하프' AS title, '태화강 둔치에서 연습한 보람이 있네요. 익숙한 길 보일 때마다 마음이 편해져서 마지막까지 크게 안 처졌어요.' AS content, 11360 AS delay_minutes, 3 AS views
    UNION ALL SELECT 323 AS race, '울산큰애기' AS nickname, '10km 뛰고 국밥' AS title, '멀리서 온 동생 데리고 고래 마라톤 다녀왔습니다. 뛰는 내내 조용하더니 국밥집에서 갑자기 말이 많아지네요.' AS content, 6302 AS delay_minutes, 44 AS views
    UNION ALL SELECT 323 AS race, '삼산동감자' AS nickname, '둔치에 돗자리 깔고' AS title, '5키로 마치고 하프 나간 형 기다리며 태화강 구경했어요. 혼자 앉아 있기 뭐해서 들어오는 분들 박수 쳐 드렸습니다.' AS content, 2119 AS delay_minutes, 85 AS views
    UNION ALL SELECT 323 AS race, '고래열마리' AS nickname, '고래 그림 그린 모자' AS title, '아이한테 흰 모자 꾸며 달랬더니 고래를 열 마리는 그려 놨습니다. 태화강에서 제일 잘 보였대요.' AS content, 11321 AS delay_minutes, 164 AS views
    UNION ALL SELECT 323 AS race, '하나둘열' AS nickname, '강변 따라 열 걸음씩' AS title, '지칠 때마다 열 걸음만 더 뛰자 했더니 어느새 10키로 끝. 숫자 세는 데 은근 재능 있네요.' AS content, 7104 AS delay_minutes, 46 AS views
    UNION ALL SELECT 323 AS race, '반가운이름' AS nickname, '둔치에서 다시 만난 친구' AS title, '예전 회사 달리기 모임 멤버랑 우연히 만났어요. 둘 다 사는 곳은 바뀌었는데 뛰는 건 여전하네요.' AS content, 1992 AS delay_minutes, 107 AS views
    UNION ALL SELECT 323 AS race, '주말장거리' AS nickname, '울산에서 두 번째 하프' AS title, '첫 대회 때는 중간에 멈춰 종아리만 주물렀는데 이번엔 무사통과. 주말 긴 거리 연습이 드디어 빛을 봅니다.' AS content, 9295 AS delay_minutes, 168 AS views
    UNION ALL SELECT 323 AS race, '물고기박사' AS nickname, '고래 찾는 꼬마들' AS title, '이름 듣고 진짜 고래 보러 가는 줄 알았던 조카 둘 설득하느라 애먹었습니다. 태화강 물고기로 겨우 합의.' AS content, 5078 AS delay_minutes, 50 AS views
    UNION ALL SELECT 323 AS race, '재생목록' AS nickname, '딱 한 곡 차이' AS title, '5km 재생목록 마지막 곡 시작할 때 들어오려고 했는데 한 곡을 더 들었어요. 다음엔 노래를 긴 걸로 바꿔야지.' AS content, 861 AS delay_minutes, 111 AS views
    UNION ALL SELECT 323 AS race, '한바퀴추가' AS nickname, '하프 마치고 둔치 한 바퀴' AS title, '바로 차 타면 다리 뻣뻣해질까 봐 조금 걸었어요. 그제야 강 건너 풍경이 눈에 들어오네요.' AS content, 8164 AS delay_minutes, 172 AS views
    -- 대회 385 · 후기 7개
    UNION ALL SELECT 385 AS race, '산길만보면' AS nickname, '청운산장 앞에서 긴장 백배' AS title, '43K 신청하고 로드 풀보다 조금 더 가면 되겠지 했던 저를 말리고 싶습니다. 오르막에서 시계가 멈춘 줄 알았어요.' AS content, 6576 AS delay_minutes, 126 AS views
    UNION ALL SELECT 385 AS race, '능선위의점' AS nickname, '85K 도중에 접었습니다' AS title, '발바닥이 계속 쓸려서 더 가기 어렵겠더군요. 영남알프스 경치가 좋아 더 아쉬웠지만 집에 무사히 온 걸로 됐습니다.' AS content, 2393 AS delay_minutes, 3 AS views
    UNION ALL SELECT 385 AS race, '스틱한쌍' AS nickname, '청운산장 가기 전 긴장' AS title, '짐을 세 번이나 다시 쌌어요. 그래도 출발하고 나니 스틱 고무마개를 집에 두고 온 게 떠오르더라고요.' AS content, 3947 AS delay_minutes, 54 AS views
    UNION ALL SELECT 385 AS race, '팔백미터' AS nickname, '영알 43K의 시간 감각' AS title, '열심히 올라서 시계 봤는데 800미터. 내려와서 시계 봐도 800미터. 산에서는 거리가 다르게 흐르네요.' AS content, 11250 AS delay_minutes, 115 AS views
    UNION ALL SELECT 385 AS race, '쉬어가는산' AS nickname, '바위 앞에선 잠시 대기' AS title, '앞사람 지나갈 때 숨도 돌리고 경치도 봤습니다. 평지에서는 그렇게 조급하던 제가 여기선 느긋해졌어요.' AS content, 7033 AS delay_minutes, 176 AS views
    UNION ALL SELECT 385 AS race, '오르막언니' AS nickname, '등산 친구가 달리기를 시작한 날' AS title, '평소 같이 걷던 언니랑 43 다녀왔어요. 올라갈 땐 언니가 내려올 땐 제가 앞장섰습니다.' AS content, 1921 AS delay_minutes, 58 AS views
    UNION ALL SELECT 385 AS race, '검은사진' AS nickname, '85 사진 정리하다가' AS title, '처음 스무 장은 풍경이고 나머지는 배낭 안에서 눌린 새까만 사진이네요. 고생한 만큼 더 남겨 둘걸.' AS content, 9224 AS delay_minutes, 119 AS views
    -- 대회 483 · 후기 8개
    UNION ALL SELECT 483 AS race, '간월재바람' AS nickname, '2피크도 충분하네요' AS title, '웰컴센터에서 출발할 땐 가벼웠는데 두 번째 오를 때는 말이 안 나오더라고요. 내년 목표도 일단 2피크입니다.' AS content, 1090 AS delay_minutes, 44 AS views
    UNION ALL SELECT 483 AS race, '등고선덕후' AS nickname, '울주 5피크 가방 정리 팁' AS title, '자주 먹는 걸 뒤에 넣어 놔서 매번 가방을 내렸어요. 앞주머니 잘 쓰는 분들 보면서 하나 배웠습니다.' AS content, 8427 AS delay_minutes, 85 AS views
    UNION ALL SELECT 483 AS race, '일곱고개' AS nickname, '나인피크 7피크 후기' AS title, '한 봉우리 넘을 때마다 머릿속으로 체크했습니다. 마지막엔 이름보다 숫자로 기억하고 있더라고요.' AS content, 5007 AS delay_minutes, 180 AS views
    UNION ALL SELECT 483 AS race, '영남산길' AS nickname, '울주에서 첫 2피크' AS title, '복합웰컴센터에 도착하자마자 화려한 장비 보고 기가 죽었는데 막상 산에 오르니 익숙한 산 냄새에 안심됐어요.' AS content, 790 AS delay_minutes, 62 AS views
    UNION ALL SELECT 483 AS race, '바람한겹' AS nickname, '바람막이 한 장의 무게' AS title, '오를 때는 왜 넣었나 싶다가 능선에서 꺼내 입자마자 챙긴 저를 칭찬했습니다.' AS content, 8093 AS delay_minutes, 123 AS views
    UNION ALL SELECT 483 AS race, '메아리만' AS nickname, '5피크 혼자 가도 되네요' AS title, '갈림길마다 멀리서 달려오는 발소리가 들려서 생각만큼 적적하지 않았어요. 혼잣말은 좀 늘었습니다.' AS content, 3876 AS delay_minutes, 5 AS views
    UNION ALL SELECT 483 AS race, '표정수련중' AS nickname, '울주 사진엔 전부 입이 열려요' AS title, '숨차서 그런가 찍힌 사진마다 표정이 한결같습니다. 다음엔 카메라 보이면 입부터 다물기로.' AS content, 11179 AS delay_minutes, 66 AS views
    UNION ALL SELECT 483 AS race, '쪽지한장' AS nickname, '9피크 배낭 속 편지' AS title, '딸이 몰래 넣어 둔 쪽지를 간식 꺼내다 발견했어요. 힘들면 그냥 내려오라는 말이 그렇게 고마웠습니다.' AS content, 6962 AS delay_minutes, 127 AS views
    -- 대회 526 · 후기 2개
    UNION ALL SELECT 526 AS race, '문수동보리' AS nickname, '양궁장에서 달리기라니' AS title, '문수 양궁장은 이름만 듣다가 유런 덕에 처음 가 봤어요. 애들이랑 다음에는 활 보러 오자고 약속했습니다.' AS content, 7689 AS delay_minutes, 126 AS views
    UNION ALL SELECT 526 AS race, '십일월끝' AS nickname, '울산에서 올해 하프 마무리' AS title, '후반에 속도가 떨어지긴 했어도 작년보다 4분 줄였네요. 작년 기록 캡처해 둔 거랑 나란히 놓고 혼자 흐뭇해하는 중.' AS content, 3506 AS delay_minutes, 3 AS views
    -- 대회 288 · 후기 8개
    UNION ALL SELECT 288 AS race, '영종살이' AS nickname, '씨사이드파크 바람 제대로' AS title, '5km 끝나고 머리가 한쪽으로 완전히 넘어갔어요. 바다 보면서 천천히 뛰려던 계획은 절반쯤 성공입니다.' AS content, 2203 AS delay_minutes, 44 AS views
    UNION ALL SELECT 288 AS race, '바다건너출근' AS nickname, '섬까지 와서 하프' AS title, '영종까지 오는 시간이 아까워 긴 걸로 넣었는데 이게 웬걸. 후반에 바람 맞으니까 10으로 할걸 싶었네요.' AS content, 9540 AS delay_minutes, 85 AS views
    UNION ALL SELECT 288 AS race, '인천공항옆집' AS nickname, '바다 쪽 햇빛 조심' AS title, '옆얼굴만 빨갛게 익었네요. 모자 썼다고 안심하고 귀 쪽을 빼먹었습니다. 10km 내내 바다 보느라 몰랐어요.' AS content, 5357 AS delay_minutes, 126 AS views
    UNION ALL SELECT 288 AS race, '바다유리' AS nickname, '씨사이드 첫 원정' AS title, '일찍 와서 차에서 바다 보면서 아침 먹었어요. 대회보다 이 조용한 삼십 분이 오래 기억날 것 같습니다.' AS content, 1174 AS delay_minutes, 3 AS views
    UNION ALL SELECT 288 AS race, '기다리는중' AS nickname, '씨사이드 아침 산책 겸' AS title, '친구 하프 뛰는 날 옆에서 기다릴 바엔 저도 뛰자 싶어 5km 신청했어요. 결과는 제가 더 신났네요.' AS content, 2745 AS delay_minutes, 9 AS views
    UNION ALL SELECT 288 AS race, '영종일출' AS nickname, '영종도 가는 길' AS title, '다리 건너면서 보이는 바다에 잠이 확 깼습니다. 인천 살면서도 섬 쪽 대회는 여행 같아요.' AS content, 9153 AS delay_minutes, 70 AS views
    UNION ALL SELECT 288 AS race, '장갑두짝' AS nickname, '씨사이드에서 놓친 장갑' AS title, '잃어버린 줄 알고 공원 한 바퀴 더 돌았는데 바람막이 안쪽에 있었습니다. 덕분에 정리운동 완료.' AS content, 4936 AS delay_minutes, 131 AS views
    UNION ALL SELECT 288 AS race, '반듯한어깨' AS nickname, '맞바람에 자세 점검' AS title, '반환하고 나니 몸이 자꾸 앞으로 숙여져서 어깨 펴는 생각만 했어요. 페이스는 좀 떨어져도 시야가 트이니 좋았습니다.' AS content, 719 AS delay_minutes, 13 AS views
    -- 대회 292 · 후기 5개
    UNION ALL SELECT 292 AS race, '아라뱃사공' AS nickname, '아라타워가 보이는데' AS title, '저 타워까지만 가자 하면서 뛰는데 생각보다 거리가 안 줄어요. 평소에 자전거로만 다니던 길이라 감이 없었습니다.' AS content, 2751 AS delay_minutes, 44 AS views
    UNION ALL SELECT 292 AS race, '계양산다람쥐' AS nickname, '인천 10K 첫 동반주' AS title, '앞에서 끌어 달랬더니 친구가 계속 뒤돌아보는 게 미안해서 열심히 뛰었습니다. 덕분에 처음으로 55분 안에 들었어요.' AS content, 9213 AS delay_minutes, 85 AS views
    UNION ALL SELECT 292 AS race, '뱃고동' AS nickname, '뱃길 따라 5km' AS title, '아빠가 배 구경하느라 멈추실 때마다 저도 덩달아 쉬었어요. 오늘 목표는 부녀 완주라 딱 좋았습니다.' AS content, 8022 AS delay_minutes, 74 AS views
    UNION ALL SELECT 292 AS race, '명품구도' AS nickname, '아라타워 앞 인증 줄' AS title, '찍을 때 서로 휴대폰 바꿔 가며 단체사진 남겼어요. 저희 찍어 주신 분 구도가 아주 예술입니다.' AS content, 3805 AS delay_minutes, 135 AS views
    UNION ALL SELECT 292 AS race, '발소리박자' AS nickname, '경인아라뱃길 하프' AS title, '처음엔 길이 단조롭게 느껴졌는데 발소리 듣다 보니 오히려 리듬 잡기 쉬웠습니다. 오랜만에 일정하게 뛰었네요.' AS content, 11108 AS delay_minutes, 17 AS views
    -- 대회 343 · 후기 3개
    UNION ALL SELECT 343 AS race, '운서역일번출구' AS nickname, '컬처런 사진 정리 중' AS title, '씨사이드파크에서 찍은 사진만 백 장이 넘네요. 정작 뛰는 사진은 하나도 없고 출발 전 브이 사진뿐입니다.' AS content, 9350 AS delay_minutes, 126 AS views
    UNION ALL SELECT 343 AS race, '바람막이필수' AS nickname, '하프 끝나고 갈아입을 옷' AS title, '뛸 때는 더워서 몰랐는데 멈추니까 바닷바람에 금방 식었어요. 가방에 얇은 겉옷 넣어 둔 게 신의 한 수.' AS content, 5167 AS delay_minutes, 3 AS views
    UNION ALL SELECT 343 AS race, '파랑에파랑' AS nickname, '컬처런 10km 코디 실패' AS title, '바다색에 맞춰 파랑으로 입고 갔는데 배경이랑 한 몸이 됐어요. 다음엔 주황으로 도전합니다.' AS content, 6891 AS delay_minutes, 78 AS views
    -- 대회 349 · 후기 4개
    UNION ALL SELECT 349 AS race, '만수동코알라' AS nickname, '인천대공원에서 10km' AS title, '꽃 보러만 오던 대공원이 이렇게 넓었나 싶었어요. 끝나고 문화마당에서 친구들하고 스트레칭하다 한참 앉아 있었네요.' AS content, 9624 AS delay_minutes, 44 AS views
    UNION ALL SELECT 349 AS race, '아침형인간실패' AS nickname, '대공원 들어갈 때부터 전력질주' AS title, '정문 도착하면 바로 집결지인 줄 알았습니다. 문화마당까지 뛰어서 갔더니 준비운동 따로 필요 없었어요.' AS content, 5441 AS delay_minutes, 85 AS views
    UNION ALL SELECT 349 AS race, '워밍업과다' AS nickname, '문화마당에서 몸풀기' AS title, '공원 한 바퀴 돌며 몸 푼다는 게 욕심내서 많이 걸었더니 경기 중반부터 다리가 무겁더라고요.' AS content, 2674 AS delay_minutes, 139 AS views
    UNION ALL SELECT 349 AS race, '초록호흡' AS nickname, '대공원 나무 냄새' AS title, '늘 아스팔트 길만 뛰다 초록 많은 곳에 오니 기분부터 달랐어요. 이왕 온 김에 끝나고도 한참 산책했습니다.' AS content, 9977 AS delay_minutes, 21 AS views
    -- 대회 267 · 후기 4개
    UNION ALL SELECT 267 AS race, '검암맘' AS nickname, '아시아드에서 네 살 차이 남매' AS title, '첫째가 둘째 기다려 줄까 걱정했는데 4km 내내 손잡아 주더라고요. 집에서도 이러면 얼마나 좋을까.' AS content, 9898 AS delay_minutes, 126 AS views
    UNION ALL SELECT 267 AS race, '풍선껌' AS nickname, '인천 어린이 마라톤의 주인공' AS title, '딸이 본인 배번호를 방문에 붙여 놨어요. 오늘 아침엔 유치원 선생님한테도 보여 준다고 떼어 갔습니다.' AS content, 4840 AS delay_minutes, 3 AS views
    UNION ALL SELECT 267 AS race, '가위바위보왕' AS nickname, '4km와 열 번의 가위바위보' AS title, '아이가 이기면 걷고 제가 이기면 뛰기로 했어요. 오늘따라 애가 왜 이렇게 잘하는지.' AS content, 4865 AS delay_minutes, 82 AS views
    UNION ALL SELECT 267 AS race, '달력스티커' AS nickname, '아시아드에서 약속 지켰어요' AS title, '작년엔 감기 걸려 못 갔는데 올해는 아이가 달력에 날짜까지 표시해 뒀더라고요. 완주하고 도장도 찍었습니다.' AS content, 648 AS delay_minutes, 143 AS views
    -- 대회 250 · 후기 7개
    UNION ALL SELECT 250 AS race, '목포역앞' AS nickname, '유달산과 바다가 한눈에' AS title, '목포는 먹으러만 왔는데 이번에 뛰며 본 풍경이 더 기억에 남습니다. 특히 바다 쪽으로 시야가 열릴 때 참 좋았어요.' AS content, 10737 AS delay_minutes, 44 AS views
    UNION ALL SELECT 250 AS race, '남도한바퀴' AS nickname, '종합경기장 집결 후기' AS title, '일찍 도착해서 차에서 눈 좀 붙인다는 게 깊이 잠들었습니다. 옆 차 문 닫는 소리 아니었으면 그대로 늦을 뻔했네요.' AS content, 6554 AS delay_minutes, 85 AS views
    UNION ALL SELECT 250 AS race, '항구의낮' AS nickname, '목포 항구 쪽 풍경' AS title, '전날 밤에 본 바다랑 아침에 뛰며 보는 바다가 전혀 다르네요. 동행이랑 어느 쪽이 더 좋은지 한참 얘기했습니다.' AS content, 7951 AS delay_minutes, 25 AS views
    UNION ALL SELECT 250 AS race, '유달산아래' AS nickname, '유달산 보면서 고향 생각' AS title, '학생 때 매일 보던 산인데 오랜만에 와서 그런지 새삼 멋있었습니다. 부모님한테 사진부터 보냈어요.' AS content, 3734 AS delay_minutes, 86 AS views
    UNION ALL SELECT 250 AS race, '목포삼대' AS nickname, '목포에서 3대가 모인 날' AS title, '저만 뛰고 부모님이랑 아이들은 응원하러 왔습니다. 도착하니 제 얘기보다 점심 메뉴 토론이 더 뜨거웠어요.' AS content, 11037 AS delay_minutes, 147 AS views
    UNION ALL SELECT 250 AS race, '보폭짧게' AS nickname, '오르막에서 짧게 짧게' AS title, '유달산 근처에서 보폭 줄이니까 걷는 분이랑 거의 나란히 가더라고요. 눈 마주치고 서로 웃었습니다.' AS content, 6820 AS delay_minutes, 29 AS views
    UNION ALL SELECT 250 AS race, '주차장탐험' AS nickname, '목포 종합경기장 집결 메모' AS title, '일행 차를 찾느라 배터리 꽤 썼습니다. 주차 위치를 사진으로 공유하는 게 훨씬 빠를 것 같아요.' AS content, 2603 AS delay_minutes, 90 AS views
    -- 대회 254 · 후기 3개
    UNION ALL SELECT 254 AS race, '나주배한쪽' AS nickname, '영산강정원에서 기브런' AS title, '기부하자는 말에 신청한 첫 5km예요. 걸을 생각으로 운동화 신고 갔다가 분위기에 휩쓸려 꽤 많이 뛰었습니다.' AS content, 8131 AS delay_minutes, 126 AS views
    UNION ALL SELECT 254 AS race, '혁신도시야간반' AS nickname, '오랜만에 햇빛 아래 10K' AS title, '항상 밤에만 뛰다가 나주에서 낮에 뛰니 눈이 부셨어요. 선글라스가 왜 필요한지 이번에 납득했습니다.' AS content, 3948 AS delay_minutes, 3 AS views
    UNION ALL SELECT 254 AS race, '기부하는별' AS nickname, '영산강에서 기부 첫걸음' AS title, '나주에 온 김에 기브런까지 하고 갑니다. 의미 있는 일에 참여하고 제 10km 기록도 남겨서 뿌듯해요.' AS content, 9906 AS delay_minutes, 151 AS views
    -- 대회 265 · 후기 5개
    UNION ALL SELECT 265 AS race, '산수유차' AS nickname, '구례 봄길 엄마랑 걸었어요' AS title, '공설운동장까지 가는 길부터 엄마가 꽃 이름 알려 주느라 바쁘셨어요. 5키로 내내 들은 이름 중 두 개는 기억납니다.' AS content, 4085 AS delay_minutes, 44 AS views
    UNION ALL SELECT 265 AS race, '지리산초입' AS nickname, '구례에서 하프 두 시간' AS title, '시계로 딱 두 시간 하고 6초. 물 마실 때 조금만 덜 쉬었으면 어땠을까 자꾸 생각나요.' AS content, 11422 AS delay_minutes, 85 AS views
    UNION ALL SELECT 265 AS race, '자전거한대' AS nickname, '지리산 자락에서 만난 봄' AS title, '구례는 차로 지나치기만 했는데 운동화로 천천히 다녀 보니 다음엔 자전거도 가져오고 싶어졌어요.' AS content, 4794 AS delay_minutes, 33 AS views
    UNION ALL SELECT 265 AS race, '인사성갑' AS nickname, '공설운동장엔 미리 가세요' AS title, '여유 있게 잡았다고 생각했는데 지인들 만나 인사하다 보니 시간이 모자랐습니다. 스트레칭은 미리 해 둘걸.' AS content, 577 AS delay_minutes, 94 AS views
    UNION ALL SELECT 265 AS race, '꽃피는골목' AS nickname, '구례 10키로 후 꽃구경' AS title, '다 뛰고 가족들이랑 걸었던 속도가 평소의 절반이었어요. 그만큼 봄길을 오래 봤다고 생각하렵니다.' AS content, 7880 AS delay_minutes, 155 AS views
    -- 대회 271 · 후기 4개
    UNION ALL SELECT 271 AS race, '녹차한모금' AS nickname, '보성 풀 완주 기념' AS title, '훈련 때 한 번도 못 가 본 32km 너머가 무서웠어요. 막상 가 보니 힘은 들어도 한 걸음씩 나가긴 하더군요.' AS content, 3484 AS delay_minutes, 126 AS views
    UNION ALL SELECT 271 AS race, '벌교꼬막' AS nickname, '녹차 마라톤 5km 나들이' AS title, '친척 집에 모여 전날부터 소풍 준비하듯 들떴습니다. 보성공설운동장에서 사촌들 다 같이 찍은 사진이 올해 가족사진 됐어요.' AS content, 10821 AS delay_minutes, 3 AS views
    UNION ALL SELECT 271 AS race, '차밭옆집' AS nickname, '보성 10km 달린 날' AS title, '고향 친구들과 십 년 만에 찍은 단체사진이 죄다 땀범벅입니다. 다들 바빠서 못 만난다더니 대회 신청하니까 모이네요.' AS content, 6638 AS delay_minutes, 44 AS views
    UNION ALL SELECT 271 AS race, '전남여행자' AS nickname, '녹차밭보다 먼저 온 곳' AS title, '여행 첫 일정이 보성공설운동장일 줄은 몰랐어요. 아내 하프 응원하려다가 저도 5키로 뛰고 왔습니다.' AS content, 3663 AS delay_minutes, 37 AS views
    -- 대회 321 · 후기 4개
    UNION ALL SELECT 321 AS race, '배시간확인' AS nickname, '섬에서 달린 열 킬로' AS title, '런포 아일랜드 덕분에 처음 가 본 곳입니다. 사람들 사이가 벌어지니 발소리랑 바람만 들리는 순간이 있었어요.' AS content, 5335 AS delay_minutes, 85 AS views
    UNION ALL SELECT 321 AS race, '여행하는문어' AS nickname, '여산 노인정 앞에서' AS title, '공터를 제대로 찾아온 건지 반신반의하다 운동복 입은 분들 보고 안심했어요. 뛰고 나서 마을 한 바퀴 더 걸었습니다.' AS content, 1152 AS delay_minutes, 126 AS views
    UNION ALL SELECT 321 AS race, '여산손님' AS nickname, '공터에 모인 사람들' AS title, '여산 마을에 하나둘 운동복 차림이 보이기 시작할 때부터 설렜어요. 출발 전까지 다들 섬에 어떻게 왔는지 얘기했습니다.' AS content, 10966 AS delay_minutes, 98 AS views
    UNION ALL SELECT 321 AS race, '문어친구' AS nickname, '섬에 두고 온 선글라스' AS title, '찾으러 또 가면 되지 했더니 친구가 자기 가방에서 꺼내 주네요. 다시 갈 핑계가 사라졌습니다.' AS content, 6749 AS delay_minutes, 159 AS views
    -- 대회 372 · 후기 8개
    UNION ALL SELECT 372 AS race, '무주반딧불' AS nickname, '소이나루에서 12km' AS title, '10은 짧고 하프는 길어서 골랐습니다. 마지막 2키로가 딱 제가 평소에 빼먹던 훈련 같더군요.' AS content, 1289 AS delay_minutes, 3 AS views
    UNION ALL SELECT 372 AS race, '구천동댁' AS nickname, '4km 같이 다녀왔어요' AS title, '아버지는 무주에서 풀 뛰고 저랑 엄마는 4km만 다녀왔습니다. 기다리는 시간에 둘이 오랜만에 긴 이야기 나눴어요.' AS content, 7751 AS delay_minutes, 44 AS views
    UNION ALL SELECT 372 AS race, '오후의약속' AS nickname, '풀 대신 24로 정한 이유' AS title, '무주에서 가족들이랑 오후 약속이 있어서 짧게 잡았는데도 마지막에 다급해졌습니다. 제 다리를 너무 믿었어요.' AS content, 2532 AS delay_minutes, 41 AS views
    UNION ALL SELECT 372 AS race, '딱팔킬로' AS nickname, '8km 이런 거리 좋네요' AS title, '5는 아쉽고 10은 좀 겁났는데 소이나루에서 딱 맞는 거리를 뛰었습니다. 다음 달엔 열까지 가 볼게요.' AS content, 9835 AS delay_minutes, 102 AS views
    UNION ALL SELECT 372 AS race, '삼각유부' AS nickname, '소이나루 공원에서 아침밥' AS title, '차 트렁크에 앉아서 싸 온 유부초밥 먹었어요. 무주까지 새벽 운전한 피로가 좀 풀리더군요.' AS content, 5618 AS delay_minutes, 163 AS views
    UNION ALL SELECT 372 AS race, '박수부대' AS nickname, '풀 뛰는 사람 옆에서' AS title, '저는 12라 일찍 끝났는데 계속 달리는 분들이 대단해 보였어요. 한참 박수 치다 손바닥이 빨개졌습니다.' AS content, 506 AS delay_minutes, 45 AS views
    UNION ALL SELECT 372 AS race, '여름부터' AS nickname, '네 번의 계절 끝에' AS title, '작년 여름부터 시작해 딱 일 년 만에 무주에서 풀 완주했습니다. 시계에 남은 첫 2km 기록이랑 비교하니 감개무량하네요.' AS content, 7809 AS delay_minutes, 106 AS views
    UNION ALL SELECT 372 AS race, '긴걸음할배' AS nickname, '할아버지랑 4km 약속' AS title, '천천히 걸어도 기다려 준다고 했는데 오히려 제가 사진 찍느라 계속 뒤처졌습니다. 할아버지 걸음이 장난 아니네요.' AS content, 3592 AS delay_minutes, 167 AS views
    -- 대회 376 · 후기 7개
    UNION ALL SELECT 376 AS race, '계곡물소리' AS nickname, '장수 쿨밸리 18K' AS title, '계곡이 가까워지면 소리부터 달라져서 그게 그렇게 반가웠습니다. 젖은 양말 갈아 신을 거 하나 더 챙길걸 그랬어요.' AS content, 9328 AS delay_minutes, 85 AS views
    UNION ALL SELECT 376 AS race, '안경에김서림' AS nickname, '18km에 세 시간 넘게' AS title, '로드 기록으로 돌아갈 버스 잡았다가 급하게 변경했어요. 장수 산길에선 시간 계산 새로 해야겠네요.' AS content, 5145 AS delay_minutes, 126 AS views
    UNION ALL SELECT 376 AS race, '계곡너머' AS nickname, '계곡 옆에선 목소리 높이기' AS title, '물소리에 앞에서 하는 말이 하나도 안 들렸어요. 그냥 웃고 따라갔는데 뭐 먹고 싶냐는 얘기였답니다.' AS content, 10895 AS delay_minutes, 49 AS views
    UNION ALL SELECT 376 AS race, '달그락가방' AS nickname, '장수 18K 배낭 무게' AS title, '혹시 몰라 이것저것 넣었더니 뛰면서 계속 달그락거렸어요. 다음엔 빈 공간부터 줄여야겠습니다.' AS content, 6678 AS delay_minutes, 110 AS views
    UNION ALL SELECT 376 AS race, '쿨한만두' AS nickname, '쿨밸리라는 이름 믿었는데' AS title, '오를 땐 열이 확 올라 시원한지도 모르다가 잠깐 멈추니까 산바람이 느껴지더군요. 물소리가 참 좋았습니다.' AS content, 2461 AS delay_minutes, 171 AS views
    UNION ALL SELECT 376 AS race, '장수슬리퍼' AS nickname, '장수종합경기장에 차 두고' AS title, '차에 갈아 신을 슬리퍼 준비한 친구가 오늘의 승자입니다. 전 젖은 신발 그대로 집까지 갔네요.' AS content, 9764 AS delay_minutes, 53 AS views
    UNION ALL SELECT 376 AS race, '산길동료' AS nickname, '돌길 앞에서 느려져도' AS title, '뒤에서 오시던 분이 편하게 가라고 해 주셔서 마음이 놓였습니다. 산에서 들은 말 한마디가 오래 가네요.' AS content, 5547 AS delay_minutes, 114 AS views
    -- 대회 386 · 후기 8개
    UNION ALL SELECT 386 AS race, '밤산책자' AS nickname, '논개사당에서 출발한 밤' AS title, '13K 뛰면서 앞사람 불빛이 나무 사이로 사라질 때마다 살짝 겁났습니다. 뒤에서 누가 따라오면 괜히 든든했어요.' AS content, 3842 AS delay_minutes, 3 AS views
    UNION ALL SELECT 386 AS race, '렌턴두개' AS nickname, '장수 37K 밤새 걸은 느낌' AS title, '야간 산길은 발밑만 보게 돼서 목이 이렇게 뻐근할 줄 몰랐네요. 골인하고 제일 먼저 한 게 하늘 보기였습니다.' AS content, 11179 AS delay_minutes, 44 AS views
    UNION ALL SELECT 386 AS race, '이마에해' AS nickname, '헤드랜턴 켠 우리 셋' AS title, '논개사당에서 불빛 맞춰 놓고 사진 찍었는데 이마에 작은 해가 세 개 떠 있어요.' AS content, 1330 AS delay_minutes, 175 AS views
    UNION ALL SELECT 386 AS race, '별세는밤' AS nickname, '장수 밤길 13키로' AS title, '낮에 익숙하던 나무도 밤엔 다르게 보이네요. 잠깐 올려다본 별이 오늘 본 것 중 제일 예뻤습니다.' AS content, 7738 AS delay_minutes, 57 AS views
    UNION ALL SELECT 386 AS race, '불빛하나' AS nickname, '라이트 각도 조절' AS title, '너무 가까이 비춰서 목만 숙이고 있더라고요. 앞서 가는 분이 알려 주신 대로 조금 올리니 한결 낫더군요.' AS content, 3521 AS delay_minutes, 118 AS views
    UNION ALL SELECT 386 AS race, '하천야간조' AS nickname, '퇴근 후 야간훈련의 결과' AS title, '집 앞 하천에선 나름 날아다녔는데 장수 산길은 딴 세상이었어요. 37K 무사히 마친 걸로 만족합니다.' AS content, 10824 AS delay_minutes, 179 AS views
    UNION ALL SELECT 386 AS race, '날벌레사절' AS nickname, '날벌레와의 동행' AS title, '불빛이 저한테만 있는 것도 아닌데 왜 이렇게 몰리는지. 사진 보니 얼굴 앞에 점이 수십 개네요.' AS content, 6607 AS delay_minutes, 61 AS views
    UNION ALL SELECT 386 AS race, '온수한잔' AS nickname, '다 뛰고 따뜻한 물 한 잔' AS title, '보온병 들고 기다려 준 남동생 덕에 살았습니다. 밤에 산 타는 누나 이해 못 한다더니 챙길 건 다 챙겨 왔네요.' AS content, 2390 AS delay_minutes, 122 AS views
    -- 대회 411 · 후기 7개
    UNION ALL SELECT 411 AS race, '홍로사과' AS nickname, '사과 코스 이름만 귀여움' AS title, '16K 만만하게 봤다가 장수에서 제대로 운동하고 갑니다. 토마토 신청한 친구들이 먼저 끝내고 놀리더라고요.' AS content, 8436 AS delay_minutes, 85 AS views
    UNION ALL SELECT 411 AS race, '토마토두알' AS nickname, '레드푸드 온 가족 취향대로' AS title, '저는 토마토 10K 남편은 오미자 5K. 내년엔 거리 바꾸자고 했더니 남편이 그냥 오미자 두 번 뛰겠답니다.' AS content, 3378 AS delay_minutes, 126 AS views
    UNION ALL SELECT 411 AS race, '오미자에이드' AS nickname, '장수에서 짧게 달리고' AS title, '오미자 5K 완주하고 체험관 근처에서 사진 찍으며 기다렸습니다. 사과 코스 다녀온 동생이 제 간식까지 가져갔어요.' AS content, 10715 AS delay_minutes, 3 AS views
    UNION ALL SELECT 411 AS race, '말달리자' AS nickname, '말역사체험관에서 찍은 말 포즈' AS title, '레드푸드라 빨간 옷 맞춰 입고 갔어요. 말처럼 뛰는 사진 찍다가 본 경기 전에 벌써 땀 뺐습니다.' AS content, 9693 AS delay_minutes, 183 AS views
    UNION ALL SELECT 411 AS race, '토마토장수' AS nickname, '토마토 10K 첫 참가' AS title, '엄마가 사과 사 오랬는데 종목 이름에 정신 팔려 진짜로 토마토만 사 갔네요.' AS content, 5476 AS delay_minutes, 65 AS views
    UNION ALL SELECT 411 AS race, '빠른아내' AS nickname, '장수 사과 코스 부부 후기' AS title, '남편이랑 16 뛰고 서로 기록 안 묻기로 했는데 집에 오자마자 운동 앱으로 확인했습니다. 제가 12초 빨랐어요.' AS content, 1259 AS delay_minutes, 126 AS views
    UNION ALL SELECT 411 AS race, '오미자단맛' AS nickname, '오미자 다섯 가지 맛' AS title, '처음엔 달고 끝엔 쓰다고 친구가 그러더니 진짜 4km부터 힘들더라고요. 이름 잘 지었습니다.' AS content, 7667 AS delay_minutes, 8 AS views
    -- 대회 364 · 후기 7개
    UNION ALL SELECT 364 AS race, '덕유산솔방울' AS nickname, '베리로드 19K 첫 도전' AS title, '덕유산 광장에 가니 장비 제대로 갖춘 분들이 많아서 긴장했습니다. 제 속도로 올라가니까 생각보다 오래 버틸 만했어요.' AS content, 7972 AS delay_minutes, 44 AS views
    UNION ALL SELECT 364 AS race, '흙길좋아' AS nickname, '무주 내려오는 길이 아쉽네요' AS title, '발밑만 신경 쓰다 보니 사진 한 장 안 찍었더군요. 다음엔 중간에 풍경 볼 시간까지 넣어서 오려고요.' AS content, 3789 AS delay_minutes, 85 AS views
    UNION ALL SELECT 364 AS race, '산새봄' AS nickname, '무주 트레일 입문기' AS title, '19km에 배낭까지 메고 뛰자니 첫 오르막부터 정신 번쩍 들었습니다. 평지에서 연습한 게 전부였거든요.' AS content, 3450 AS delay_minutes, 69 AS views
    UNION ALL SELECT 364 AS race, '단짝발견' AS nickname, '덕유산에서 찾은 단짝' AS title, '걷는 속도도 쉬는 주기도 비슷한 분과 거의 끝까지 같이 왔습니다. 다음에 또 산에서 뵈어요.' AS content, 10753 AS delay_minutes, 130 AS views
    UNION ALL SELECT 364 AS race, '출근길비틀' AS nickname, '베리로드 다음 날 출근길' AS title, '버스에서 내릴 때 허벅지에 힘이 안 들어가 뒤로 내릴 뻔했어요. 산에서 내려오는 연습 좀 해야겠네요.' AS content, 6536 AS delay_minutes, 12 AS views
    UNION ALL SELECT 364 AS race, '이른광장' AS nickname, '국립공원 광장에서 몸풀기' AS title, '일찍 도착한 덕에 두 눈으로 산 구경 실컷 했습니다. 달리기 시작하니 돌 뿌리만 보이더라고요.' AS content, 2319 AS delay_minutes, 73 AS views
    UNION ALL SELECT 364 AS race, '주저앉기' AS nickname, '19K의 마지막 사진' AS title, '완주하자마자 바닥에 주저앉았는데 친구가 그 순간을 찍었습니다. 활짝 웃는 것보다 그게 더 마음에 들어요.' AS content, 9622 AS delay_minutes, 134 AS views
    -- 대회 315 · 후기 10개
    UNION ALL SELECT 315 AS race, '김녕바게트' AS nickname, '빵 먹기 전 딱 5km' AS title, '구좌체육공원에서 친구랑 출발 전에 빵집 리스트부터 짰습니다. 숙소 돌아가 보니 뛴 시간보다 빵 고른 시간이 더 길어요.' AS content, 9686 AS delay_minutes, 126 AS views
    UNION ALL SELECT 315 AS race, '월정리파랑' AS nickname, '제주 첫 원정 10km' AS title, '렌터카에 모자 두고 온 게 내내 생각났어요. 김녕 햇빛에 이마만 예쁘게 탔습니다.' AS content, 5503 AS delay_minutes, 3 AS views
    UNION ALL SELECT 315 AS race, '접이가방' AS nickname, '구좌 아침 빵지순례' AS title, '짐에 운동화 넣느라 공간이 없어 빵을 몇 개 못 샀습니다. 같이 간 언니는 접이식 가방까지 챙겨 왔더군요.' AS content, 5405 AS delay_minutes, 16 AS views
    UNION ALL SELECT 315 AS race, '구좌사람' AS nickname, '김녕에서 딱 오천 미터' AS title, '5키로 신청하고 연습도 정확히 5만 했는데 숙소부터 체육공원까지 걷는 거리를 빼먹었네요. 아침부터 활동량 초과 달성.' AS content, 1188 AS delay_minutes, 77 AS views
    UNION ALL SELECT 315 AS race, '오븐예열' AS nickname, '공원에서 만난 빵 동호회' AS title, '다들 달리기 모임인 줄 알았는데 제빵 수업 같이 듣던 분들이래요. 저희도 다음엔 앞치마 맞춰 입고 오려고요.' AS content, 8491 AS delay_minutes, 138 AS views
    UNION ALL SELECT 315 AS race, '가방주인' AS nickname, '10K 원정 짐 분실 소동' AS title, '가방이 똑같아서 친구랑 바꿔 들고 숙소까지 왔습니다. 제주 떠나기 전에 알아서 다행이에요.' AS content, 3379 AS delay_minutes, 20 AS views
    UNION ALL SELECT 315 AS race, '제주또갈래' AS nickname, '첫 제주 러닝은 김녕' AS title, '전날 렌터카로 지나가며 봐 둔 길에 아침부터 러너들이 보이니 설레더라고요. 이제 여행 갈 때마다 대회 찾아볼 듯.' AS content, 10682 AS delay_minutes, 81 AS views
    UNION ALL SELECT 315 AS race, '흑돼지세점' AS nickname, '빵빵런 전날의 고민' AS title, '흑돼지를 더 먹을지 말지 고민했던 시간이 아까웠어요. 어차피 다음 날 10키로 다 뛰고 또 먹으러 갔거든요.' AS content, 6465 AS delay_minutes, 142 AS views
    UNION ALL SELECT 315 AS race, '이모조카' AS nickname, '구좌에서 이모랑 나란히' AS title, '이모가 제주 이사하고 자주 못 만났는데 대회 핑계로 놀러 왔습니다. 오랜만에 둘이 말할 시간도 길어서 좋았어요.' AS content, 2248 AS delay_minutes, 24 AS views
    UNION ALL SELECT 315 AS race, '빵열쇠' AS nickname, '빵 모양 키링 달고' AS title, '달릴 때마다 가방에 달린 크루아상이 등을 툭툭 쳐서 중간에 떼고 뛰었어요. 사진으로는 예뻤는데 실전은 다르네요.' AS content, 9551 AS delay_minutes, 85 AS views
    -- 대회 333 · 후기 6개
    UNION ALL SELECT 333 AS race, '성산일출봉옆' AS nickname, '일출고성운동장이 들썩들썩' AS title, '제주국제관광마라톤 이름답게 여기저기서 다른 말이 들렸어요. 하프 뛰다 자꾸 마주친 분이랑 말없이 엄지 척 주고받았습니다.' AS content, 4200 AS delay_minutes, 44 AS views
    UNION ALL SELECT 333 AS race, '고기국수한그릇' AS nickname, '제주에서 세 번째 풀' AS title, '기록은 세 번 중 꼴찌입니다. 그래도 마지막까지 웃으면서 들어간 게 처음이라 이번 사진이 제일 마음에 들어요.' AS content, 10662 AS delay_minutes, 85 AS views
    UNION ALL SELECT 333 AS race, '당근주스' AS nickname, '제주 원정 짐 싸기' AS title, '신발만큼은 기내에 들고 탔습니다. 정작 꼭 쓰던 모자는 집 현관에 걸어 두고 왔네요.' AS content, 6479 AS delay_minutes, 126 AS views
    UNION ALL SELECT 333 AS race, '성산바라기' AS nickname, '10km 뛰고 카페에서' AS title, '창가에 앉아 아직 뛰는 분들 보는데 괜히 같이 뭉클해져서 다시 나가 응원했습니다.' AS content, 2296 AS delay_minutes, 3 AS views
    UNION ALL SELECT 333 AS race, '돌하르방옆' AS nickname, '풀 완주하고 다음 날' AS title, '제주까지 왔으니 오름도 가자는 계획은 일어나자마자 취소했어요. 숙소 앞 바다만 실컷 봤습니다.' AS content, 9633 AS delay_minutes, 44 AS views
    UNION ALL SELECT 333 AS race, '성산바람' AS nickname, '일출고성에서 들은 여러 말' AS title, '옆에서 외국인 참가자분이 건넨 인사에 얼떨결에 한국말로 대답했어요. 알아듣고 웃으셔서 덩달아 웃었습니다.' AS content, 5334 AS delay_minutes, 146 AS views
    -- 대회 344 · 후기 2개
    UNION ALL SELECT 344 AS race, '오름수첩' AS nickname, '유채꽃 프라자 찾아가는 길' AS title, '내비에 목적지 미리 찍어 둬서 다행이었습니다. 10K 끝나고 돌아가는 길에 아침에 못 본 오름들이 눈에 들어왔어요.' AS content, 9770 AS delay_minutes, 85 AS views
    UNION ALL SELECT 344 AS race, '제주사는육지인' AS nickname, '30K 오름 오를 때마다' AS title, '이름처럼 계속 오르네요 ㅎㅎ 뒤돌아볼 때마다 지나온 길이 줄처럼 보여서 신기했습니다.' AS content, 5587 AS delay_minutes, 126 AS views
    -- 대회 436 · 후기 2개
    UNION ALL SELECT 436 AS race, '한라구름' AS nickname, '트랜스제주 60 마쳤습니다' AS title, '한라산에서 발목에 힘이 풀려 몇 번 멈췄어요. 완주하고 제일 먼저 든 생각은 이제 배낭 내려도 된다 였습니다.' AS content, 6289 AS delay_minutes, 3 AS views
    UNION ALL SELECT 436 AS race, '산길초보윤' AS nickname, '20km로도 벅찬 하루' AS title, '긴 코스 참가자들 장비 보며 신기해하다가 막상 뛰니 제 신발끈 묶기도 바빴습니다. 제주 흙이 아직도 밑창에 남아 있어요.' AS content, 2106 AS delay_minutes, 44 AS views
    -- 대회 455 · 후기 10개
    UNION ALL SELECT 455 AS race, '한림돌담' AS nickname, '풍차런에 바람이 빠질 리가' AS title, '한림에서 출발 전에 머리 단단히 묶고 갔는데 잔머리는 어쩔 수가 없네요. 5K 사진이 전부 사자머리.' AS content, 2243 AS delay_minutes, 85 AS views
    UNION ALL SELECT 455 AS race, '서쪽노을' AS nickname, '제주 여행 첫날 10km' AS title, '짐 풀기도 전에 달리러 갔습니다. 일행은 느지막이 아침 먹고 저는 땀범벅으로 합류했어요. 각자 취향 존중해 준 친구들 고맙다!' AS content, 9580 AS delay_minutes, 126 AS views
    UNION ALL SELECT 455 AS race, '한림배구경' AS nickname, '한림항 아침 산책부터' AS title, '출발 전에 배 구경하다가 단체 사진 찍는 시간 놓쳤습니다. 한림까지 와서 혼자 합성될 줄이야.' AS content, 1117 AS delay_minutes, 28 AS views
    UNION ALL SELECT 455 AS race, '풍차한바퀴' AS nickname, '날개 돌아가는 속도' AS title, '풍차가 돌아가는 걸 보고 오늘 기록 욕심은 접었습니다. 10km 무사히 즐기고 온 걸로 충분해요.' AS content, 8420 AS delay_minutes, 89 AS views
    UNION ALL SELECT 455 AS race, '따뜻한잔' AS nickname, '제주 서쪽에서 첫 5K' AS title, '바람에 얼굴이 얼얼했는데 끝나고 마신 따뜻한 라떼가 정말 맛있었습니다. 다음번엔 장갑도 챙겨야겠어요.' AS content, 4203 AS delay_minutes, 150 AS views
    UNION ALL SELECT 455 AS race, '점프다섯' AS nickname, '풍차 앞 점프샷' AS title, '일행 다섯 명이 동시에 뜬 사진을 드디어 건졌어요. 다 뛰고 점프를 열 번 넘게 한 건 좀 무리였습니다.' AS content, 10611 AS delay_minutes, 32 AS views
    UNION ALL SELECT 455 AS race, '바다할매' AS nickname, '수협 근처에서 나는 냄새' AS title, '바닷가 사는 할머니 댁 생각이 나더라고요. 대회 끝나고 오랜만에 안부 전화 드렸습니다.' AS content, 6394 AS delay_minutes, 93 AS views
    UNION ALL SELECT 455 AS race, '창가자리' AS nickname, '한림행 버스 창가에서' AS title, '가는 내내 조용하던 러너들이 돌아올 때는 서로 기록 묻느라 바쁘더라고요. 저도 옆 분이랑 친구 됐어요.' AS content, 2177 AS delay_minutes, 154 AS views
    UNION ALL SELECT 455 AS race, '반팔두벌' AS nickname, '커플 운동복의 최후' AS title, '제주 바람에 겉옷을 못 벗어서 맞춰 입은 반팔은 숙소에서만 찍었네요. 그래도 색 고른 보람은 있었습니다.' AS content, 9480 AS delay_minutes, 36 AS views
    UNION ALL SELECT 455 AS race, '제주렌터카' AS nickname, '제주도민 친구에게 감사' AS title, '풍차런 전날 공항에서 데려다 주고 아침엔 한림까지 같이 와 줬어요. 10키로 다 뛴 저보다 친구가 더 피곤해 보였음.' AS content, 5263 AS delay_minutes, 97 AS views
    -- 대회 252 · 후기 5개
    UNION ALL SELECT 252 AS race, '은행잎한장' AS nickname, '현충사 앞에서 4km' AS title, '어릴 때 소풍 오던 은행나무길에 제 아이랑 왔어요. 손잡고 걷다가 나무 사이로 둘이 짧게 달리기도 했습니다.' AS content, 1077 AS delay_minutes, 3 AS views
    UNION ALL SELECT 252 AS race, '온양온천역' AS nickname, '백의종군길 하프의 끝' AS title, '아산에 연습하러 몇 번 와 본 덕인지 후반에 익숙한 길이 나오니 안심됐습니다. 혼자 연습할 때보다 6분 빨랐네요.' AS content, 8414 AS delay_minutes, 44 AS views
    UNION ALL SELECT 252 AS race, '은행나무옆' AS nickname, '현충사 은행나무 아래' AS title, '아침 산책하시는 분들 사이에서 혼자 스트레칭하다 동네 어르신한테 자세 교정까지 받았습니다.' AS content, 1046 AS delay_minutes, 158 AS views
    UNION ALL SELECT 252 AS race, '장군의마음' AS nickname, '아산에서 풀 처음' AS title, '후반에 혼자 속으로 이순신 장군님 찾으면서 뛰었어요. 완주하고 나서야 왜 그랬나 싶어 웃음이 났습니다.' AS content, 8349 AS delay_minutes, 40 AS views
    UNION ALL SELECT 252 AS race, '누나응원' AS nickname, '백의종군길 10키로 동행' AS title, '동생이 생전 처음 열을 채운 날이라 결승점에서 제가 더 신났어요. 가족들한테 자랑도 제가 다 했습니다.' AS content, 4132 AS delay_minutes, 101 AS views
    -- 대회 280 · 후기 5개
    UNION ALL SELECT 280 AS race, '대천조개' AS nickname, '머드보다 모래가 더 오래감' AS title, '대천해수욕장에서 신나게 사진 찍고 왔더니 차 안에 모래가 한가득입니다. 5km보다 청소가 더 힘들었음.' AS content, 9116 AS delay_minutes, 85 AS views
    UNION ALL SELECT 280 AS race, '보령댁' AS nickname, '임해 하프 끝나고 발 담그기' AS title, '신발 벗고 바닷물에 발부터 담갔습니다. 옆에서 애들이 같이 놀자는데 아빠는 여기까지가 한계다.' AS content, 4933 AS delay_minutes, 126 AS views
    UNION ALL SELECT 280 AS race, '거수경례' AS nickname, '임해 10키로와 모자 챙' AS title, '대천 쪽 바람에 모자가 벗겨질까 손이 자꾸 머리로 갔어요. 사진만 보면 내내 경례하며 달린 사람 같습니다.' AS content, 10540 AS delay_minutes, 162 AS views
    UNION ALL SELECT 280 AS race, '소파에착석' AS nickname, '보령에서 이른 휴가' AS title, '여름휴가 첫날을 하프로 열었더니 이후 이틀은 숙소 소파랑 한 몸이 됐습니다. 가족들한테 미안하네요.' AS content, 6323 AS delay_minutes, 44 AS views
    UNION ALL SELECT 280 AS race, '바지젖음' AS nickname, '바다에 들어갈 건 아니었는데' AS title, '러닝복 그대로 발만 담글 생각이었어요. 파도 한 번에 반바지까지 다 젖어서 그냥 놀았습니다.' AS content, 2106 AS delay_minutes, 105 AS views
    -- 대회 294 · 후기 10개
    UNION ALL SELECT 294 AS race, '모시송편' AS nickname, '한산모시 5K 가족런' AS title, '할머니 댁이 서천이라 사촌들이랑 맞춰서 신청했습니다. 친척들 응원 소리 덕에 멀리서도 우리 가족 위치가 다 들렸네요.' AS content, 9390 AS delay_minutes, 3 AS views
    UNION ALL SELECT 294 AS race, '장항선창가' AS nickname, '모시체육관에서 오랜만에 재회' AS title, '예전 동호회 분들을 여기서 다시 만났습니다. 10km 같이 뛰는 동안 밀린 근황 다 들었네요.' AS content, 5207 AS delay_minutes, 44 AS views
    UNION ALL SELECT 294 AS race, '한산꼬마' AS nickname, '한산모시 가족런 두 번째' AS title, '지난번엔 손잡고 걷던 애가 이번엔 엄마 빨리 오라며 돌아보네요. 일 년 사이에 이렇게 크다니요.' AS content, 9409 AS delay_minutes, 166 AS views
    UNION ALL SELECT 294 AS race, '외가댁지기' AS nickname, '서천 외갓집 가는 길' AS title, '운동복 차림으로 찾아뵈니 할머니가 달리기 해서 뭐 받았냐고 물으셨어요. 배번호 보여드리니까 일등인 줄 아십니다.' AS content, 5192 AS delay_minutes, 48 AS views
    UNION ALL SELECT 294 AS race, '마지막가속' AS nickname, '10km 막판에 만난 바람' AS title, '한산모시체육관 쪽으로 돌아오는데 순간 시원해서 저절로 속도가 붙었습니다. 마지막 구간 기록이 제일 빨랐어요.' AS content, 975 AS delay_minutes, 109 AS views
    UNION ALL SELECT 294 AS race, '모시셔츠' AS nickname, '모시옷 입고 올걸' AS title, '친구 아버지가 시원한 모시 셔츠 입고 응원 오셨는데 저희 중 제일 대회랑 잘 어울리셨어요.' AS content, 8278 AS delay_minutes, 170 AS views
    UNION ALL SELECT 294 AS race, '엄마찾기' AS nickname, '엄마와 각자 5K' AS title, '출발은 같이 해 놓고 사진 찍는다고 멈춘 사이에 엄마가 사라졌습니다. 그 뒤로 한 번도 못 따라잡았어요.' AS content, 4061 AS delay_minutes, 52 AS views
    UNION ALL SELECT 294 AS race, '머리끈하나' AS nickname, '한산에서 주운 작은 인연' AS title, '떨어뜨린 머리끈을 뒤에서 주워다 주신 분 만났어요. 나중에 같은 식당에서 또 마주쳐 인사드렸습니다.' AS content, 11364 AS delay_minutes, 113 AS views
    UNION ALL SELECT 294 AS race, '길치삼총사' AS nickname, '동네 친구 셋의 서천 여행' AS title, '운전 담당 길 찾기 담당 응원 담당 정해 갔는데 셋 다 길을 몰라서 조금 늦었어요. 다음엔 경로 예습부터.' AS content, 6252 AS delay_minutes, 174 AS views
    UNION ALL SELECT 294 AS race, '송편가게' AS nickname, '5키로 달리고 모시송편' AS title, '아버지가 사 놓으신 송편을 차 안에서 넷이 나눠 먹었어요. 완주 사진보다 먹는 사진이 더 잘 나왔습니다.' AS content, 2035 AS delay_minutes, 56 AS views
    -- 대회 336 · 후기 2개
    UNION ALL SELECT 336 AS race, '아산야경' AS nickname, '지중해마을 골목 사진' AS title, '라이트런 끝나고 친구랑 건물 앞에서 서로 사진 찍어 주다 늦게 들어갔어요. 5키로라 덜 지쳐서 좋았습니다.' AS content, 3904 AS delay_minutes, 85 AS views
    UNION ALL SELECT 336 AS race, '빛나는신끈' AS nickname, '짧고 굵게 다녀온 아산' AS title, '처음으로 야광 신발끈 달고 뛰었습니다. 본인은 발을 안 보니 모르겠고 뒤에서 뛰던 동생만 신났네요.' AS content, 11241 AS delay_minutes, 126 AS views
    -- 대회 428 · 후기 4개
    UNION ALL SELECT 428 AS race, '공주밤톨' AS nickname, '32K가 있어서 신청했어요' AS title, '가을 풀 대비해서 긴 거리 뛰어 볼 기회가 필요했는데 공주백제가 딱이었어요. 28부터 갑자기 느려진 게 숙제입니다.' AS content, 1298 AS delay_minutes, 3 AS views
    UNION ALL SELECT 428 AS race, '금강철교' AS nickname, '공주시민운동장으로 돌아오는 길' AS title, '하프 마지막에 옆에 계시던 분과 보폭이 맞아 나란히 왔습니다. 말 한마디 안 했지만 많이 의지가 됐어요.' AS content, 7760 AS delay_minutes, 44 AS views
    UNION ALL SELECT 428 AS race, '알밤줍기' AS nickname, '공주 풀 후반에 만난 분' AS title, '제가 걷기 시작할 때마다 같이 가자던 노란 조끼 선생님 덕분에 몇 번을 다시 뛰었습니다. 인사를 제대로 못 드렸어요.' AS content, 3577 AS delay_minutes, 85 AS views
    UNION ALL SELECT 428 AS race, '곰나루초보' AS nickname, '32 처음 뛰어 봅니다' AS title, '하프 통과하고도 10km 넘게 남았다는 게 충격이었어요. 가져간 젤 나눠 먹는 시간으로 구간을 쪼개니 한결 나았습니다.' AS content, 10914 AS delay_minutes, 126 AS views
    -- 대회 257 · 후기 6개
    UNION ALL SELECT 257 AS race, '음성고추' AS nickname, '반기문 4.2km 꼬마 완주자' AS title, '조카가 42키로의 딱 십분의 일이냐고 묻더라고요. 거의 맞는다고 하니 자기도 언젠가 풀 뛸 거라네요.' AS content, 2411 AS delay_minutes, 3 AS views
    UNION ALL SELECT 257 AS race, '감곡복숭아' AS nickname, '음성에서 첫 풀 도전기' AS title, '30까지는 계획대로였는데 그 뒤부터 물 마실 때마다 다시 뛰기가 어려웠습니다. 제일 힘들었던 건 주차한 차까지 걷는 길.' AS content, 9748 AS delay_minutes, 44 AS views
    UNION ALL SELECT 257 AS race, '대소면주민' AS nickname, '음성 하프 100분 도전' AS title, '1시간 41분 나왔습니다. 멀어지는 앞 그룹을 초반에 억지로 따라간 게 아쉽지만 다음 목표가 확실해졌어요.' AS content, 5565 AS delay_minutes, 85 AS views
    UNION ALL SELECT 257 AS race, '사진첩세권' AS nickname, '반기문 대회 10K 3년째' AS title, '매년 같은 자리에서 찍은 사진을 붙여 봤어요. 운동화는 계속 바뀌는데 자세는 그대로네요.' AS content, 9338 AS delay_minutes, 117 AS views
    UNION ALL SELECT 257 AS race, '동명이인A' AS nickname, '음성에서 만난 비슷한 이름' AS title, '응원단이 제 이름 부르는 줄 알고 손 흔들었는데 옆 분도 똑같이 흔들고 계셨어요. 두 분 덕에 잠깐 웃었습니다.' AS content, 5121 AS delay_minutes, 178 AS views
    UNION ALL SELECT 257 AS race, '빠른산책' AS nickname, '4.2가 반가운 이유' AS title, '부모님이랑 천천히 한 시간 안에 다녀오기 딱 좋았어요. 일찍 끝나서 풀 선두 들어오는 것도 봤습니다.' AS content, 904 AS delay_minutes, 60 AS views
    -- 대회 357 · 후기 9개
    UNION ALL SELECT 357 AS race, '충주호물결' AS nickname, '종합운동장 앞에서 시작한 약속' AS title, '작년에 친구랑 올해는 둘 다 10km 뛰자고 했는데 드디어 지켰네요. 서로 못 믿어서 신청 화면까지 캡처해 보냈던 사이입니다.' AS content, 6267 AS delay_minutes, 126 AS views
    UNION ALL SELECT 357 AS race, '탄금대아침' AS nickname, '충주 하프 무사히' AS title, '첫 5km 천천히 가자고 정해 놓고 또 신났어요. 남은 거리가 줄수록 말수도 같이 줄었습니다.' AS content, 2084 AS delay_minutes, 3 AS views
    UNION ALL SELECT 357 AS race, '검진완료' AS nickname, '충주 5km부터 시작' AS title, '회사 건강검진 끝나고 운동하자는 얘기만 석 달 하다 드디어 움직였습니다. 다음 주에도 모이자는 말까지 나왔어요.' AS content, 8207 AS delay_minutes, 121 AS views
    UNION ALL SELECT 357 AS race, '여행은나중에' AS nickname, '탄금대 다녀온 다음 날' AS title, '전날 관광하다 너무 많이 걸어서 그런가 첫발부터 허벅지가 묵직했어요. 다음 원정은 달리고 나서 구경합니다.' AS content, 3990 AS delay_minutes, 182 AS views
    UNION ALL SELECT 357 AS race, '왕큰막내' AS nickname, '종합운동장 계단에 앉아서' AS title, '하프 마친 동생 신발끈 풀어 주다가 어릴 때 생각났습니다. 저보다 한 뼘은 큰데 여전히 막내네요.' AS content, 11293 AS delay_minutes, 64 AS views
    UNION ALL SELECT 357 AS race, '열번째도전' AS nickname, '열 번째 10키로는 충주' AS title, '운동 앱에서 대회 기록만 모아 보니 딱 열 개예요. 첫 기록보다 11분 줄었습니다. 천천히라도 느는 맛이 있네요.' AS content, 7076 AS delay_minutes, 125 AS views
    UNION ALL SELECT 357 AS race, '충주친구' AS nickname, '충주에서 동반 완주 실패' AS title, '친구가 막판에 달려 나가길래 무슨 일인가 했더니 화장실이 급했대요. 덕분에 둘 다 기록 세웠습니다.' AS content, 1964 AS delay_minutes, 7 AS views
    UNION ALL SELECT 357 AS race, '따끈어묵' AS nickname, '충주 생각하면 사과였는데' AS title, '이제는 운동장 근처에서 새벽에 먹은 따뜻한 어묵이 먼저 떠오르네요. 긴장한 속이 좀 편해졌어요.' AS content, 9267 AS delay_minutes, 68 AS views
    UNION ALL SELECT 357 AS race, '짐까지완주' AS nickname, '길게 찍힌 하프 기록' AS title, '결승 들어와서 시계를 멈춘다는 게 가방 찾고 나서야 생각났어요. 제 기록엔 짐 찾는 시간까지 포함됐습니다.' AS content, 5050 AS delay_minutes, 129 AS views
    -- 대회 388 · 후기 5개
    UNION ALL SELECT 388 AS race, '청풍명월' AS nickname, '금수산 13K 다녀왔습니다' AS title, '힐하우스 쪽에서 보는 경치에 반해서 출발도 전에 폰 배터리를 너무 썼어요. 산에 들어가서는 사진 아껴 찍었습니다.' AS content, 7981 AS delay_minutes, 44 AS views
    UNION ALL SELECT 388 AS race, '제천약초' AS nickname, '산악 22K 내리막 숙제' AS title, '올라갈 때 추월했던 분들이 내려갈 때 전부 저를 지나가셨어요. 돌길에선 발 놓을 자리 찾는 데만 한세월입니다.' AS content, 3798 AS delay_minutes, 85 AS views
    UNION ALL SELECT 388 AS race, '청풍호수' AS nickname, '힐하우스 앞 청풍호' AS title, '출발 전에 보이는 물빛이 참 고요해서 마음이 가라앉더라고요. 정작 산에 들어가서는 심장이 아주 요란했습니다.' AS content, 833 AS delay_minutes, 11 AS views
    UNION ALL SELECT 388 AS race, '높이부터' AS nickname, '금수산 첫 원정 후기' AS title, '13킬로 신청하길 잘했어요. 산에서는 거리보다 높이를 먼저 보라는 선배 말이 이제야 이해됩니다.' AS content, 8136 AS delay_minutes, 72 AS views
    UNION ALL SELECT 388 AS race, '커피산행' AS nickname, '제천에서 함께한 산친구' AS title, '뒤에서 스틱 소리 들리면 옆으로 비켜 주다 몇 번 마주친 분과 나중엔 같이 왔어요. 내려와서 시원한 커피도 한 잔 했습니다.' AS content, 3919 AS delay_minutes, 133 AS views
    -- 대회 389 · 후기 7개
    UNION ALL SELECT 389 AS race, '단양마늘' AS nickname, '달빛 아래 엄마랑 5K' AS title, '생태체육공원에서 해 지는 거 보면서 기다렸어요. 걷는 동안 엄마가 어릴 때 살던 단양 얘길 많이 해 주셨습니다.' AS content, 1055 AS delay_minutes, 126 AS views
    UNION ALL SELECT 389 AS race, '별보는토끼' AS nickname, '단양 10km 야간 사진 팁' AS title, '폰 야간모드 켜 놓고 달리는 친구 찍었더니 투명인간이 됐어요. 결국 끝나고 멈춰 서서 달리는 척 다시 찍었습니다.' AS content, 8392 AS delay_minutes, 3 AS views
    UNION ALL SELECT 389 AS race, '마늘한조각' AS nickname, '단양에서 밤에 달린 이유' AS title, '낮에 관광하고 저녁에 5키로라 일정이 딱 맞았어요. 다만 마늘빵은 한 개만 먹고 뛸걸 그랬습니다.' AS content, 11222 AS delay_minutes, 15 AS views
    UNION ALL SELECT 389 AS race, '야간밝기' AS nickname, '달빛레이스와 휴대폰 밝기' AS title, '사진 찍다 화면이 너무 밝아서 깜짝 놀랐어요. 불빛 줄이고 나니 강가 풍경이 다시 눈에 들어왔습니다.' AS content, 7005 AS delay_minutes, 76 AS views
    UNION ALL SELECT 389 AS race, '긴불빛' AS nickname, '단양 야간 10km 최고 구간' AS title, '고개 들었을 때 다 같이 움직이는 불빛이 길게 이어져 있던 순간이요. 그 장면 하나로 먼 길 온 보람 있었습니다.' AS content, 2788 AS delay_minutes, 137 AS views
    UNION ALL SELECT 389 AS race, '세번만더' AS nickname, '생태체육공원 잔디에 앉아' AS title, '끝나고 신발 벗고 앉으니 저녁 바람이 선선했어요. 일행이 일어나자고 세 번 말할 때까지 버텼습니다.' AS content, 9196 AS delay_minutes, 19 AS views
    UNION ALL SELECT 389 AS race, '걸음수왕' AS nickname, '달 보러 갔다가 별까지' AS title, '딸과 천천히 걷다 중간중간 하늘 보면서 별자리 찾았어요. 시계는 안 켰는데 아이가 걸음 수를 기록해 놨네요.' AS content, 4979 AS delay_minutes, 80 AS views
    -- 대회 403 · 후기 3개
    UNION ALL SELECT 403 AS race, '무심천자전거' AS nickname, '오늘은 두 발로 무심천' AS title, '평소에 자전거로 다니는 구간을 10km 뛰어 봤습니다. 어쩐지 자꾸 자전거 속도계 보듯 손목을 보게 되네요.' AS content, 1329 AS delay_minutes, 44 AS views
    UNION ALL SELECT 403 AS race, '청주한씨' AS nickname, '5킬로 뛰고 가족 모임' AS title, '본가 내려가는 김에 신청했는데 식구들이 다 보러 나왔어요. 아버지가 제 기록을 가족 단톡에 저보다 먼저 올리셨습니다.' AS content, 7791 AS delay_minutes, 85 AS views
    UNION ALL SELECT 403 AS race, '어깨내리기' AS nickname, '청주에서 동생한테 배운 것' AS title, '무심천에서 동생이 자꾸 어깨 힘 빼라고 하길래 나중에 사진 보니 진짜 귀에 붙어 있더군요. 인정합니다.' AS content, 762 AS delay_minutes, 141 AS views
) AS r
JOIN marathons m ON m.id = r.race
LEFT JOIN board_posts b ON b.marathon_id = m.id AND b.member_id IS NULL
    AND b.author_name = r.nickname AND b.title = r.title
WHERE b.post_id IS NULL
  AND TIMESTAMPADD(MINUTE, r.delay_minutes, DATE_ADD(m.end_date, INTERVAL 1 DAY)) <= CURRENT_TIMESTAMP;
SET @added_reviews_500 = ROW_COUNT();
COMMIT;

-- ============================================================================
-- STEP 9. 런슐랭 평점 가상 후기 72건 적재 (marathon-review-ratings-test.sql)
-- ============================================================================
DROP TEMPORARY TABLE IF EXISTS rating_pending, rating_targets, rating_samples;
CREATE TEMPORARY TABLE rating_samples (
    series_id VARCHAR(100) NOT NULL,
    seq TINYINT NOT NULL,
    course_type VARCHAR(8) NOT NULL,
    beginner TINYINT NOT NULL,
    personal_best TINYINT NOT NULL,
    scenery TINYINT NOT NULL,
    content VARCHAR(500) NOT NULL,
    tip VARCHAR(150),
    PRIMARY KEY(series_id, seq)
) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

INSERT INTO rating_samples VALUES
('seoul-marathon',1,'FULL',3,5,4,'광화문에서 출발을 기다릴 때가 제일 떨렸어요. 첫 5km를 천천히 뛴 덕에 후반까지 힘이 남았습니다.',NULL),
('seoul-marathon',2,'FULL',4,5,4,'도심 한가운데를 길게 달리는 기분이 특별했어요. 마지막 구간의 응원 덕에 목표 기록에 들어왔습니다.',NULL),
('seoul-marathon',3,'10K',5,4,4,'서울에서 첫 10K를 완주했어요. 출발 직후에는 사람이 많아서 친구와 나란히 뛰기 어려웠습니다.',NULL),
('seoul-marathon',4,'FULL',3,5,5,'시계에 찍힌 거리보다 코스 표지판을 보며 달렸어요. 후반에 조금씩 속도를 올려 개인 기록을 깼습니다.',NULL),
('seoul-marathon',5,'10K',5,4,5,'퇴근길에 보던 거리를 러닝화로 달려 보니 낯설고 좋았어요. 골인 후 일행 찾기가 조금 어려웠습니다.',NULL),
('seoul-marathon',6,'10K',4,5,5,'빌딩 사이로 햇살이 들던 순간을 잊기 어려워요. 큰 대회가 처음이었는데 주변 러너들 덕에 긴장이 풀렸습니다.','일행과 만날 장소를 출구 번호까지 정해 두세요.'),
('daegu',1,'FULL',2,5,3,'대구 시내를 한 바퀴 돌아오는 동안 초반에 낸 속도가 후반에 그대로 부담이 됐어요.',NULL),
('daegu',2,'FULL',3,5,4,'겨울 훈련의 성과를 확인하러 왔습니다. 중간 지점까지 고른 속도를 유지한 게 도움이 됐어요.',NULL),
('daegu',3,'FULL',3,4,4,'혼자 뛰는 시간이 길어질까 걱정했는데 비슷한 페이스의 러너가 많았어요. 마지막 5km는 길게 느껴졌습니다.',NULL),
('daegu',4,'FULL',2,5,4,'풀코스 두 번째 도전이었어요. 대구의 거리 응원이 힘이 됐지만 후반 체력 배분은 만만치 않았습니다.',NULL),
('daegu',5,'FULL',3,5,3,'아침에는 추웠고 달리면서 금방 더워졌어요. 장갑을 챙겨 간 게 좋은 선택이었습니다.',NULL),
('daegu',6,'FULL',4,5,4,'첫 풀코스라 기록보다 완주가 목표였어요. 마지막 모퉁이에서 가족이 이름을 불러 준 순간 울컥했습니다.','출발 대기 때 입을 겉옷과 달릴 때 입을 옷을 따로 준비했어요.'),
('goguryeo',1,'FULL',3,3,3,'뚝섬에서 강을 따라 달리니 시야가 탁 트였어요. 바람이 불 때는 속도를 지키기 어려웠습니다.',NULL),
('goguryeo',2,'HALF',4,4,3,'겨울 내내 연습한 하프 페이스를 확인해 봤어요. 맞바람 구간에서 무리하지 않아 끝까지 잘 뛰었습니다.',NULL),
('goguryeo',3,'10K',5,4,3,'익숙한 한강길이라 첫 대회인데도 마음이 편했어요. 반환 후엔 조금 단조롭게 느껴졌습니다.',NULL),
('goguryeo',4,'HALF',3,3,4,'강바람이 생각보다 매서웠어요. 물가 풍경을 보면서 호흡을 가다듬으니 후반에 여유가 생겼습니다.',NULL),
('goguryeo',5,'FULL',3,4,3,'봄 대회 전 긴 거리 훈련으로 선택했습니다. 혼자 연습할 때보다 일정한 리듬을 찾기 쉬웠어요.',NULL),
('goguryeo',6,'10K',4,4,4,'평소 산책하던 뚝섬에서 번호표를 달고 뛰니 느낌이 달랐어요. 강 너머 풍경이 시원했습니다.','바람이 강하면 시계 속도보다 호흡에 맞춰 달리는 편이 편했어요.'),
('jeju-mbc-peace',1,'HALF',4,3,5,'한림에서 아침을 시작하니 여행 온 기분이 났어요. 바람이 불어 기록 욕심은 내려놓았습니다.',NULL),
('jeju-mbc-peace',2,'10K',5,3,5,'친구와 여행 일정에 맞춰 참가했어요. 천천히 달리다 보니 제주 풍경을 눈에 오래 담을 수 있었습니다.',NULL),
('jeju-mbc-peace',3,'HALF',3,2,5,'하프 후반에 바람이 세져서 힘들었지만 탁 트인 풍경 덕에 기분은 좋았어요.',NULL),
('jeju-mbc-peace',4,'10K',4,4,5,'한림 쪽에 숙소를 잡아서 이동이 편했어요. 처음 뛰어 본 제주 대회인데 다음에도 오고 싶습니다.',NULL),
('jeju-mbc-peace',5,'HALF',4,3,5,'반환점을 지나니 다리보다 바람과 싸우는 느낌이었어요. 기록보다는 풍경이 기억에 남습니다.',NULL),
('jeju-mbc-peace',6,'10K',5,4,5,'제주의 아침 공기가 정말 좋았어요. 결승선에서 친구와 함께 찍은 사진이 이번 여행의 베스트 컷입니다.','한림까지 이동 시간을 미리 확인하고 출발 전 여유를 두세요.'),
('hapcheon-cherry-blossom',1,'FULL',3,3,5,'합천에서 긴 거리를 뛰며 봄을 제대로 느꼈어요. 후반에 다리가 무거워져 쉬엄쉬엄 들어왔습니다.',NULL),
('hapcheon-cherry-blossom',2,'HALF',4,4,5,'꽃길을 따라 달리다 보니 하프 중간 지점이 금방 왔어요. 사진을 찍느라 기록은 조금 놓쳤습니다.',NULL),
('hapcheon-cherry-blossom',3,'5K',5,5,5,'부모님과 천천히 완주했어요. 꽃을 보면서 걷고 뛰니 처음 참가한 가족들도 즐거워했습니다.',NULL),
('hapcheon-cherry-blossom',4,'10K',5,4,5,'합천의 봄 풍경이 좋아서 대회 내내 기분 좋게 달렸어요. 출발할 때만 살짝 붐볐습니다.',NULL),
('hapcheon-cherry-blossom',5,'HALF',4,4,5,'하프 첫 도전이었는데 옆에서 응원해 주는 분들 덕에 끝까지 걸음을 이어 갔어요.',NULL),
('hapcheon-cherry-blossom',6,'10K',5,4,5,'벚꽃 사이로 앞선 러너들이 보이는 장면이 예뻤습니다. 다음엔 조금 더 여유 있게 달리고 싶어요.','사진은 뒤따르는 러너를 확인하고 코스 밖에서 찍었어요.'),
('goyang-half',1,'HALF',4,5,4,'고양종합운동장 근처에서 몸을 풀고 출발했어요. 전반을 아껴 뛰니 후반이 한결 편했습니다.',NULL),
('goyang-half',2,'HALF',4,5,3,'첫 하프 2시간 이내 완주를 해냈어요. 중간중간 페이스를 확인하기 좋았습니다.',NULL),
('goyang-half',3,'HALF',3,5,4,'출발 직후 앞사람을 추월하려다 체력을 썼어요. 다음엔 처음부터 제 속도를 지키려고요.',NULL),
('goyang-half',4,'HALF',4,5,4,'서로 다른 속도로 뛰던 동료들과 운동장 근처에서 다시 만났어요. 기록 측정용 대회로 만족했습니다.',NULL),
('goyang-half',5,'HALF',5,5,4,'첫 하프라 걱정했는데 같은 목표를 가진 러너들과 자연스럽게 무리가 만들어졌어요.',NULL),
('goyang-half',6,'HALF',4,5,4,'마지막 3km에서 속도를 조금 올렸어요. 고양에서 겨울 훈련의 결실을 봐서 뿌듯합니다.','첫 2km는 목표보다 느리게 시작하고 이후에 리듬을 찾았어요.'),
('icheon-ceramic',1,'5K',5,4,3,'이천에서 아이와 첫 대회에 나왔어요. 짧은 거리라 중간에 걸어도 부담이 없었습니다.',NULL),
('icheon-ceramic',2,'HALF',4,3,4,'반환점을 돌고 나서부터 다리가 무거워졌어요. 끝나고 이천 구경까지 하니 알찬 하루였습니다.',NULL),
('icheon-ceramic',3,'5K',5,4,4,'가족끼리 같은 색 옷을 입고 달렸어요. 골인 후 서로 찾기 편해서 좋았습니다.',NULL),
('icheon-ceramic',4,'HALF',3,4,4,'하프 기록을 노리고 왔는데 초반에 오버페이스를 했어요. 다음에는 더 고르게 달려 보려고요.',NULL),
('icheon-ceramic',5,'5K',5,5,4,'운동장에 모인 사람들을 보니 축제에 온 느낌이었어요. 첫 완주 메달을 받아 기쁩니다.',NULL),
('icheon-ceramic',6,'HALF',4,4,4,'대회 후 도자기를 보러 갈 계획이라 힘을 조금 남겼어요. 달리기와 나들이를 함께 즐겼습니다.','이천 구경까지 할 계획이면 갈아입을 옷을 챙겨 두세요.'),
('yeonggwang',1,'HALF',3,3,4,'영광스포티움에 도착하니 아침 바람이 차가웠어요. 하프 후반에는 체력을 아껴 둔 게 도움이 됐습니다.',NULL),
('yeonggwang',2,'10K',4,4,4,'영광에서 처음 뛰어 봤어요. 한적한 구간에서는 발소리와 호흡에만 집중할 수 있었습니다.',NULL),
('yeonggwang',3,'5K',5,3,4,'동네 친구와 첫 대회에 도전했어요. 기록보다 같이 웃으며 들어온 순간이 좋았습니다.',NULL),
('yeonggwang',4,'HALF',3,2,4,'앞선 러너를 따라가다 후반에 많이 지쳤어요. 다음에는 반환 전까지 여유를 두려고 합니다.',NULL),
('yeonggwang',5,'5K',5,4,4,'짧게 뛰고 영광에서 점심을 먹었어요. 처음 참가하는 사람도 즐길 수 있는 거리였습니다.',NULL),
('yeonggwang',6,'10K',4,3,4,'바람에 모자가 날아갈 뻔했지만 시원한 풍경이 기억에 남아요. 골인 후 일행과 만나기도 편했습니다.','모자 끈을 미리 조이고 대기할 때 입을 바람막이를 준비했어요.'),
('jecheon',1,'5K',3,2,5,'겨울 의림지를 보며 뛰는 경험이 색달랐어요. 출발을 기다리는 시간이 가장 길게 느껴졌습니다.',NULL),
('jecheon',2,'10K',2,3,4,'제천의 찬 공기 때문에 초반에는 몸이 잘 풀리지 않았어요. 기록보다는 완주에 집중했습니다.',NULL),
('jecheon',3,'5K',4,3,5,'친구와 함께 웃으며 출발했어요. 겨울 풍경에 눈길이 가서 천천히 달렸습니다.',NULL),
('jecheon',4,'10K',2,3,5,'여름 대회와는 완전히 다른 느낌이었어요. 끝나고 따뜻한 옷으로 바로 갈아입으니 한결 나았습니다.',NULL),
('jecheon',5,'5K',4,2,5,'짧은 거리로 선택하길 잘했어요. 의림지 주변의 겨울 풍경이 정말 멋졌습니다.',NULL),
('jecheon',6,'10K',3,3,5,'얼굴에 닿는 찬 바람과 의림지 풍경이 오래 기억에 남을 것 같아요. 완주 후 따뜻한 차가 반가웠습니다.','완주 직후 꺼내기 쉽게 가방 맨 위에 겉옷을 넣어 두세요.'),
('gyeongju-cherry',1,'HALF',4,3,5,'보문호를 따라 달리며 경주의 봄을 만끽했어요. 하프 후반에는 생각보다 힘이 들었습니다.',NULL),
('gyeongju-cherry',2,'5K',5,3,5,'처음으로 부모님과 나란히 대회에 참가했어요. 꽃 구경하며 걷다 뛰다 하니 금세 도착했어요.',NULL),
('gyeongju-cherry',3,'10K',4,4,5,'경주 벚꽃을 보며 달리느라 시계를 거의 못 봤어요. 마지막에만 조금 속도를 올렸습니다.',NULL),
('gyeongju-cherry',4,'5K',5,4,5,'짧은 코스도 사진 찍고 싶은 구간이 많았어요. 친구와 함께 온 보람이 있었습니다.',NULL),
('gyeongju-cherry',5,'HALF',3,4,5,'하프 반환 이후에는 미리 힘을 아껴 둘 걸 싶었어요. 보문호 풍경이 위로가 됐습니다.',NULL),
('gyeongju-cherry',6,'10K',5,4,5,'보문호를 따라 꽃잎이 날리는 구간에서 잠깐 멈춰 사진을 찍었어요. 내년에도 같은 길을 뛰고 싶습니다.','호수로 돌아오는 마지막 구간에 쓸 힘을 남겨두세요.'),
('ban-ki-moon',1,'FULL',3,4,3,'음성에서 첫 풀코스에 도전했어요. 긴 거리라 후반에 집중력이 떨어졌지만 응원 덕에 완주했습니다.',NULL),
('ban-ki-moon',2,'HALF',4,4,4,'하프 훈련 때 정한 속도를 지키며 달렸어요. 주변이 한적해서 페이스에 집중하기 좋았습니다.',NULL),
('ban-ki-moon',3,'10K',5,4,4,'동료들과 함께 음성까지 내려왔습니다. 짧은 여행과 첫 대회를 한 번에 즐겼어요.',NULL),
('ban-ki-moon',4,'FULL',3,5,3,'초반에는 여유 있게, 후반에는 조금씩 빠르게 달려 목표를 이뤘어요. 긴 거리 훈련이 빛을 봤습니다.',NULL),
('ban-ki-moon',5,'HALF',4,4,4,'하프 마지막에 만난 응원 덕에 지친 다리에 다시 힘이 들어갔어요.',NULL),
('ban-ki-moon',6,'10K',5,5,4,'첫 10K에서 예상보다 좋은 기록이 나왔습니다. 음성의 조용한 길을 달릴 때 마음이 편안했어요.','출발 전에 모일 장소를 정해 두면 단체 사진 찍을 때 편해요.'),
('muan-sunset',1,'5K',5,3,5,'무안 바닷가에서 가족과 걷고 뛰었어요. 바다를 배경으로 사진을 남겨서 좋았습니다.',NULL),
('muan-sunset',2,'10K',3,3,5,'해안길에서 맞바람이 불 때 속도가 떨어졌어요. 기록을 내려놓으니 바다가 눈에 들어왔습니다.',NULL),
('muan-sunset',3,'5K',5,4,5,'러닝을 시작한 지 한 달 만에 참가했어요. 짧은 거리와 탁 트인 풍경 덕에 완주했습니다.',NULL),
('muan-sunset',4,'10K',4,3,5,'무안의 해안 풍경이 달릴 때마다 달라 보였어요. 중간에 잠깐 멈춰 바다를 보고 갔습니다.',NULL),
('muan-sunset',5,'5K',5,4,5,'친구와 함께 걷다가 마지막에만 달렸어요. 노을길에서 찍은 사진이 제일 마음에 듭니다.',NULL),
('muan-sunset',6,'10K',4,4,5,'짝꿍과 발을 맞춰 해안길을 달렸어요. 바다 위로 빛이 반짝이는 순간만큼은 기록을 잊었습니다.','바닷바람이 불어도 벗겨지지 않는 모자가 편했어요.');

CREATE TEMPORARY TABLE rating_targets AS
SELECT s.*, m.id AS marathon_id, n.id AS next_id, m.region,
       CONCAT('[테스트] ', ELT(s.seq,'새벽발걸음','페이스노트','달리는봄','한걸음더','주말러너','길따라')) AS author_name,
       CONCAT('[가상 후기] ', ms.name, ' · ', s.course_type, ' · ',
              ELT(s.seq,'출발선에서 느낀 점','목표 기록에 도전한 날','처음 달려 본 코스','반환점 이후의 이야기','완주하고 남은 기억','다음 러너에게 남기는 팁')) AS title,
       TIMESTAMPADD(HOUR, 12 + s.seq * 7, TIMESTAMP(COALESCE(m.end_date, m.start_date))) AS written_at
FROM rating_samples s
LEFT JOIN marathon_series ms ON ms.series_id = s.series_id
LEFT JOIN marathon_editions e ON e.series_id = s.series_id AND e.edition_year = 2026
LEFT JOIN marathons m ON m.id = e.marathon_id AND YEAR(m.start_date) = 2026
LEFT JOIN marathon_editions f ON f.series_id = s.series_id AND f.edition_year = 2027
LEFT JOIN marathons n ON n.id = f.marathon_id AND (YEAR(n.start_date) = 2027 OR n.start_date IS NULL);

SET @rating_pairs = (SELECT COUNT(DISTINCT series_id) FROM rating_targets
                     WHERE marathon_id IS NOT NULL AND next_id IS NOT NULL);

START TRANSACTION;
CREATE TEMPORARY TABLE rating_pending AS
SELECT t.* FROM rating_targets t
WHERE @rating_pairs = 12 AND NOT EXISTS (
    SELECT 1 FROM board_posts p
    WHERE p.marathon_id = t.marathon_id AND p.member_id IS NULL
      AND p.author_name = t.author_name AND p.title = t.title
);

INSERT INTO board_posts (member_id, marathon_id, author_name, region, title, content, created_at, updated_at)
SELECT NULL, marathon_id, author_name, region, title, content, written_at, written_at
FROM rating_pending ORDER BY marathon_id, seq;
SET @added_rated_posts = ROW_COUNT();

INSERT INTO marathon_review_ratings (post_id, course_type, beginner, personal_best, scenery, tip)
SELECT p.post_id, t.course_type, t.beginner, t.personal_best, t.scenery, t.tip
FROM rating_pending t
JOIN board_posts p
  ON p.marathon_id = t.marathon_id AND p.member_id IS NULL
 AND p.author_name = t.author_name AND p.title = t.title
 AND p.content = t.content AND p.created_at = t.written_at
LEFT JOIN marathon_review_ratings r ON r.post_id = p.post_id
WHERE r.post_id IS NULL;
SET @added_ratings = ROW_COUNT();
COMMIT;

DROP TEMPORARY TABLE rating_pending, rating_targets, rating_samples;

-- ============================================================================
-- STEP 10. 세션 복구 및 통합 적재 결과 검증 (marathon-history-check.sql 포함)
-- ============================================================================
SET SESSION sql_mode = @demo_old_sql_mode;
SET SESSION sql_safe_updates = @demo_old_safe_updates;

-- 1) 이번 실행의 단계별 적재 결과 요약
SELECT
    IF(@ok_280, 'OK', 'CONFLICT') AS step3_280_status,
    @added_races_280 AS added_races_280,
    @added_courses_718 AS added_courses_718,
    @fixed_gyeongju_date AS step4_fixed_gyeongju,
    IF(@ok_2027, 'OK', 'CONFLICT') AS step5_2027_status,
    @added_races_2027 AS added_races_2027,
    @added_courses_2027 AS added_courses_2027,
    IF(@history_ready, 'OK', 'LOAD_BASE_FIRST') AS step6_history_status,
    @added_history_races AS added_history_races,
    @added_series AS step7_added_series,
    @added_editions AS step7_added_editions,
    @added_reviews_500 AS step8_added_reviews_500,
    IF(@rating_pairs = 12, 'OK', 'CHECK_SERIES') AS step9_ratings_status,
    @added_rated_posts AS added_rated_posts,
    @added_ratings AS added_ratings;

-- 2) 전체 DB 적재 현황 (신규 DB 기준: races=321, courses=784, paired_series=12, editions=28, four_year_series=2)
SELECT
    (SELECT COUNT(*) FROM marathons) AS total_marathons,
    (SELECT COUNT(*) FROM marathon_courses) AS total_courses,
    COALESCE(SUM(paired), 0) AS paired_series,
    COALESCE(SUM(editions), 0) AS total_editions,
    COALESCE(SUM(four_years), 0) AS four_year_series,
    (SELECT COUNT(*) FROM board_posts) AS total_board_posts,
    (SELECT COUNT(*) FROM marathon_review_ratings) AS total_review_ratings
FROM (
    SELECT series_id, COUNT(*) AS editions,
           COUNT(DISTINCT CASE WHEN edition_year IN (2026, 2027) THEN edition_year END) = 2 AS paired,
           COUNT(DISTINCT CASE WHEN edition_year BETWEEN 2024 AND 2027 THEN edition_year END) = 4 AS four_years
    FROM marathon_editions
    GROUP BY series_id
) coverage;

-- 3) 시리즈-에디션 정합성 검증 (정상 시 0건 반환)
SELECT e.series_id, e.edition_year, m.external_id, m.start_date
FROM marathon_editions e
LEFT JOIN marathons m ON m.id = e.marathon_id
WHERE m.id IS NULL
   OR YEAR(m.start_date) <> e.edition_year
   OR (m.start_date IS NULL AND NOT (m.external_id <=> '2027-goyang-half' AND e.edition_year = 2027));
