CREATE VIEW charges AS
WITH trimmed AS (
    SELECT position, rtrim(raw, ' ') AS wire FROM records
), decoded AS (
    SELECT position, length(wire) AS width, substr(wire, 1, 4) AS id,
           substr(wire, 5, 1) AS polarity, substr(wire, 6, 6) AS cents,
           substr(wire, 12, 5) AS bps, substr(wire, 17, 6) AS memo
    FROM trimmed
)
SELECT position,
       CASE WHEN width BETWEEN 16 AND 22
          AND id NOT GLOB '*[^0-9]*'
          AND polarity IN ('+', '-')
          AND cents NOT GLOB '*[^0-9]*' AND bps NOT GLOB '*[^0-9]*'
          AND CAST(bps AS INTEGER) <= 10000
          AND memo NOT GLOB '*[^A-Z0-9 ]*'
       THEN 'ok|' || id || '|' ||
           (CASE polarity WHEN '-' THEN -1 ELSE 1 END *
               ((CAST(cents AS INTEGER) * CAST(bps AS INTEGER) + 5000) / 10000))
           || '|' || memo
       ELSE 'reject' END AS result
FROM decoded;
