.bail on
CREATE TABLE observed(
  ecosystem TEXT NOT NULL CHECK(ecosystem IN ('npm','python')),
  locator TEXT NOT NULL, name TEXT NOT NULL, version TEXT NOT NULL,
  license TEXT NOT NULL, decision TEXT NOT NULL,
  PRIMARY KEY(ecosystem, locator),
  CHECK((license IN ('MIT','Apache-2.0') AND decision='declared') OR
        (license='NOASSERTION' AND decision IN ('missing','legacy','unsupported')))
) STRICT;
CREATE TABLE expected AS SELECT * FROM observed WHERE 0;
.import --csv --skip 1 data/inventory.csv observed
.import --csv --skip 1 code/fixtures/expected.csv expected
CREATE TEMP TABLE gate (ok INTEGER NOT NULL CHECK(ok = 1)) STRICT;
INSERT INTO gate SELECT
 (SELECT count(*) FROM observed)=(SELECT count(*) FROM expected)
 AND NOT EXISTS(SELECT * FROM observed EXCEPT SELECT * FROM expected)
 AND NOT EXISTS(SELECT * FROM expected EXCEPT SELECT * FROM observed);
.headers on
.mode csv
SELECT ecosystem,count(*) AS rows,sum(license='NOASSERTION') AS review
FROM observed GROUP BY ecosystem ORDER BY ecosystem;
.output data/review.csv
SELECT ecosystem,locator,name,version,decision FROM observed
WHERE license='NOASSERTION' ORDER BY ecosystem,locator;
