.bail on
CREATE TABLE records(
    scenario TEXT NOT NULL, world TEXT NOT NULL CHECK (world IN ('a', 'b')),
    side TEXT NOT NULL CHECK (side IN ('l', 'r')),
    id INTEGER NOT NULL, pub INTEGER NOT NULL, priv INTEGER NOT NULL,
    PRIMARY KEY (scenario, world, side, id)
) STRICT;
.import --csv --skip 1 data/rows.csv records
.headers on
.mode csv
WITH results AS (
    SELECT a.scenario, a.world, 'public' AS key, a.id AS lhs, b.id AS rhs
    FROM records AS a JOIN records AS b
      ON a.scenario=b.scenario AND a.world=b.world AND a.pub=b.pub
    WHERE a.side='l' AND b.side='r'
    UNION ALL
    SELECT a.scenario, a.world, 'private', a.id, b.id
    FROM records AS a JOIN records AS b
      ON a.scenario=b.scenario AND a.world=b.world AND a.priv=b.priv
    WHERE a.side='l' AND b.side='r'
)
SELECT scenario, world, key, lhs, rhs FROM results ORDER BY scenario, world, key, lhs, rhs;
