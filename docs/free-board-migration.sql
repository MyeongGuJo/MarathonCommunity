-- 자유게시판 분리 적용 전 운영/개발 DB 백업 권장
USE ssafy_gear;

-- 마라톤 미연결 게시글은 자유게시판으로 분류되므로 지역을 NULL 허용으로 변경
ALTER TABLE board_posts
    MODIFY COLUMN region VARCHAR(20) NULL;

-- 기존 마라톤 미연결 게시글을 자유게시판 데이터 규칙에 맞게 정리
UPDATE board_posts
SET region = NULL
WHERE marathon_id IS NULL
  AND region IS NOT NULL;
