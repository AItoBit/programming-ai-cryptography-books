-- schema
CREATE TABLE facts(k INTEGER NOT NULL,v INTEGER NOT NULL,p1 INTEGER,p2 INTEGER,p3 INTEGER,p4 INTEGER)
-- scan
SELECT coalesce(sum(v),0) FROM facts NOT INDEXED WHERE k < ?
-- group
SELECT k % 8 AS bucket,sum(v) FROM facts NOT INDEXED WHERE k < ? GROUP BY bucket ORDER BY bucket
