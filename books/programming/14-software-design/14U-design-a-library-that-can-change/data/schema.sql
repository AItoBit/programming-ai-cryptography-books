CREATE TABLE IF NOT EXISTS booking (
  id TEXT PRIMARY KEY,
  room TEXT NOT NULL,
  starts INTEGER NOT NULL,
  ends INTEGER NOT NULL,
  CHECK(0 <= starts AND starts < ends AND ends <= 100000)
);
CREATE INDEX IF NOT EXISTS by_room ON booking(room, starts);
