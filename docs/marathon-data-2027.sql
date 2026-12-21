-- MySQL 8 | 2027 국내 대회 추가분 26개, 종목 66개 | 2026-12-21 기준
-- schema.sql 적용 후 실행. 기존 527 서울마라톤 제외. 기존 데이터 변경 없음.
-- 532는 한국거래소 입찰공고의 행사일. 533은 종목별 접수 시작일이 달라 공통 일자 없음.
-- 536은 러너블 출전권 공지로 개최 연도만 확인. 미확인 종목은 행 생략.
SET NAMES utf8mb4;
SET @fixture_old_mode = @@SESSION.sql_mode;
SET SESSION sql_mode = 'STRICT_TRANS_TABLES,NO_AUTO_VALUE_ON_ZERO';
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
(552,'2027-sawe-festival','2027-sawe-festival','사바스티안 사웨 2026 월드 레코드 국제 마라톤 축제',NULL,'마라톤',NULL,'https://mara1080.com/event/ccf77de8-1b14-4170-afcb-c2eeaee1a78d','2027-05-15',NULL,NULL,NULL,NULL,NULL,'충남','금산세계인삼엑스포광장',NULL,NULL,NULL,'{\"memo\":null,\"park\":null,\"hosts\":{\"blog\":null,\"email\":null,\"phone\":null,\"manager\":null,\"sponsor\":null,\"instagram\":null,\"organizer\":null},\"country\":\"KR\",\"program\":null,\"schedule\":null,\"souvenir\":null,\"registrationSite\":\"https://mara1080.com/event/ccf77de8-1b14-4170-afcb-c2eeaee1a78d\",\"registrationStatus\":null,\"registrationEndTime\":null,\"registrationStartTime\":null}'),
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
SELECT COUNT(*) INTO @fixture_race_conflicts
FROM fixture_races_2027 f JOIN marathons m
  ON m.id = f.id OR m.external_id = f.external_id OR m.slug = f.slug
WHERE m.id <> f.id OR m.external_id <> f.external_id OR m.slug <> f.slug;

SELECT COUNT(*) INTO @fixture_course_conflicts
FROM fixture_courses_2027 f JOIN marathon_courses c ON c.id = f.id
WHERE NOT (c.marathon_id <=> f.marathon_id) OR NOT (c.raw_name <=> f.raw_name)
   OR NOT (c.course_type <=> f.course_type);

SET @fixture_ok = @fixture_race_conflicts = 0 AND @fixture_course_conflicts = 0
    AND (SELECT COUNT(*) FROM fixture_races_2027) = 26
    AND (SELECT COUNT(*) FROM fixture_courses_2027) = 66;

-- 이미 등록된 ID는 삽입 대상에서 제외한다.

INSERT INTO marathons (`id`, `external_id`, `slug`, `name`, `description`, `type`, `scale`, `official_site`, `start_date`, `end_date`, `start_time`, `end_time`, `reg_start_date`, `reg_end_date`, `region`, `venue`, `address`, `latitude`, `longitude`, `extra_info`)
SELECT f.`id`, f.`external_id`, f.`slug`, f.`name`, f.`description`, f.`type`, f.`scale`, f.`official_site`, f.`start_date`, f.`end_date`, f.`start_time`, f.`end_time`, f.`reg_start_date`, f.`reg_end_date`, f.`region`, f.`venue`, f.`address`, f.`latitude`, f.`longitude`, f.`extra_info`
FROM fixture_races_2027 f
LEFT JOIN marathons m ON m.id = f.id
WHERE @fixture_ok AND m.id IS NULL;
SET @fixture_added_races = ROW_COUNT();

INSERT INTO marathon_courses (`id`, `marathon_id`, `raw_name`, `course_type`, `price`)
SELECT f.`id`, f.`marathon_id`, f.`raw_name`, f.`course_type`, f.`price`
FROM fixture_courses_2027 f
LEFT JOIN marathon_courses c ON c.id = f.id
WHERE @fixture_ok AND c.id IS NULL;
SET @fixture_added_courses = ROW_COUNT();
COMMIT;

DROP TEMPORARY TABLE fixture_courses_2027, fixture_races_2027;
SET SESSION sql_mode = @fixture_old_mode;
SELECT IF(@fixture_ok, 'OK', 'CONFLICT') AS import_status,
       @fixture_added_races AS added_marathons, @fixture_added_courses AS added_courses,
       @fixture_race_conflicts AS race_conflicts, @fixture_course_conflicts AS course_conflicts;
