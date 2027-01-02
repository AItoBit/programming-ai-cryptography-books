import { readFileSync } from "node:fs";
import { createInterface } from "node:readline";
import { DatabaseSync } from "node:sqlite";

type Booking = { id: string; room: string; start: number; end: number };
interface Store {
    book(item: Booking): boolean;
    cancel(id: string): boolean;
    list(room: string): string[];
    version(): string;
    close(): void;
}

class Memory implements Store {
    private values = new Map<string, Booking>();
    book(item: Booking) {
        if (this.values.has(item.id)) return false;
        for (const old of this.values.values()) {
            if (old.room === item.room && old.start < item.end && item.start < old.end) return false;
        }
        this.values.set(item.id, item);
        return true;
    }
    cancel(id: string) { return this.values.delete(id); }
    list(room: string) {
        return [...this.values.values()].filter(x => x.room === room).map(x => x.id).sort();
    }
    version() { return "memory"; }
    close() {}
}

class Sqlite implements Store {
    private db: DatabaseSync;
    constructor(path: string) {
        this.db = new DatabaseSync(path);
        this.db.exec("PRAGMA busy_timeout=5000");
        this.db.exec(readFileSync("../data/schema.sql", "utf8"));
    }
    book(item: Booking) {
        this.db.exec("BEGIN IMMEDIATE");
        try {
            const busy = this.db.prepare("SELECT 1 FROM booking WHERE id=? OR (room=? AND starts<? AND ends>?) LIMIT 1")
                .get(item.id, item.room, item.end, item.start) !== undefined;
            if (!busy) {
                this.db.prepare("INSERT INTO booking VALUES (?,?,?,?)").run(item.id, item.room, item.start, item.end);
            }
            this.db.exec("COMMIT");
            return !busy;
        } catch (error) {
            this.db.exec("ROLLBACK");
            throw error;
        }
    }
    cancel(id: string) {
        return Number(this.db.prepare("DELETE FROM booking WHERE id=?").run(id).changes) === 1;
    }
    list(room: string) {
        return this.db.prepare("SELECT id FROM booking WHERE room=? ORDER BY id").all(room).map(x => String(x.id));
    }
    version() { return String(this.db.prepare("SELECT sqlite_version() AS n").get()?.n); }
    close() { this.db.close(); }
}

function respond(store: Store, line: string): string {
    const [cmd, a, c, s, e, ...other] = line.split(" ");
    const valid = (x: string) => /^[a-z][a-z0-9]{0,15}$/.test(x);
    if (line === "V") return store.version();
    if (cmd === "R" && other.length === 0 && a !== undefined && c !== undefined
        && e !== undefined && valid(a) && valid(c) && /^[0-9]{1,6}$/.test(s) && /^[0-9]{1,6}$/.test(e)) {
        const start = Number(s), end = Number(e);
        if (start >= end || end > 100000) return "BAD";
        return store.book({id: a, room: c, start, end}) ? "BOOKED" : "BUSY";
    }
    if (a !== undefined && c === undefined && valid(a)) {
        if (cmd === "C") return store.cancel(a) ? "CANCELLED" : "MISSING";
        if (cmd === "L") return "LIST " + (store.list(a).join(",") || "-");
    }
    return "BAD";
}

async function main() {
    const mode = process.argv[2];
    if (mode !== "memory" && mode !== "sqlite") throw new Error("unknown storage mode");
    const store = mode === "memory" ? new Memory() : new Sqlite(process.argv[3]);
    try {
        const input = createInterface({input: process.stdin, crlfDelay: Infinity});
        for await (const line of input) console.log(respond(store, line));
    } finally {
        store.close();
    }
}

void main();
