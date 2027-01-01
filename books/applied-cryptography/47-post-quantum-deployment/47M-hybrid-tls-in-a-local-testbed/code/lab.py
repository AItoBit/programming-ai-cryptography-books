#!/usr/bin/env python3
"""Run the loopback-only matrix and archive transport observations."""
import argparse
from collections import defaultdict
from contextlib import contextmanager
import csv
import json
import os
from pathlib import Path
import platform
import random
import re
import selectors
from statistics import median, quantiles
import subprocess
from tempfile import TemporaryDirectory
import time

HYBRID, CLASSIC = "X25519MLKEM768", "X25519"
GROUP_ID = {HYBRID: 4588, CLASSIC: 29}
SEED = 47024
TLS13 = 0x0304
SUITE = "TLS_AES_128_GCM_SHA256"


def call(args, *, cwd=None):
    return subprocess.run(args, cwd=cwd, stdin=subprocess.DEVNULL, capture_output=True,
                          text=True, encoding="utf-8", timeout=12,
                          env={**os.environ, "LC_ALL": "C"})


def openssl(args, cwd):
    run = call(["openssl", *args], cwd=cwd)
    if run.returncode != 0:
        raise RuntimeError(f"OpenSSL failed: {run.stderr.strip()}")
    return run.stdout


def create_pki(path):
    def make_root(prefix, cn):
        openssl(["req", "-x509", "-newkey", "ec", "-pkeyopt", "ec_paramgen_curve:prime256v1",
                 "-noenc", "-days", "2", "-sha256", "-subj", f"/CN={cn}",
                 "-addext", "basicConstraints=critical,CA:TRUE,pathlen:0",
                 "-addext", "keyUsage=critical,keyCertSign,cRLSign",
                 "-keyout", prefix+".key", "-out", prefix+".pem"], path)

    make_root("root", "47M disposable lab root")
    make_root("wrong", "47M unrelated disposable root")
    openssl(["req", "-new", "-newkey", "ec", "-pkeyopt", "ec_paramgen_curve:prime256v1",
             "-noenc", "-subj", "/CN=localhost", "-keyout", "server.key",
             "-out", "server.csr"], path)
    (path/"extensions").write_text(
        "basicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature\n"
        "extendedKeyUsage=serverAuth\nsubjectAltName=DNS:localhost\n"
        "subjectKeyIdentifier=hash\nauthorityKeyIdentifier=keyid,issuer\n",
        encoding="ascii",
    )
    openssl(["x509", "-req", "-in", "server.csr", "-CA", "root.pem", "-CAkey",
             "root.key", "-set_serial", "47", "-extfile", "extensions", "-days",
             "1", "-sha256", "-out", "server.pem"], path)


@contextmanager
def ssl_server(path, group):
    out_file = path/(group+".stdout")
    err_file = path/(group+".stderr")
    with out_file.open("w") as log, err_file.open("w") as errors:
        child = subprocess.Popen([
            "openssl", "s_server", "-accept", "127.0.0.1:0", "-cert", "server.pem",
            "-key", "server.key", "-tls1_3", "-groups", group, "-ciphersuites", SUITE,
            "-num_tickets", "0",
            "-www",
        ], cwd=path, stdin=subprocess.DEVNULL, stdout=log, stderr=errors,
            env={**os.environ, "LC_ALL": "C"})
        try:
            end = time.monotonic()+6
            port = None
            while time.monotonic() < end and child.poll() is None:
                match = re.search(r"^ACCEPT 127\.0\.0\.1:(\d+)$",
                                  out_file.read_text(encoding="utf-8"), re.M)
                if match:
                    port = int(match[1])
                    break
                time.sleep(0.02)
            if port is None:
                raise RuntimeError("OpenSSL did not bind loopback: "+err_file.read_text())
            yield port, err_file
        finally:
            if child.poll() is None:
                child.terminate()
                try:
                    child.wait(timeout=3)
                except subprocess.TimeoutExpired:
                    child.kill()
                    child.wait()


