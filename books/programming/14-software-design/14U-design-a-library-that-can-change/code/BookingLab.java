import java.io.*;
import java.nio.file.*;
import java.sql.*;
import java.util.*;

public class BookingLab {
    record Booking(String id, String room, int start, int end) {
        boolean clash(Booking other) {
            return room.equals(other.room) && start < other.end && other.start < end;
        }
    }

    interface Store extends AutoCloseable {
        boolean book(Booking item) throws SQLException;
        boolean cancel(String id) throws SQLException;
        List<String> list(String room) throws SQLException;
        String version() throws SQLException;
        void close() throws SQLException;
    }

    static class Memory implements Store {
        private final Map<String,Booking> values = new HashMap<>();
        public boolean book(Booking item) {
            if (values.containsKey(item.id) || values.values().stream().anyMatch(item::clash)) {
                return false;
            }
            values.put(item.id, item);
            return true;
        }
        public boolean cancel(String id) { return values.remove(id) != null; }
        public List<String> list(String room) {
            return values.values().stream().filter(x -> x.room.equals(room)).map(Booking::id).sorted().toList();
        }
        public String version() { return "memory"; }
        public void close() {}
    }

    static class Sqlite implements Store {
        private final Connection db;
        Sqlite(String path) throws SQLException, IOException {
            db = DriverManager.getConnection("jdbc:sqlite:" + path);
            exec("PRAGMA busy_timeout=5000");
            for (String line : Files.readString(Path.of("../data/schema.sql")).split(";"))
                if (!line.isBlank()) exec(line);
        }
        private void exec(String sql) throws SQLException {
            try (var s = db.createStatement()) { s.execute(sql); }
        }
        public boolean book(Booking item) throws SQLException {
            exec("BEGIN IMMEDIATE");
            try {
                boolean busy;
                try (var s = db.prepareStatement("SELECT 1 FROM booking WHERE id=? OR (room=? AND starts<? AND ends>?) LIMIT 1")) {
                    s.setString(1, item.id); s.setString(2, item.room);
                    s.setInt(3, item.end); s.setInt(4, item.start);
                    try (var rows = s.executeQuery()) { busy = rows.next(); }
                }
                if (!busy) {
                    try (var s = db.prepareStatement("INSERT INTO booking VALUES (?,?,?,?)")) {
                        s.setString(1, item.id); s.setString(2, item.room);
                        s.setInt(3, item.start); s.setInt(4, item.end);
                        s.executeUpdate();
                    }
                }
                exec("COMMIT");
                return !busy;
            } catch (SQLException e) {
                try { exec("ROLLBACK"); } catch (SQLException rollback) { e.addSuppressed(rollback); }
                throw e;
            }
        }
        public boolean cancel(String id) throws SQLException {
            try (var s = db.prepareStatement("DELETE FROM booking WHERE id=?")) {
                s.setString(1, id);
                return s.executeUpdate() == 1;
            }
        }
        public List<String> list(String room) throws SQLException {
            try (var s = db.prepareStatement("SELECT id FROM booking WHERE room=? ORDER BY id")) {
                s.setString(1, room);
                var result = new ArrayList<String>();
                try (var rows = s.executeQuery()) {
                    while (rows.next()) result.add(rows.getString(1));
                }
                return result;
            }
        }
        public String version() throws SQLException {
            try (var s = db.createStatement(); var rows = s.executeQuery("SELECT sqlite_version()")) {
                if (!rows.next()) throw new SQLException("missing version");
                return rows.getString(1);
            }
        }
        public void close() throws SQLException { db.close(); }
    }

    static boolean name(String s) { return s.matches("[a-z][a-z0-9]{0,15}"); }
    static int instant(String s) {
        return s.matches("[0-9]{1,6}") ? Integer.parseInt(s) : -1;
    }
    static String respond(Store store, String line) throws SQLException {
        String[] words = line.split(" ", -1);
        if (words.length == 1 && words[0].equals("V")) return store.version();
        if (words.length == 5 && words[0].equals("R") && name(words[1]) && name(words[2])) {
            int start = instant(words[3]), end = instant(words[4]);
            if (start < 0 || start >= end || end > 100000) return "BAD";
            return store.book(new Booking(words[1], words[2], start, end)) ? "BOOKED" : "BUSY";
        }
        if (words.length == 2 && name(words[1])) {
            if (words[0].equals("C")) return store.cancel(words[1]) ? "CANCELLED" : "MISSING";
            if (words[0].equals("L")) {
                var ids = store.list(words[1]);
                return ids.isEmpty() ? "LIST -" : "LIST " + String.join(",",ids);
            }
        }
        return "BAD";
    }

    public static void main(String[] args) throws Exception {
        try (Store store = switch (args[0]) {
            case "memory" -> new Memory();
            case "sqlite" -> new Sqlite(args[1]);
            default -> throw new IllegalArgumentException("unknown storage mode");
        }; var input = new BufferedReader(new InputStreamReader(System.in))) {
            String line;
            while ((line = input.readLine()) != null) System.out.println(respond(store, line));
        }
    }
}
