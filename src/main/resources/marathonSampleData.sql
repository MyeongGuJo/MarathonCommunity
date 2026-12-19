SET NAMES utf8mb4;
-- 트랜잭션 시작 (데이터 정합성 보장)
START TRANSACTION;

-- =================================================================
-- 1. 2026 서울 라이프 마라톤 (seoul-life-marathon-2026)
-- =================================================================
INSERT INTO marathons (
    external_id, slug, name, description, type, scale, official_site,
    start_date, end_date, start_time, end_time,
    reg_start_date, reg_end_date,
    region, venue, address, latitude, longitude,
    extra_info
) VALUES (
    'seoul-life-marathon-2026',
    'seoul-life-marathon-2026',
    '2026 서울 라이프 마라톤',
    '하남 미사경정공원에서 열리는 러닝 이벤트로, 10K와 5K 코스로 구성되어 다양한 참가자가 함께 즐길 수 있는 마라톤입니다. 그룹별 출발 방식으로 운영되며 기록 측정이 제공됩니다.',
    '마라톤',
    NULL,
    'https://lifemarathon.co.kr/',
    '2026-05-02', '2026-05-02', NULL, NULL,
    NULL, NULL,
    '경기', '하남 미사경정공원', NULL, 37.5615480, 127.2060260,
    JSON_OBJECT(
        'park', NULL,
        'souvenir', '기념티셔츠, 배번호표(기록칩 포함), 음료 및 간식',
        'program', NULL,
        'memo', NULL,
        'hosts', JSON_OBJECT(
            'organizer', '1986프로덕션',
            'manager', '1986프로덕션, 푸욱',
            'sponsor', NULL,
            'phone', NULL,
            'email', '1986@1986.co.kr',
            'instagram', NULL
        )
    )
);

SET @marathon_id = LAST_INSERT_ID();

INSERT INTO marathon_courses (marathon_id, raw_name, course_type, price) VALUES
(@marathon_id, '5KM', '5K', 49000),
(@marathon_id, '10KM', '10K', 55000);


-- =================================================================
-- 2. 2026 JUST RUN10 남양주 (just-run10-namyangju-2026)
-- =================================================================
INSERT INTO marathons (
    external_id, slug, name, description, type, scale, official_site,
    start_date, end_date, start_time, end_time,
    reg_start_date, reg_end_date,
    region, venue, address, latitude, longitude,
    extra_info
) VALUES (
    'just-run10-namyangju-2026',
    'just-run10-namyangju-2026',
    '2026 JUST RUN10 남양주',
    '남양주에서 펼쳐지는 JUST RUN10 시리즈 러닝 대회로, 10km 중심의 기록형 레이스를 즐길 수 있는 이벤트입니다. 도심과 자연이 어우러진 코스를 따라 빠르고 쾌적하게 달릴 수 있으며, 기록 도전과 러닝의 재미를 동시에 느낄 수 있는 스피드형 마라톤입니다.',
    '마라톤',
    NULL,
    'https://runten.co.kr/competitions/d452648b-848e-4198-83b4-464b9dce838f',
    '2026-05-02', '2026-05-02', NULL, NULL,
    NULL, NULL,
    '경기', '도농체육공원', NULL, 37.6096200, 127.1485880,
    JSON_OBJECT(
        'park', NULL,
        'souvenir', '완주메달, 티셔츠, 배번호, 기록칩, 간식',
        'program', NULL,
        'memo', NULL,
        'hosts', JSON_OBJECT(
            'organizer', '러닝브레이커',
            'manager', '러닝브레이커',
            'sponsor', NULL,
            'phone', '042-710-2058',
            'email', 'runningbreaker@naver.com',
            'instagram', NULL
        )
    )
);

SET @marathon_id = LAST_INSERT_ID();

INSERT INTO marathon_courses (marathon_id, raw_name, course_type, price) VALUES
(@marathon_id, '5KM', '5K', 45000),
(@marathon_id, '10KM', '10K', 50000);


-- =================================================================
-- 3. 2026 화성 효 마라톤 대회 (2026-hwaseong-hyo-marathon)
-- =================================================================
INSERT INTO marathons (
    external_id, slug, name, description, type, scale, official_site,
    start_date, end_date, start_time, end_time,
    reg_start_date, reg_end_date,
    region, venue, address, latitude, longitude,
    extra_info
) VALUES (
    '2026-hwaseong-hyo-marathon',
    '2026-hwaseong-hyo-marathon',
    '2026 화성 효 마라톤 대회',
    '가정의 달을 맞아 효(孝)의 의미를 되새기며 함께 달리는 화성 대표 마라톤 대회로, 화성종합경기타운 일원에서 펼쳐집니다. 가족·연인·친구와 함께 참여할 수 있는 다양한 코스가 마련되어 있으며, 따뜻한 분위기 속에서 건강과 나눔의 가치를 동시에 느낄 수 있는 지역 대표 러닝 이벤트입니다.',
    '마라톤',
    10000,
    'https://hscity-marathon.com',
    '2026-05-05', '2026-05-05', NULL, NULL,
    NULL, NULL,
    '경기', '화성종합경기타운', NULL, 37.1375280, 126.9247270,
    JSON_OBJECT(
        'park', NULL,
        'souvenir', '완주 기념 메달, 기능성 상하의 세트, 배번호, 온라인 기록증, 완주 간식',
        'program', NULL,
        'memo', NULL,
        'hosts', JSON_OBJECT(
            'organizer', '경인일보',
            'manager', '화성시체육회',
            'sponsor', NULL,
            'phone', '1600-3962',
            'email', 'road42195@naver.com',
            'instagram', NULL
        )
    )
);

SET @marathon_id = LAST_INSERT_ID();

INSERT INTO marathon_courses (marathon_id, raw_name, course_type, price) VALUES
(@marathon_id, '10km', '10K', 40000),
(@marathon_id, 'HALF', 'HALF', 40000),
(@marathon_id, '5km 커플런', '5K', 30000),
(@marathon_id, '5km 가족런(2인)', '5K', 30000),
(@marathon_id, '5km 가족런(3인)', '5K', 40000),
(@marathon_id, '5km 가족런(6인)', '5K', 40000),
(@marathon_id, '5km 건강달리기', '5K', 25000);

COMMIT;