def checked_success(obs, group, *, client):
    return (obs["success"] and obs["category"] == "ok" and obs["group"] == GROUP_ID[group]
            and obs["version"] == TLS13 and not obs["resumed"] and
            (obs["verified_chains"] > 0 if client else True) and
            obs["suite"] == SUITE
            and min(obs["read"], obs["written"], obs["elapsed_ns"]) > 0)


def go_client(path, binary, port, group, name="localhost", ca="root.pem"):
    r = call([binary, "-role", "client", "-port", str(port), "-group", group,
              "-name", name, "-ca", ca], cwd=path)
    if r.returncode:
        raise RuntimeError(f"Go client probe failed: {r.stderr.strip()}")
    return json.loads(r.stdout)


def parse_ssl_client(output, group):
    mark = re.search(r"^(?:Negotiated TLS1\.3 group|Negotiated group|Peer Temp Key|Server Temp Key):\s*(.+)$",
                     output, re.M)
    reported = mark[1].strip().split(",")[0].casefold() if mark else ""
    return ("Protocol version: TLSv1.3" in output and "Verification: OK" in output
            and "Verified peername: localhost" in output
            and reported == group.casefold())


def reverse(path, binary, group):
    with subprocess.Popen([binary, "-role", "server", "-group", group, "-cert", "server.pem",
                           "-key", "server.key"], cwd=path, stdin=subprocess.DEVNULL,
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True) as server:
        try:
            with selectors.DefaultSelector() as selector:
                selector.register(server.stdout, selectors.EVENT_READ)
                if not selector.select(timeout=6):
                    raise RuntimeError("Go server did not announce its loopback port")
                ready = json.loads(server.stdout.readline())
            client = call([
                "openssl", "s_client", "-connect", f"127.0.0.1:{ready['port']}", "-tls1_3",
                "-groups", group, "-ciphersuites", SUITE, "-servername", "localhost",
                "-verify_hostname", "localhost",
                "-verifyCAfile", "root.pem", "-no-CAfile", "-no-CApath", "-no-CAstore",
                "-verify_return_error", "-brief", "-no_ign_eof",
            ], cwd=path)
            output, error = server.communicate(timeout=8)
        finally:
            if server.poll() is None:
                server.kill()
                server.wait()
    obs = json.loads(output)
    transcript = client.stdout+client.stderr
    if server.returncode or client.returncode or not checked_success(obs, group, client=False):
        raise RuntimeError(f"reverse probe failed: {error}\n{output}\n{transcript}")
    if not parse_ssl_client(transcript, group):
        raise RuntimeError("OpenSSL's verification or group report did not match:\n"+transcript)
    return obs, transcript


def parse_summary(rows):
    blocks = defaultdict(dict)
    for row in rows:
        block = int(row["block"])
        group = row["group_name"]
        if block in blocks and group in blocks[block]:
            raise ValueError("duplicate group in block")
        blocks[block][group] = row
    if len(blocks) < 2 or any(set(pair) != {HYBRID, CLASSIC} for pair in blocks.values()):
        raise ValueError("need at least two complete pairs")
    pairs = list(blocks.values())
    delta = [int(p[HYBRID]["elapsed_ns"])-int(p[CLASSIC]["elapsed_ns"]) for p in pairs]
    rng = random.Random(SEED+1)
    boot = [median(rng.choices(delta, k=len(delta))) for _ in range(4000)]
    interval = quantiles(boot, n=40, method="inclusive")
    result = {
        "blocks": len(pairs), "seed": SEED, "bootstrap_resamples": len(boot),
        "groups": {}, "paired_latency_delta_ns": {
            "median": median(delta), "lower_percentile_2_5": interval[0],
            "upper_percentile_97_5": interval[-1],
            "min": min(delta), "max": max(delta),
        },
    }
    for group in (CLASSIC, HYBRID):
        entries = [p[group] for p in pairs]
        result["groups"][group] = {
            key: dict(median=median(numbers), min=min(numbers), max=max(numbers))
            for key in ("written", "read", "elapsed_ns")
            for numbers in [[int(entry[key]) for entry in entries]]
        }
    return result


