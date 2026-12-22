-- 기존 개발 데이터의 제33회 경주벚꽃마라톤 일시만 교정한다.
-- https://www.kbsm.net/news/view.php?idx=514051
UPDATE marathons SET start_date='2026-04-04', end_date='2026-04-04', start_time='08:00:00'
WHERE external_id='gyeongju-cherry-marathon-2026' AND slug='gyeongju-cherry-marathon-2026'
  AND start_date='2026-04-02' AND end_date='2026-04-02' AND start_time='20:00:00';
