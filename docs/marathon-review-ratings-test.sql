-- MySQL 8 / 런슐랭 개발용 가상 후기 72건. 실제 대회나 참가자에 대한 사실 자료가 아닙니다.
-- schema.sql 및 marathon-series.sql 반영 후 개발 DB에서 파일 전체를 실행하세요.
-- 대회당 6건, 마지막 후기에는 참가 팁 포함. 코스는 화면 확인용 가상 값입니다.
-- 동일한 테스트 작성자와 제목이 이미 있는 경우 그 글과 평점은 변경하지 않습니다.
USE ssafy_gear;
SET NAMES utf8mb4 COLLATE utf8mb4_unicode_ci;
DROP TEMPORARY TABLE IF EXISTS rating_samples, rating_targets, rating_pending;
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

SET @pairs = (SELECT COUNT(DISTINCT series_id) FROM rating_targets
              WHERE marathon_id IS NOT NULL AND next_id IS NOT NULL);
SELECT DISTINCT series_id, marathon_id AS id_2026, next_id AS id_2027, 'CHECK_SERIES' AS issue
FROM rating_targets WHERE marathon_id IS NULL OR next_id IS NULL;

START TRANSACTION;
CREATE TEMPORARY TABLE rating_pending AS
SELECT t.* FROM rating_targets t
WHERE @pairs = 12 AND NOT EXISTS (
    SELECT 1 FROM board_posts p
    WHERE p.marathon_id = t.marathon_id AND p.member_id IS NULL
      AND p.author_name = t.author_name AND p.title = t.title
);

INSERT INTO board_posts (member_id, marathon_id, author_name, region, title, content, created_at, updated_at)
SELECT NULL, marathon_id, author_name, region, title, content, written_at, written_at
FROM rating_pending ORDER BY marathon_id, seq;
SET @new_posts = ROW_COUNT();

INSERT INTO marathon_review_ratings (post_id, course_type, beginner, personal_best, scenery, tip)
SELECT p.post_id, t.course_type, t.beginner, t.personal_best, t.scenery, t.tip
FROM rating_pending t JOIN board_posts p
  ON p.marathon_id = t.marathon_id AND p.member_id IS NULL
 AND p.author_name = t.author_name AND p.title = t.title
 AND p.content = t.content AND p.created_at = t.written_at;
SET @new_ratings = ROW_COUNT();
COMMIT;

-- 첫 실행 72 / 72, 재실행 0 / 0. 각 대회 rated_reviews = 6 확인.
SELECT IF(@pairs = 12, 'OK', 'CHECK_SERIES') AS import_status, @pairs AS paired_series,
       @new_posts AS added_posts, @new_ratings AS added_ratings;
SELECT t.series_id, t.marathon_id AS id_2026, t.next_id AS id_2027,
       COUNT(r.post_id) AS rated_reviews, ROUND(AVG(r.beginner),1) AS beginner,
       ROUND(AVG(r.personal_best),1) AS personal_best, ROUND(AVG(r.scenery),1) AS scenery,
       ROUND(AVG(r.beginner + r.personal_best + r.scenery) / 3, 2) AS overall
FROM rating_targets t
LEFT JOIN board_posts p ON p.marathon_id = t.marathon_id AND p.member_id IS NULL
    AND p.author_name = t.author_name AND p.title = t.title
LEFT JOIN marathon_review_ratings r ON r.post_id = p.post_id
GROUP BY t.series_id, t.marathon_id, t.next_id
ORDER BY overall DESC, t.series_id;
DROP TEMPORARY TABLE rating_pending, rating_targets, rating_samples;