def run_lab(binary, output, trials):
    if not 2 <= trials <= 1000:
        raise ValueError("pairs must be between 2 and 1000")
    rng = random.Random(SEED)
    positive, negative, reverse_rows, transcripts = [], [], [], []
    with TemporaryDirectory(prefix="tls47-") as scratch:
        path = Path(scratch)
        create_pki(path)
        with ssl_server(path, HYBRID) as (hybrid_port, errors), ssl_server(path, CLASSIC) as (classic_port, _):
            ports = {HYBRID: hybrid_port, CLASSIC: classic_port}
            for group in ports:
                for _ in range(5):
                    if not checked_success(go_client(path, binary, ports[group], group), group, client=True):
                        raise RuntimeError("failed warm-up")
            for block in range(trials):
                groups = [CLASSIC, HYBRID]
                rng.shuffle(groups)
                for position, group in enumerate(groups, 1):
                    obs = go_client(path, binary, ports[group], group)
                    if not checked_success(obs, group, client=True):
                        raise RuntimeError(f"failed measurement {block}: {obs}")
                    positive.append(dict(block=block, position=position, group_name=group, **obs))
            for case, args, category, contains in [
                ("hostname", (HYBRID, "wrong.example", "root.pem"), "hostname", ""),
                ("trust", (HYBRID, "localhost", "wrong.pem"), "trust", ""),
                ("no_common_group", (CLASSIC, "localhost", "root.pem"), "other", "handshake failure"),
            ]:
                obs = go_client(path, binary, hybrid_port, *args)
                if (obs["success"] or obs["category"] != category or obs["verified_chains"] or
                        contains not in obs["detail"].lower()):
                    raise RuntimeError(f"unexpected negative result: {case}: {obs}")
                negative.append(dict(case=case, **obs))
            if "no suitable key share" not in errors.read_text(encoding="utf-8").lower():
                raise RuntimeError("server did not corroborate the group mismatch")
        for group in (CLASSIC, HYBRID):
            obs, trace = reverse(path, binary, group)
            reverse_rows.append(dict(group_name=group, **obs))
            transcripts.append(f"=== {group} ===\n"+trace.strip())
    output.mkdir(parents=True, exist_ok=True)
    for name, rows in (("paired", positive), ("negative", negative), ("reverse", reverse_rows)):
        with (output/(name+".csv")).open("w", encoding="utf-8", newline="") as stream:
            writer = csv.DictWriter(stream, fieldnames=list(rows[0]), lineterminator="\n")
            writer.writeheader()
            writer.writerows(rows)
    (output/"summary.json").write_text(json.dumps(parse_summary(positive), indent=2)+"\n", encoding="utf-8")
    (output/"openssl-client.txt").write_text("\n\n".join(transcripts)+"\n", encoding="utf-8")
    go = call(["go", "version"])
    if go.returncode:
        raise RuntimeError("The Go version banner is unavailable")
    environment = {
        "openssl": call(["openssl", "version"]).stdout.strip(),
        "go": go.stdout.strip(),
        "python": platform.python_version(), "platform": platform.platform(),
        "cpu": next((row.split(":", 1)[1].strip() for row in Path("/proc/cpuinfo").read_text().splitlines()
                     if row.startswith("model name")), platform.machine()),
        "failed_group_server_diagnostic": "no suitable key share",
    }
    (output/"environment.json").write_text(json.dumps(environment, indent=2)+"\n", encoding="utf-8")
    print(f"{trials} measured pairs; {len(negative)} expected rejections; {len(reverse_rows)} reverse successes")


if __name__ == "__main__":
    args = argparse.ArgumentParser(description=__doc__)
    args.add_argument("--client", type=Path, required=True, help="compiled probe")
    args.add_argument("--out", type=Path, required=True)
    args.add_argument("--pairs", type=int, default=30)
    cfg = args.parse_args()
    run_lab(str(cfg.client.resolve()), cfg.out, cfg.pairs)
