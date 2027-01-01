export {};
declare function require(name: string): { readFileSync(path: string, coding: string): string };
declare const process: { argv: string[] };
const fs = require("node:fs");

type Cmd = ["skip", number] | ["bump" | "set", number, number]
  | ["seq" | "zero", number, Cmd, Cmd] | ["repeat", number, number, Cmd];
type Job = { name: string; core: boolean; source: string; spans: [number, number][]; ast: Cmd; initial: number };
type Event = { rule: string; source: number; ast: Cmd; state: number };
type Trace = { name: string; final: number; events: Event[] };

function expectedStep(c: Cmd, state: number): Event | undefined {
  switch (c[0]) {
    case "skip": return undefined;
    case "bump": return { rule: "bump", source: c[1], ast: ["skip", c[1]], state: state + c[2] };
    case "set": return { rule: "set", source: c[1], ast: ["skip", c[1]], state: c[2] };
    case "seq": {
      const left = expectedStep(c[2], state);
      return left ? { ...left, ast: ["seq", c[1], left.ast, c[3]] }
        : { rule: "handoff", source: c[1], ast: c[3], state };
    }
    case "zero": return { rule: state === 0 ? "zero-yes" : "zero-no",
      source: c[1], ast: state === 0 ? c[2] : c[3], state };
    case "repeat": return { rule: c[2] === 0 ? "repeat-done" : "repeat-next", source: c[1],
      ast: c[2] === 0 ? ["skip", c[1]] : ["seq", c[1], c[3], ["repeat", c[1], c[2] - 1, c[3]]], state };
  }
}
function run(c: Cmd, state: number): number {
  switch (c[0]) {
    case "skip": return state;
    case "bump": return state + c[2];
    case "set": return c[2];
    case "seq": return run(c[3], run(c[2], state));
    case "zero": return run(state === 0 ? c[2] : c[3], state);
    case "repeat": {
      for (let k = 0; k < c[2]; k++) state = run(c[3], state);
      return state;
    }
  }
}
function site(job: Job, c: Cmd, seen: Set<number>): void {
  const position = job.spans[c[1]];
  if (!position || !Number.isInteger(c[1]) || seen.has(c[1])) throw Error("malformed original IDs");
  seen.add(c[1]);
  const [lo, hi] = position;
  const keyword = job.source.slice(lo, hi);
  if (!/^[\x20-\x7E\n]*$/.test(job.source) || lo < 0 || hi > job.source.length || keyword !== c[0])
    throw Error("invalid source location");
  if (c[0] === "seq" || c[0] === "zero") {
    site(job, c[2], seen);
    site(job, c[3], seen);
  }
  if (c[0] === "repeat") site(job, c[3], seen);
}
function check(job: Job, trace: Trace): void {
  site(job, job.ast, new Set());
  if (trace.name !== job.name) throw Error("wrong trace");
  let state = job.initial;
  let program = job.ast;
  for (const event of trace.events) {
    const expected = expectedStep(program, state);
    if (!expected || event.rule !== expected.rule || event.source !== expected.source ||
        event.state !== expected.state || JSON.stringify(event.ast) !== JSON.stringify(expected.ast))
      throw Error("replay diverged at " + job.name + " " + JSON.stringify(event));
    if (!job.spans[event.source]) throw Error("unmapped event");
    program = event.ast;
    state = event.state;
  }
  if (expectedStep(program, state) || state !== trace.final || state !== run(job.ast, job.initial)) {
    throw Error("wrong terminal state or truncated trace");
  }
}
function main(): void {
  const jobs = JSON.parse(fs.readFileSync(process.argv[2], "utf8")) as Job[];
  const traces = JSON.parse(fs.readFileSync(process.argv[3], "utf8")) as Trace[];
  if (jobs.length !== traces.length) throw Error("missing trace");
  for (const [i, job] of jobs.entries()) check(job, traces[i]);
  const core = traces.find(t => t.name === "core-smoke")!;
  const extended = traces.find(t => t.name === "core-extended")!;
  if (JSON.stringify(core.events) !== JSON.stringify(extended.events)) throw Error("changed core semantics");
  const fixture = jobs.findIndex(x => x.name === "nested-repeat");
  const src = traces[fixture];
  if (src.final !== 8) throw Error("nested exercise must finish at 8");
  for (const [label, corrupt] of [
    ["source", { ...src, events: src.events.map((x, i) => i === 0 ? { ...x, source: 99 } : x) }],
    ["state", { ...src, events: src.events.map((x, i) => i === 1 ? { ...x, state: x.state + 1 } : x) }],
    ["truncation", { ...src, events: src.events.slice(0, -1) }],
  ] as const) {
    let rejected = false;
    try { check(jobs[fixture], corrupt); } catch { rejected = true; }
    if (!rejected) throw Error("accepted " + label + " mutation");
  }
  console.log(jobs.length + " traces and " + traces.reduce((n, t) => n + t.events.length, 0) + " steps checked.");
  console.log("Core extension trace identical. Wrong source, wrong state and truncation rejected.");
  console.log("nested-repeat final state:", src.final);
}
main();

