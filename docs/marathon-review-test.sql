-- 로컬 Swagger 테스트용 가상 후기. 회원 계정과 연결하지 않는다.
SET NAMES utf8mb4;
START TRANSACTION;
INSERT INTO board_posts (member_id, marathon_id, author_name, region, title, content)
SELECT NULL, m.id, CONCAT('테스트러너', r.seq), m.region,
       CONCAT('[AI리뷰테스트] ', r.title), r.content
FROM (
    SELECT 248 AS race, '01' AS seq, '벚꽃길 완주' AS title, '벚꽃 터널을 달리는 구간이 정말 예뻤어요. 사진을 찍느라 기록은 조금 늦어졌네요.' AS content
    UNION ALL SELECT 248, '02', '급수대 대기', '중간 급수대에서 물을 받으려고 한참 기다렸습니다. 테이블을 더 늘려 주세요.'
    UNION ALL SELECT 248, '03', '첫 대회 후기', '첫 참가라 긴장했는데 자원봉사자분들이 출발 위치를 친절하게 알려주셨어요.'
    UNION ALL SELECT 248, '04', '주차장 진입', '주차장 입구가 막혀서 준비 운동할 시간이 부족했습니다. 다음엔 버스를 타려고요.'
    UNION ALL SELECT 248, '05', '코스와 급수', '꽃길 풍경은 최고였지만 후반 급수대에 종이컵이 부족해서 아쉬웠어요.'
    UNION ALL SELECT 248, '06', '반환점 안내', '반환점 표지판이 멀리서도 잘 보여 페이스를 유지하기 쉬웠습니다.'
    UNION ALL SELECT 248, '07', '응원 덕분에 완주', '마지막 오르막이 힘들었는데 봉사자들의 응원 덕분에 끝까지 뛰었어요.'
    UNION ALL SELECT 248, '08', '짐 찾는 줄', '완주 후 물품 보관소에서 짐을 찾는 데 30분 넘게 걸렸습니다.'
    UNION ALL SELECT 248, '09', '가족과 참가', '가족과 벚꽃을 보며 달리기 좋았어요. 다만 주차 자리를 찾기가 어려웠어요.'
    UNION ALL SELECT 248, '10', '안내가 친절해요', '갈림길마다 진행 요원이 방향을 알려 줘서 길을 헤매지 않았어요.'
    UNION ALL SELECT 248, '11', '후반 물 부족', '뒤쪽 그룹으로 출발했는데 마지막 급수대에서 물이 떨어졌어요.'
    UNION ALL SELECT 248, '12', '봄에 또 오고 싶은 코스', '벚꽃 핀 길이 오래 기억에 남을 것 같아요. 내년에도 참가하고 싶습니다.'
    UNION ALL SELECT 249, '13', '수월한 출발', '출발 그룹이 잘 나뉘어 혼잡하지 않았고 첫 구간부터 편하게 달렸어요.'
    UNION ALL SELECT 249, '14', '충분했던 급수', '급수대마다 물과 이온음료가 넉넉했고 봉사자분들이 친절했습니다.'
    UNION ALL SELECT 249, '15', '빠른 물품 수령', '완주 직후 기다리지 않고 짐을 찾았어요. 안내도 명확했습니다.'
) AS r
JOIN marathons m ON m.id = r.race
WHERE NOT EXISTS (
    SELECT 1 FROM board_posts b
    WHERE b.marathon_id = m.id AND b.member_id IS NULL
      AND b.author_name = CONCAT('테스트러너', r.seq)
      AND b.title = CONCAT('[AI리뷰테스트] ', r.title)
);
COMMIT;
