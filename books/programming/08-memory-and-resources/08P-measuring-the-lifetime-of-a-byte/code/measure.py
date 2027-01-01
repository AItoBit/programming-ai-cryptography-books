"""Run the three processes on one logical CPU and verify a common FIFO oracle."""
import csv
import os
import re
import select
import subprocess
import sys
from decimal import Decimal
from pathlib import Path


def oracle(slots, width, warmup, measured):
    total = warmup + measured
    oldest = max(0, total - slots)
    return width * (total - oldest), width * sum(i % 251 for i in range(oldest, total))


def nearest_rank(samples, percent):
    ordered = sorted(samples)
    return ordered[(len(ordered) * percent + 99) // 100 - 1]


def java_pauses(log, start_ms, end_ms):
    # The default uptime decoration has millisecond precision. Tie at the
    # start is included and tie at the end is excluded.
    pattern = re.compile(r"^\[(\d+(?:\.\d+)?)s\]\[gc\].*\bPause\b.* (\d+(?:\.\d+)?)ms$")
    pauses = []
    for line in log.splitlines():
        match = pattern.match(line)
        if match and start_ms <= Decimal(match[1]) * 1000 < end_ms:
            pauses.append(int(Decimal(match[2]) * 1_000_000))
    return pauses


def resident_kib(pid):
    contents = Path(f"/proc/{pid}/smaps_rollup").read_text()
    return int(re.search(r"^Rss:\s+(\d+)\s+kB$", contents, re.MULTILINE)[1])


def executable(name, work, gc_log):
    if name == "java":
        return [
            "java", "-XX:+UseG1GC", "-XX:ActiveProcessorCount=1", "-Xms32m", "-Xmx128m",
            f"-Xlog:gc=info:file={gc_log}:uptime,tags", "-cp", str(work), "Lifetime",
        ]
    return [str(work / f"lifetime-{name}")]


def launch(name, work, cpu, dimensions):
    gc_log = work / "g1.log"
    gc_log.unlink(missing_ok=True)
    command = ["taskset", "-c", str(cpu), *executable(name, work, gc_log)]
    environment = dict(os.environ, GOMAXPROCS="1", GOGC="100", GOMEMLIMIT="off")
    child = subprocess.Popen(
        [*command, *map(str, dimensions)], env=environment, text=True,
        stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
    )
    try:
        if not select.select([child.stdout], [], [], 35)[0]:
            raise TimeoutError(f"{name} did not reach the sample gate")
        ready = child.stdout.readline().strip().split(",")
        if ready[0] != "ready" or len(ready) != 5:
            raise RuntimeError(f"{name} failed before the gate: {child.stderr.read()}")
        live_bytes, checksum, t0, t1 = map(int, ready[1:])
        rss = resident_kib(child.pid)
        g1_log = gc_log.read_text() if name == "java" else ""
        output, err = child.communicate(input="\n", timeout=35)
        if child.returncode:
            raise RuntimeError(f"{name} exited {child.returncode}: {err}")
    finally:
        if child.poll() is None:
            child.kill()
            child.wait()
        for pipe in (child.stdin, child.stdout, child.stderr):
            pipe.close()

    if (live_bytes, checksum) != oracle(*dimensions) or rss <= 0:
        raise ValueError(f"{name} returned invalid evidence for {dimensions}: {ready}, {rss}")
    samples, pauses, gc_count = [], [], None
    for line in output.splitlines():
        kind, value = line.split(",")
        value = int(value)
        if value < 0:
            raise ValueError(f"negative duration or count from {name}")
        if kind == "sample":
            samples.append(value)
        elif name == "go" and kind == "gc":
            pauses.append(value)
        elif name == "go" and kind == "count" and gc_count is None:
            gc_count = value
        else:
            raise ValueError(f"unexpected output from {name}: {line}")
    if len(samples) != dimensions[-1]:
        raise ValueError(f"{name} reported {len(samples)} measurements")
    if name == "go" and len(pauses) != gc_count:
        raise ValueError("Go pause history was incomplete")
    if name == "java":
        pauses = java_pauses(g1_log, t0, t1)
    return live_bytes, checksum, rss, samples, pauses


def reject_invalid(name, work, dimensions):
    command = executable(name, work, work / "negative-g1.log")
    done = subprocess.run(
        [*command, *map(str, dimensions)], input="\n", capture_output=True, text=True, timeout=20
    )
    if done.returncode == 0 or "ready," in done.stdout or "dimension out of range" not in done.stderr:
        raise ValueError(f"{name} did not reject {dimensions}: {done.stdout} {done.stderr}")


def write_csv(dest, filename, fields, rows):
    with (dest / filename).open("w", newline="") as fp:
        writer = csv.writer(fp, lineterminator="\n")
        writer.writerow(fields)
        writer.writerows(rows)


def write_report(dest):
    with (dest / "summary.csv").open() as fp:
        rows = list(csv.DictReader(fp))
    lines = [
        "# Measured CPU results", "",
        "Each range is the minimum and maximum across three fresh processes.",
        "The service percentiles summarize timed cache puts. Collector events are",
        "runtime-specific and their sample counts are shown separately.", "",
        "| Profile | Runtime | Live bytes | RSS (KiB) | Per-process service p99 (ns) | Collector events |",
        "| --- | --- | ---: | ---: | ---: | ---: |",
    ]
    for profile in ("wide", "narrow"):
        for name in ("java", "go", "rust"):
            group = [row for row in rows if row["profile"] == profile and row["runtime"] == name]
            rss = [int(row["rss_kib"]) for row in group]
            p99 = [int(row["p99_ns"]) for row in group]
            events = "n/a" if name == "rust" else str(sum(int(row["reported_gc_events"]) for row in group))
            lines.append(
                f"| {profile} | {name} | {group[0]['live_bytes']} | "
                f"{min(rss)}–{max(rss)} | {min(p99)}–{max(p99)} | {events} |"
            )
    lines.extend([
        "", "See operations.csv for the 18,432 raw intervals, gc-events.csv for the",
        "separately sampled collector events, summary.csv for each process and",
        "../evidence/runtime.log for the measured platform and compiler versions.", "",
    ])
    (dest / "RESULTS.md").write_text("\n".join(lines))


def run(work, dest):
    cpu = min(os.sched_getaffinity(0))
    managers = ["java", "go", "rust"]
    for name in managers:
        for dimensions in [(0, 4, 0, 2), (3, 0, 0, 2), (3, 4, -1, 2), (3, 4, 0, 0)]:
            reject_invalid(name, work, dimensions)
        launch(name, work, cpu, (7, 3, 0, 2))
        launch(name, work, cpu, (1, 7, 2, 3))
    print("12 invalid inputs and 6 small FIFO runs checked")

    operations, events, summary = [], [], []
    profiles = [("wide", 128, 32768, 768, 1024), ("narrow", 256, 16384, 768, 1024)]
    for profile, *dimensions in profiles:
        for rep in range(3):
            for offset in range(len(managers)):
                name = managers[(rep + offset) % len(managers)]
                live, checksum, rss, samples, pauses = launch(name, work, cpu, dimensions)
                context = (profile, rep + 1, name)
                operations.extend((*context, i, ns) for i, ns in enumerate(samples))
                events.extend((*context, i, ns) for i, ns in enumerate(pauses))
                summary.append((*context, offset + 1, cpu, *dimensions, live, checksum, rss,
                                len(samples), *(nearest_rank(samples, p) for p in (50, 90, 99)),
                                "" if name == "rust" else len(pauses)))
    dest.mkdir(parents=True, exist_ok=True)
    common = ["profile", "repetition", "runtime"]
    write_csv(dest, "operations.csv", [*common, "index", "ns"], operations)
    write_csv(dest, "gc-events.csv", [*common, "index", "ns"], events)
    write_csv(dest, "summary.csv", [
        *common, "order", "cpu", "slots", "payload_bytes", "warmup", "measured", "live_bytes",
        "checksum", "rss_kib", "samples", "p50_ns", "p90_ns", "p99_ns", "reported_gc_events",
    ], summary)
    write_report(dest)
    assert len(operations) == 18_432 and len(summary) == 18
    print(f"{len(summary)} fresh processes pinned to CPU {cpu}")
    print(f"{len(operations)} service intervals; {len(events)} collector event records")
    print((dest / "summary.csv").read_text(), end="")


if __name__ == "__main__":
    run(*(Path(value) for value in sys.argv[1:]))
