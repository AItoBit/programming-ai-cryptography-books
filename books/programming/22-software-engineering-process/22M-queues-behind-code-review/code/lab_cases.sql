.bail on
CREATE TABLE exercise (
  case_name TEXT, policy TEXT, id INTEGER, arrival INTEGER, topic INTEGER,
  reviewer INTEGER, start INTEGER, finish INTEGER, service INTEGER, wait INTEGER,
  CHECK (wait = start - arrival AND wait >= 0 AND service = finish - start),
  PRIMARY KEY (case_name, policy, id)
) STRICT;
.import --csv --skip 1 data/exercises.csv exercise
CREATE TABLE expected (
  case_name TEXT, policy TEXT, jobs INTEGER, total_wait INTEGER, a INTEGER,
  b INTEGER, busy INTEGER, first_start INTEGER, last_finish INTEGER
) STRICT;
INSERT INTO expected VALUES
  ('tie', 'expertise', 3, 4, 2, 1, 12, 0, 8),
  ('tie', 'rotation', 3, 3, 2, 1, 22, 0, 13),
  ('idle', 'expertise', 1, 0, 0, 1, 2, 19, 21),
  ('alternating', 'expertise', 4, 0, 2, 2, 8, 0, 5),
  ('alternating', 'rotation', 4, 0, 2, 2, 8, 0, 5);
CREATE TEMP VIEW observed AS
SELECT case_name, policy, count(*), sum(wait), sum(reviewer=0),
       sum(reviewer=1), sum(service), min(start), max(finish)
FROM exercise GROUP BY case_name, policy;
CREATE TABLE check_match (matches INTEGER NOT NULL CHECK (matches = 1)) STRICT;
INSERT INTO check_match
SELECT (SELECT count(*) FROM (SELECT * FROM observed EXCEPT SELECT * FROM expected)) = 0
   AND (SELECT count(*) FROM (SELECT * FROM expected EXCEPT SELECT * FROM observed)) = 0;
SELECT 'SQLite verified all five exercise groups.';
