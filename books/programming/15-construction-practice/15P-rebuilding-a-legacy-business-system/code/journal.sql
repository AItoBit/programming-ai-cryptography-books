CREATE TABLE receipt(
    id TEXT PRIMARY KEY,
    source TEXT NOT NULL,
    charge INTEGER NOT NULL,
    memo TEXT NOT NULL
) STRICT;

CREATE TRIGGER receipt_conflict BEFORE INSERT ON receipt
WHEN EXISTS (
    SELECT 1 FROM receipt
    WHERE id = NEW.id AND (
        source <> NEW.source OR charge <> NEW.charge OR memo <> NEW.memo
    )
)
BEGIN
    SELECT RAISE(ABORT, 'conflicting receipt replay');
END;
