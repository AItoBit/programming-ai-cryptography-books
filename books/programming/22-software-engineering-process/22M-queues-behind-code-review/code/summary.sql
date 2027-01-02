.bail on
CREATE TABLE events (
  scenario TEXT NOT NULL, seed INTEGER NOT NULL, policy TEXT NOT NULL,
  id INTEGER NOT NULL, arrival INTEGER NOT NULL, topic INTEGER NOT NULL,
  reviewer INTEGER NOT NULL CHECK (reviewer IN (0, 1)),
  start INTEGER NOT NULL, finish INTEGER NOT NULL, service INTEGER NOT NULL,
  wait INTEGER NOT NULL CHECK (wait >= 0),
  PRIMARY KEY (scenario, seed, policy, id),
  CHECK (start = arrival + wait AND finish = start + service AND service > 0)
) STRICT;
.import --csv --skip 1 data/events.csv events
.mode csv
.headers on
SELECT scenario, seed, policy, count(*) AS reviews, sum(wait) AS total_wait,
       sum(reviewer = 0) AS load_a, sum(reviewer = 1) AS load_b,
       sum(CASE WHEN reviewer = 0 THEN service ELSE 0 END) AS busy_a,
       sum(CASE WHEN reviewer = 1 THEN service ELSE 0 END) AS busy_b
FROM events
GROUP BY scenario, seed, policy
ORDER BY scenario, seed, policy;
