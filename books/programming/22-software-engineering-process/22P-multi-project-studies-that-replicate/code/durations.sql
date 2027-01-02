.bail on
CREATE TABLE intervals(
  project TEXT NOT NULL, number INTEGER NOT NULL, opened_utc INTEGER NOT NULL,
  first_review_utc INTEGER NOT NULL, PRIMARY KEY(project, number),
  CHECK(opened_utc >= 0 AND first_review_utc >= opened_utc)
) STRICT;
.import --csv --skip 1 data/interval-input.csv intervals
.mode csv
.headers on
WITH RECURSIVE pieces(project, number, cursor, stop, endpoint) AS (
  SELECT project, number, opened_utc,
         min(first_review_utc, (opened_utc / 86400 + 1) * 86400), first_review_utc
  FROM intervals
  UNION ALL
  SELECT project, number, stop,
         min(endpoint, (stop / 86400 + 1) * 86400), endpoint
  FROM pieces WHERE stop < endpoint
)
SELECT i.project, i.number, i.first_review_utc - i.opened_utc AS elapsed_seconds,
       sum(CASE WHEN (p.cursor / 86400 + 4) % 7 BETWEEN 1 AND 5
                THEN p.stop - p.cursor ELSE 0 END) AS weekday_seconds
FROM intervals i JOIN pieces p USING(project, number)
GROUP BY i.project, i.number
ORDER BY i.project, i.number;
