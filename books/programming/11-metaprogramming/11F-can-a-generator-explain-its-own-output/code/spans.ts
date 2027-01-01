import { readFileSync } from "node:fs";

type Wrap = { tag: number; at: number };
type Source = { body: string; wraps: Wrap[]; start: number; end: number; boundary: number };
type Segment = { kind: string; from: number; to: number; lo: number; hi: number; depth: number };
const ascii = (c: number) =>
    (c >= 48 && c <= 57) || (c >= 65 && c <= 90) || (c >= 97 && c <= 122) || c === 95;

function parse(bytes: Buffer): Source {
    if (!Buffer.from(bytes.toString("utf8")).equals(bytes)) throw new Error("invalid UTF-8");
    let p = 0;
    if (bytes[0] === 35) {
        const newLine = bytes.indexOf(10);
        if (newLine < 0) throw new Error("comment without newline");
        p = newLine + 1;
    }
    const wraps: Wrap[] = [];
    let repeats = 0;
    while ((bytes[p] === 87 || bytes[p] === 68) && bytes[p+1] === 91) {
        const tag = bytes[p];
        wraps.push({ tag, at: p });
        if (tag === 68) ++repeats;
        if (wraps.length > 16 || repeats > 2) throw new Error("expansion bound");
        p += 2;
    }
    const start = p;
    while (p < bytes.length && ascii(bytes[p])) ++p;
    if (p === start || p - start > 32 || bytes.length-p !== wraps.length ||
        bytes.subarray(p).some(x => x !== 93)) throw new Error("invalid macro syntax");
    return { body: bytes.subarray(start,p).toString("ascii"), wraps, start, end:p, boundary:bytes.length };
}

const source = parse(readFileSync(process.argv[2]));
let code = "";
const mappings: Segment[] = [];
function emit(fragment: string, kind: string, lo: number, hi: number, depth: number) {
    const from = Buffer.byteLength(code);
    code += fragment;
    mappings.push({kind,from,to:Buffer.byteLength(code),lo,hi,depth});
}
function expand(depth: number) {
    const wrap = source.wraps[depth];
    if (wrap === undefined) {
        emit(source.body,"copy",source.start,source.end,depth);
        return;
    }
    const hi = source.boundary-depth;
    emit(wrap.tag === 87 ? "wrap(" : "dup(","prefix",wrap.at,hi,depth);
    expand(depth+1);
    if (wrap.tag === 68) {
        emit(",","separator",wrap.at,hi,depth);
        expand(depth+1);
    }
    emit(")","suffix",wrap.at,hi,depth);
}

expand(0);
console.log("text\t" + code);
console.log("chain\t" + source.wraps.map(w => w.at).join("+"));
for (const m of mappings) {
    console.log(["map",m.kind,m.from,m.to,m.lo,m.hi,m.depth].join("\t"));
}
if (source.body === "ERROR") {
    const outer = source.wraps[0]?.at ?? source.start;
    for (const m of mappings.filter(m => m.kind === "copy"))
        console.log(["diag",m.from,m.to,m.lo,m.hi,outer,source.boundary].join("\t"));
}
