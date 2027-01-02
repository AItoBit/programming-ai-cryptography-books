import { readSync } from "node:fs";

const LIMIT = 4096;
declare const portTag: unique symbol;
declare const workerTag: unique symbol;
type Port = number & { readonly [portTag]: true };
type Workers = number & { readonly [workerTag]: true };
type Config = Readonly<{ port: Port; workers: Workers; labelPresent: boolean }>;
type Fault = "too-large" | "encoding" | "bad-line" | "unknown-key" | "duplicate"
    | "port" | "workers" | "label" | "io";
type Key = "PORT" | "WORKERS" | "LABEL";

class ConfigFault extends Error {
    constructor(readonly code: Fault) { super(code); }
}
function fail(code: Fault): never { throw new ConfigFault(code); }

function number(raw: string, low: number, high: number, fault: Fault): number {
    if (raw.length < 1 || raw.length > 5 || /[^0-9]/.test(raw)) fail(fault);
    const n = Number(raw);
    if (n < low || n > high) fail(fault);
    return n;
}

function parse(bytes: Uint8Array): Config {
    if (bytes.byteLength > LIMIT) fail("too-large");
    let text: string;
    try {
        text = new TextDecoder("utf-8", { fatal: true, ignoreBOM: true }).decode(bytes);
    } catch {
        fail("encoding");
    }
    let port = 8080 as Port;
    let workers = 4 as Workers;
    let labelPresent = false;
    const seen = new Set<Key>();
    for (const line of text.split("\n")) {
        if (line.includes("\r")) fail("bad-line");
        if (line === "" || line.startsWith("#")) continue;
        const separator = line.indexOf("=");
        if (separator < 0) fail("bad-line");
        const key = line.slice(0, separator);
        const value = line.slice(separator + 1);
        if (key !== "PORT" && key !== "WORKERS" && key !== "LABEL") fail("unknown-key");
        if (seen.has(key)) fail("duplicate");
        seen.add(key);
        switch (key) {
            case "PORT":
                port = number(value, 1024, 65535, "port") as Port;
                break;
            case "WORKERS":
                workers = number(value, 1, 32, "workers") as Workers;
                break;
            case "LABEL":
                if (value.length < 1 || value.length > 32 || /[^A-Za-z0-9_-]/.test(value)) fail("label");
                labelPresent = true;
                break;
        }
    }
    return { port, workers, labelPresent };
}

function readInput(): Uint8Array {
    const buffer = Buffer.alloc(LIMIT + 1);
    let position = 0;
    while (position < buffer.length) {
        const n = readSync(0, buffer, position, buffer.length - position, null);
        if (n === 0) break;
        position += n;
    }
    return buffer.subarray(0, position);
}

try {
    const config = parse(readInput());
    console.log("port=%d workers=%d label_present=%s", config.port, config.workers, config.labelPresent);
} catch (error) {
    console.error("ERR %s", error instanceof ConfigFault ? error.code : "io");
    process.exitCode = 2;
}
