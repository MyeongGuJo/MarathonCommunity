-- Fresh development fixtures: 321 races, 12 paired series, 28 editions, 2 four-year series.
SELECT (SELECT COUNT(*) FROM marathons) AS races,
       SUM(paired) AS paired_series, SUM(editions) AS editions, SUM(four_years) AS four_year_series
FROM (
    SELECT series_id, COUNT(*) AS editions,
           COUNT(DISTINCT CASE WHEN edition_year IN (2026,2027) THEN edition_year END)=2 AS paired,
           COUNT(DISTINCT CASE WHEN edition_year BETWEEN 2024 AND 2027 THEN edition_year END)=4 AS four_years
    FROM marathon_editions GROUP BY series_id
) coverage;

-- Expected zero rows.
SELECT e.series_id, e.edition_year, m.external_id, m.start_date
FROM marathon_editions e LEFT JOIN marathons m ON m.id=e.marathon_id
WHERE m.id IS NULL OR YEAR(m.start_date) <> e.edition_year
   OR (m.start_date IS NULL AND NOT (m.external_id <=> '2027-goyang-half' AND e.edition_year=2027));
