"""Independent dense decoder oracle and CPU measurement runner."""
import argparse
import csv
import math
from pathlib import Path
import random
import statistics
import subprocess

D, V = 4, 8
TOLERANCE = 1e-10


def embed(token, pos):
    return [0.25 * math.sin((token + 1) * j) + 0.15 * math.cos((pos + 1) * j)
            for j in range(1, D + 1)]


def projection(x, kind):
    return [math.fsum(xi * (((i * 7 + j * 3 + kind * 5) % 11) - 5) / 9
                      for i, xi in enumerate(x)) for j in range(D)]


def attention(q, keys, values):
    scores = [math.fsum(x * y for x, y in zip(q, k)) / math.sqrt(D) for k in keys]
    largest = max(scores)
    weights = [math.exp(s - largest) for s in scores]
    denominator = math.fsum(weights)
    return [math.fsum(v[i] * w for v, w in zip(values, weights)) / denominator for i in range(D)]


def dense_logits(prefix):
    embeddings = [embed(t, p) for p, t in enumerate(prefix)]
    x = embeddings[-1]
    context = attention(projection(x, 1), [projection(e, 2) for e in embeddings],
                        [projection(e, 3) for e in embeddings])
    state = [a + b for a, b in zip(x, context)]
    return [math.fsum(a * (((t * 5 + i * 7) % 13) - 6) / 8 for i, a in enumerate(state))
            for t in range(V)]


def assert_sequences(exe, requests, slots=2, pages=128):
    payload = "\n".join(" ".join(map(str, (req, count, *prompt))) for req, count, prompt in requests)
    job = subprocess.run([exe, str(slots), str(pages)], input=payload, text=True,
                         capture_output=True, check=True)
    peak, *trace = job.stdout.splitlines()
    assert 0 <= int(peak.split(",")[1]) <= pages
    histories = {req: list(prompt) for req, _, prompt in requests}
    counts = {req: count for req, count, _ in requests}
    errors = []
    by_tick = {}
    for row in trace:
        r, tick, token, *got = row.split(",")
        r, tick, token = map(int, (r, tick, token))
        active = by_tick.setdefault(tick, set())
        assert r not in active
        active.add(r)
        assert len(active) <= slots
        ref = dense_logits(histories[r])
        assert len(got) == V
        err = max(abs(float(a) - b) for a, b in zip(got, ref))
        assert err <= TOLERANCE, (r, tick, err)
        assert token == max(range(V), key=lambda t: ref[t])
        histories[r].append(token)
        counts[r] -= 1
        errors.append(err)
    assert all(count == 0 for count in counts.values()), counts
    return (len(errors), max(errors, default=0.0), int(peak.split(",")[1]))


def cuda_fixture(file):
    # Three tokens spread across two noncontiguous physical pages, size two.
    seq = [1, 2, 3]
    table = [2, 0]
    xs = [embed(t, i) for i, t in enumerate(seq)]
    q = projection(xs[-1], 1)
    keys = [projection(x, 2) for x in xs]
    values = [projection(x, 3) for x in xs]
    expected = attention(q, keys, values)
    packed_k = [[0.0] * D for _ in range(6)]
    packed_v = [[0.0] * D for _ in range(6)]
    for p, (k, v) in enumerate(zip(keys, values)):
        offset = table[p // 2] * 2 + p % 2
        packed_k[offset], packed_v[offset] = k, v
    flatten = [*q, *(y for row in packed_k for y in row), *(y for row in packed_v for y in row), *expected]
    file.write_text("3 3 2\n2 0\n" + " ".join(map(str, flatten)) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("binary", type=Path)
    parser.add_argument("requests", type=Path)
    parser.add_argument("--samples", type=Path)
    parser.add_argument("--cuda-fixture", type=Path)
    args = parser.parse_args()
    raw = args.requests.read_text(encoding="utf-8")
    requests = [(r, budget, tokens) for r, budget, *tokens in
                (map(int, line.split()) for line in raw.splitlines() if line.strip())]
    exe = str(args.binary.resolve())
    tested = 0
    worst = 0.0
    for slots in (1, 2, 3):
        n, error, peak = assert_sequences(exe, requests, slots)
        print(f"mixed trace slots={slots}: {n} steps, max error {error:.3g}, peak pages {peak}")
        tested += n
        worst = max(worst, error)
    rng = random.Random(29)
    for case in range(24):
        reqs = [(j, rng.randint(1, 6), [rng.randrange(V) for _ in range(rng.randint(1, 15))])
                for j in range(1, 1 + case % 5)]
        n, error, _ = assert_sequences(exe, reqs)
        tested += n
        worst = max(worst, error)
    print(f"joint comparison: {tested} steps, {tested*V} logits, maximum absolute error {worst:.3g}")
    for invalid in ("1 0 2", "1 1 8", "2 1 3\n2 1 4", "1 128 2"):
        assert subprocess.run([exe], input=invalid, text=True, capture_output=True).returncode != 0
    assert subprocess.run([exe, "2", "1"], input=raw, text=True, capture_output=True).returncode != 0
    print("invalid input and small pool refused")
    if args.cuda_fixture:
        cuda_fixture(args.cuda_fixture)
    if args.samples:
        lines = subprocess.run([exe, "2", "128", "31"], input=raw, text=True,
                               capture_output=True, check=True).stdout.splitlines()
        rows = [tuple(map(int, line.split(","))) for line in lines]
        assert len(rows) == 31 and all(n == sum(k for _, k, _ in requests) for _, n in rows)
        with args.samples.open("w", encoding="utf-8", newline="") as file:
            writer = csv.writer(file)
            writer.writerow(["sample", "duration_ns", "generated_tokens"])
            writer.writerows((i, ns, n) for i, (ns, n) in enumerate(rows, 1))
        millis = [ns / 1e6 for ns, _ in rows]
        print(f"CPU engine: median {statistics.median(millis):.3f} ms, "
              f"range [{min(millis):.3f}, {max(millis):.3f}] ms, 31 in-process samples")


if __name__ == "__main__":
    main()
