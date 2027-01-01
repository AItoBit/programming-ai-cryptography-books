import csv
import itertools
import json
import os
from pathlib import Path
import platform
import statistics
import subprocess
import sys
import tempfile
import time

ROOT = Path(__file__).resolve().parents[1]
PLAN = json.loads((ROOT / "data/protocol.json").read_text())


def ask(p, command, expected):
    p.stdin.write(command + "\n")
    p.stdin.flush()
    observed = p.stdout.readline()
    assert observed == expected + "\n", (command, expected, observed)
    return observed.rstrip("\n")


def connect(command):
    return subprocess.Popen(command, stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                            stderr=subprocess.PIPE, text=True, bufsize=1)


def close(p):
    p.stdin.close()
    assert p.wait(timeout=10) == 0, p.stderr.read()
    assert not p.stderr.read()


def verify(command, out, name):
    p = connect(command)
    for request, result in PLAN["regular"]:
        ask(p, request, result)
    close(p)

    p = connect(command)
    with tempfile.TemporaryDirectory() as directory:
        root = Path(directory)
        for request, result in PLAN["recovery"]["before"]:
            snapshot = ask(p, request, result)
        with (root / "waiting").open("w") as stream:
            stream.write(snapshot + "\n")
            stream.flush()
            os.fsync(stream.fileno())
        os.replace(root / "waiting", root / "checkpoint")
        for request, result in PLAN["recovery"]["after"]:
            ask(p, request, result)
        p.kill()
        assert p.wait(timeout=10) == -9

        restored = connect(command)
        saved = (root / "checkpoint").read_text().strip()
        ask(restored, "R" + saved[1:], "OK")
        for request, result in PLAN["recovery"]["restored"]:
            ask(restored, request, result)
        close(restored)
        (out / f"{name}-recovery.json").write_text(json.dumps({
            "snapshot": saved, "acknowledged_after_checkpoint": 30,
            "killed_status": p.returncode, "restore_matches": PLAN["recovery"]["restored"],
        }, indent=2) + "\n")


def run_work(p, depth, rounds):
    for _ in range(rounds):
        for i in range(depth):
            ask(p, f"P {i}", "OK")
        for i in range(depth):
            ask(p, "T", f"V {i}")


def benchmark(command, depth):
    start = time.perf_counter_ns()
    p = connect(command)
    ask(p, "S", "S")
    ready = time.perf_counter_ns() - start
    run_work(p, depth, 2)
    start = time.perf_counter_ns()
    run_work(p, depth, PLAN["rounds"])
    elapsed = time.perf_counter_ns() - start
    close(p)
    return ready, elapsed, PLAN["rounds"] * depth * 2


def main():
    directory = Path(sys.argv[1])
    root = ROOT / "evidence"
    erl = ["erl", "-noshell"]
    gleam_dirs = sorted((directory / "gleam/build/dev/erlang").glob("*/ebin"))
    assert len(gleam_dirs) >= 2
    jar = Path(os.environ["SCALA_HOME"]) / "lib/scala-library.jar"
    commands = {
        "Erlang": [*erl, "-pa", directory / "erl", "-s", "erl_broker", "main", "-s", "init", "stop"],
        "Elixir": ["elixir", "-pa", directory / "elixir", "-e", "ElixirBroker.main()"],
        "Gleam": [*erl, "-pa", *gleam_dirs, "-s", "broker", "main", "-s", "init", "stop"],
        "Scala": ["java", "-XX:ActiveProcessorCount=1", "-cp", str(jar) + ":" + str(directory / "scala"), "Broker"],
    }
    cores = sorted(os.sched_getaffinity(0))
    os.sched_setaffinity(0, {cores[0]})
    os.environ["ERL_FLAGS"] = "+S 1:1"
    cpu = next(line.split(":", 1)[-1].strip() for line in Path("/proc/cpuinfo").read_text().splitlines()
               if line.startswith("model name"))
    print(f"{platform.platform()} · {cpu} · affinity {cores[0]} · BEAM +S 1:1")
    for name, command in commands.items():
        verify(command, root, name)
        print(name + ": 20 protocol cases and actual process kill/restore passed")
    rows = []
    names = list(commands)
    for depth, block in itertools.product(PLAN["depths"], range(PLAN["blocks"])):
        shift = block % len(names)
        ordered = names[shift:] + names[:shift]
        if block % 2:
            ordered.reverse()
        for slot, name in enumerate(ordered):
            rows.append([name, "JVM" if name == "Scala" else "BEAM", depth, block, slot,
                         *benchmark(commands[name], depth)])
    with (root / "samples.csv").open("w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["language", "vm", "depth", "block", "order", "ready_ns", "batch_ns", "ops"])
        writer.writerows(rows)
    with (root / "summary.csv").open("w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["language", "depth", "median_ops_per_s", "min_ops_per_s", "max_ops_per_s"])
        for name, depth in itertools.product(names, PLAN["depths"]):
            values = [1e9 * r[7] / r[6] for r in rows if r[0] == name and r[2] == depth]
            writer.writerow([name, depth, statistics.median(values), min(values), max(values)])
            print(name, depth, f"median {statistics.median(values):.0f} ops/s")
    print(f"{len(rows)} native measurements with per-command correctness checks")


if __name__ == "__main__":
    main()
