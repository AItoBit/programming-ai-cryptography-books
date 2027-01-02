"""Drive three native implementations with the same fixed traffic and summarize paired runs."""
import csv
import gzip
import json
from pathlib import Path
import platform
import random
import resource
import statistics
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
D = json.loads((ROOT / "data/design.json").read_text())
P = 1_000_003


def reference(value):
    scale = pow(17, 96, P)
    offset = 23 * sum(pow(17, k, P) for k in range(96))
    return (scale * value + offset) % P


def cpu_time():
    use = resource.getrusage(resource.RUSAGE_CHILDREN)
    return use.ru_utime + use.ru_stime


def p95(data):
    return sorted(data)[(95 * len(data) + 99) // 100 - 1]


def run(tools, evidence):
    rng = random.Random(D["seed"])
    order_rng = random.Random(D["order_seed"])
    warm, n = D["warmup"], D["requests"]
    payloads = [rng.randrange(P) for _ in range(warm + n)]
    data_file = evidence / "traffic.txt"
    data_file.write_text("\n".join(map(str, payloads)) + "\n")
    expected = sum(map(reference, payloads[:warm])), sum(map(reference, payloads[warm:]))
    periods = D["periods"]
    suite = []
    print("Linux machine:", platform.machine(), "kernel:", platform.release())
    for line in Path("/proc/cpuinfo").read_text().splitlines():
        if line.startswith("model name"):
            print(line)
            break
    for language, command in tools.items():
        for rep in range(D["repetitions"]):
            ordered = order_rng.sample(periods, len(periods))
            batch = {}
            for position, period in enumerate(ordered):
                stem = f"{language}-{rep}-{period}"
                traces, latency = evidence / f"{stem}-spans.csv", evidence / f"{stem}-latency.txt"
                before_cpu = cpu_time()
                before = time.perf_counter()
                result = subprocess.run(command + [str(data_file), str(warm), str(period),
                                                   str(traces), str(latency)],
                                        text=True, capture_output=True, check=True, timeout=45)
                elapsed = time.perf_counter() - before
                cpu = cpu_time() - before_cpu
                assert tuple(map(int, result.stdout.strip().split(","))) == expected
                lat = [int(x) for x in latency.read_text().splitlines()]
                assert len(lat) == n and min(lat) >= 0 and elapsed > 0 and cpu >= 0
                with traces.open(newline="") as file:
                    rows = [tuple(map(int, row)) for row in csv.reader(file)]
                actual = [i for i, start, end in rows if 0 <= start <= end]
                expected_ids = list(range(0, n, period)) if period else []
                assert len(actual) == len(rows) and actual == expected_ids
                for raw in (traces, latency):
                    with gzip.open(raw.with_suffix(raw.suffix + ".gz"), "wb") as dst:
                        dst.write(raw.read_bytes())
                    raw.unlink()
                batch[period] = [language, rep, position, period, n, len(rows),
                                 n - len(rows), cpu, elapsed, 100 * cpu / elapsed,
                                 statistics.median(lat), p95(lat)]
            for period in periods:
                entry = batch[period]
                suite.append([*entry, entry[-1] - batch[0][-1], entry[-5] - batch[0][-5]])
    with (evidence / "runs.csv").open("w", newline="") as file:
        writer = csv.writer(file)
        writer.writerow(["language", "replicate", "order", "period", "requests", "spans",
                         "unsampled", "cpu_seconds", "wall_seconds", "process_cpu_pct",
                         "median_latency_ns", "p95_latency_ns", "paired_p95_delta_ns", "paired_cpu_delta_s"])
        writer.writerows(suite)
    for language in tools:
        for period in periods:
            rows = [r for r in suite if r[0] == language and r[3] == period]
            p = [r[-2] for r in rows]
            c = [r[-1] for r in rows]
            print(f"{language} period={period} unsampled={rows[0][6]}/{n} "
                  f"paired p95 delta ns min/med/max={min(p)}/{statistics.median(p)}/{max(p)} "
                  f"median CPU sec delta={statistics.median(c):.6f}")
    assert len(suite) == 36
    assert p95(list(range(1, 21))) == 19
    assert len(range(0, 17, 4)) == 5
    assert (17 * 3 + 23) % P == 74
    assert [((n - 1) // k + 1) if k else 0 for k in periods] == [0, 12000, 3000, 750]
    print(f"{len(suite)} process runs verified; {len(suite)*n} request outcomes checked by batch sums")


if __name__ == "__main__":
    tmp, out = map(Path, sys.argv[1:])
    run({"Rust": [str(tmp / "rust-bench")], "Java": ["java", "-cp", str(tmp), "Bench"],
         "Go": [str(tmp / "go-bench")]}, out)
