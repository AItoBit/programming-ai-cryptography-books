"""Verify the device event chronology, derive timings and replay the PR summary."""
import csv
import hashlib
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT.parent))
from timing import summarize


def require(condition, message):
    if not condition:
        raise ValueError(message)


def review(run):
    with (run/"events.csv").open(encoding="ascii") as reader:
        events = list(csv.DictReader(reader))
    require(len(events) == 280, "expected seven pairs of twenty launches per kernel")
    names = ("naive", "tiled")
    totals = {name: [] for name in names}
    last = 0
    index = 0
    table = ["kernel,sample,ms_per_launch"]
    for sample in range(7):
        for position in range(2):
            name = names[(sample+position) % 2]
            for launch in range(20):
                e = events[index]
                index += 1
                require(e["kernel"] == name and int(e["sample"]) == sample and
                        int(e["position"]) == position and int(e["launch"]) == launch,
                        "kernel, batch or launch order mismatch")
                start, stop = int(e["start_ns"]), int(e["end_ns"])
                require(last <= start < stop, "invalid profiling chronology")
                if launch == 0:
                    first = start
                last = stop
            totals[name].append((last-first)/20_000_000)
        for name in names:
            table.append(f"{name},{sample},{totals[name][-1]:.9f}")
    saved = (run/"benchmark.log").read_text(encoding="utf8").strip().splitlines()
    require(saved[-15:] == table, "reported averages disagree with device events")
    require(any("All 14 final batch outputs agree" in s for s in saved), "unchecked batches")
    require(any("Five verified warm-ups" in s for s in saved), "unchecked warm-up")
    for phase in ("correctness", "diagnostics"):
        got = (run/(phase+".log")).read_text(encoding="utf8").splitlines()
        require(sum(line.startswith("PASS ") for line in got)==12, phase)
        if phase=="diagnostics":
            for key in ("BOUNDS", "BARRIERS", "WRITERS"):
                require(sum(line.startswith("  "+key+" passed") for line in got)==12, key)
    for line in (run/"SHA256SUMS").read_text().splitlines():
        expected, name = line.split("  ")
        path = (ROOT if name in ("matmul.cpp", "validate_opencl.py", "review.py")
                else ROOT.parent if name == "timing.py" else run)/name
        # Git may normalize text to LF on checkout. Preserve whitespace and
        # check the original digest with either consistent line-ending style.
        raw=path.read_bytes().replace(b"\r\n",b"\n")
        require(any(hashlib.sha256(data).hexdigest()==expected
                    for data in (raw,raw.replace(b"\n",b"\r\n"))), "hash of "+name)
    naive, tiled, rng_naive, rng_tiled = summarize(saved)
    expected = (f"Naive median {naive:.6f} ms, range {rng_naive}\n"
                f"Tiled median {tiled:.6f} ms, range {rng_tiled}\n"
                f"Ratio of medians (naive/tiled): {naive/tiled:.3f}x\n")
    require((run/"summary.log").read_text(encoding="utf8")==expected,"stale summary")
    return expected

if __name__ == "__main__":
    for path in sys.argv[1:] or ["evidence"]:
        print(review(Path(path)),end="")
        print("PASS source/log hashes, all 280 events, 14 batches and summary")
