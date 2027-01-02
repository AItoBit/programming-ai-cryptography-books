from contextlib import contextmanager
import csv
import difflib
import http.client
import json
import math
import os
from pathlib import Path
import sqlite3
import statistics
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[1]
PLAN = json.loads((ROOT / "data/mix.json").read_text())
OUT = ROOT / "evidence"


@contextmanager
def service(args):
    p = subprocess.Popen(args, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    try:
        address = p.stdout.readline().strip()
        assert address, p.stderr.read()
        yield (p, address)
    finally:
        if p.poll() is None:
            p.terminate()
        p.communicate(timeout=10)


def lookup(connection, sku, quantity):
    begin = time.perf_counter_ns()
    connection.request("GET", f"/quote/{sku}/{quantity}")
    response = connection.getresponse()
    payload = response.read().decode("ascii").strip()
    return response.status, payload, time.perf_counter_ns() - begin


def per_run(port, architecture, pair, rows):
    with_connection = http.client.HTTPConnection("127.0.0.1", int(port), timeout=5)
    try:
        for _ in range(PLAN["warmup"]):
            assert lookup(with_connection, "tea", 3)[:2] == (200, "338")
        for i, (sku, qty, status, answer) in enumerate(PLAN["sequence"] * PLAN["cycles"]):
            code, body, duration = lookup(with_connection, sku, qty)
            assert code == status and (answer is None or str(answer) == body), (code, sku, qty, body)
            rows.append([architecture, pair, i, sku, qty, code, body, duration])
    finally:
        with_connection.close()


def edit(source, destination):
    before = source.read_text()
    after = before.replace("quantity >= 3", "quantity >= 4")
    assert before != after and before.count("quantity >= 3") == 1
    destination.write_text(after)
    patch = list(difflib.unified_diff(before.splitlines(), after.splitlines(), fromfile=source.name,
                                      tofile=destination.name, lineterm=""))
    assert sum(line.startswith(("+", "-")) for line in patch[2:]) == 2
    return "\n".join(patch) + "\n"


def main():
    tmp = Path(sys.argv[1])
    database = tmp / "items.db"
    with sqlite3.connect(database) as db:
        db.executescript((ROOT / "data/catalog.sql").read_text())
    jdbc = os.environ["JDBC_CLASSPATH"]
    def front(classes, target):
        return ["java", "-cp", str(classes) + ":" + jdbc, "Front", str(database), target]
    rows = []
    with service([tmp / "price"]) as (_, address):
        with service(front(tmp / "java", "local")) as (_, a), service(front(tmp / "java", address)) as (_, b):
            for pair in range(PLAN["pairs"]):
                order = [("modular", a), ("split", b)]
                for name, port in order if pair % 2 == 0 else reversed(order):
                    per_run(port,name,pair,rows)
        with service([tmp / "price"]) as (doomed, address2):
            with service(front(tmp / "java", address2)) as (_, port):
                c = http.client.HTTPConnection("127.0.0.1",int(port),timeout=5)
                assert lookup(c,"tea",3)[:2] == (200,"338")
                doomed.terminate()
                doomed.communicate(timeout=10)
                assert lookup(c,"tea",3)[:2] == (503,"price service unavailable")
                assert lookup(c,"none",1)[:2] == (404,"unknown item")
                c.close()

    changed = tmp / "changed"
    changed.mkdir()
    java_fix, go_fix = changed / "Pricing.java", changed / "price.go"
    patch = edit(ROOT / "code/java/Pricing.java", java_fix)
    patch += edit(ROOT / "code/go/price.go", go_fix)
    (OUT / "threshold.patch").write_text(patch)
    subprocess.run(["javac","-d",str(changed),"java/Front.java",java_fix], check=True)
    subprocess.run(["go","build","-o",tmp / "price2",go_fix], check=True)
    with service([tmp / "price2"]) as (_, address):
        for target in ("local",address):
            with service(front(changed,target)) as (_, port):
                c = http.client.HTTPConnection("127.0.0.1",int(port),timeout=5)
                assert lookup(c,"tea",3)[:2] == (200,"375")
                assert lookup(c,"tea",4)[:2] == (200,"450")
                c.close()
    with (OUT / "requests.csv").open("w",newline="") as fp:
        writer = csv.writer(fp)
        writer.writerow(["architecture","pair","index","item","quantity","status","body","ns"])
        writer.writerows(rows)
    with (OUT / "summary.csv").open("w",newline="") as fp:
        writer = csv.writer(fp)
        writer.writerow(["architecture","p50_ns","p95_ns","min_pair_p95_ns","max_pair_p95_ns","failed","requests"])
        for mode in ("modular","split"):
            group = [x for x in rows if x[0] == mode]
            def p95(values):
                values = sorted(values)
                return values[math.ceil(0.95 * len(values)) - 1]
            values = [x[-1] for x in group]
            paired = [p95([x[-1] for x in group if x[1] == i]) for i in range(PLAN["pairs"])]
            failed = sum(x[5] >= 400 for x in group)
            summary = [mode, statistics.median(values), p95(values), min(paired), max(paired), failed, len(group)]
            writer.writerow(summary)
            print("latency/failures:", *summary)
    print(f"{len(rows)} real loopback observations, one controlled process-stop scenario, one changed file per architecture")


if __name__ == "__main__":
    main()
