WITH historical AS (
    SELECT DISTINCT edits.path
    FROM edits WHERE edits.step <= :cutoff
),
association AS (
    SELECT DISTINCT edits.path, train.name
    FROM edits JOIN train ON train.step = edits.step
    WHERE edits.step <= :cutoff AND train.failed = 1
)
SELECT tests.name FROM tests
WHERE tests.name = 'smoke'
   OR EXISTS (SELECT 1 FROM association WHERE path = :path AND name = tests.name)
   OR (:fallback = 1 AND NOT EXISTS (SELECT 1 FROM historical WHERE path = :path))
ORDER BY tests.name;
