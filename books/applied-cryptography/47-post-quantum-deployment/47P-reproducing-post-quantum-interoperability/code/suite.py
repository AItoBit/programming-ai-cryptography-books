"""Compare known-answer results from established OpenSSL and Java providers."""
import argparse
import csv
import gzip
import hashlib
import hmac
import json
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory

ROOT = Path(__file__).resolve().parents[1]
# DER OID content fields from RFC 9935 and RFC 9881. No parameters are present.
KEM_OID = bytes.fromhex("608648016503040402")
DSA_OID = bytes.fromhex("608648016503040312")


def tlv(tag, payload):
    size = len(payload)
    encoded = size.to_bytes(max(1, (size.bit_length()+7)//8), "big")
    length = encoded if size < 128 else bytes([0x80|len(encoded)])+encoded
    return bytes([tag])+length+payload


def pkcs8(key):
    return tlv(0x30, b"\x02\x01\x00"+tlv(0x30, tlv(6, KEM_OID))+tlv(4, tlv(4, key)))


def spki(key):
    return tlv(0x30, tlv(0x30, tlv(6, DSA_OID))+tlv(3, b"\x00"+key))


def run(argv, cwd):
    return subprocess.run(argv, cwd=cwd, stdin=subprocess.DEVNULL, capture_output=True,
                          timeout=20, check=False)


def checked(argv, cwd):
    result = run(argv, cwd)
    if result.returncode:
        raise RuntimeError(result.stderr.decode(errors="replace"))
    return result.stdout


def kem_case(row, java, work, *, short=False):
    encrypted = bytes.fromhex(row["c"])
    key = bytes.fromhex(row["dk"])
    expected = bytes.fromhex(row["expected"])
    if (len(key), len(encrypted), len(expected)) != (2400, 1088, 32):
        raise ValueError("fixture is not ML-KEM-768")
    (work/"priv.der").write_bytes(pkcs8(key))
    (work/"cipher").write_bytes(encrypted[:-1] if short else encrypted)
    # A fresh workspace per case prevents stale output from masking a failure.
    ossl = run(["openssl", "pkeyutl", "-decap", "-inkey", "priv.der", "-keyform", "DER",
                "-in", "cipher", "-secret", "ossl.bin"], work)
    jdk = run([*java, "decap", "priv.der", "cipher", "jdk.bin"], work)
    if short:
        openssl_output = work/"ossl.bin"
        rejected = ossl.returncode != 0 and (
            not openssl_output.exists() or openssl_output.stat().st_size == 0)
        if rejected and openssl_output.exists():
            print("OpenSSL rejected truncated input and left an empty output file")
        return str(rejected).lower(), str(
            jdk.returncode == 2 and not (work/"jdk.bin").exists()).lower()
    if ossl.returncode or jdk.returncode:
        raise RuntimeError(f"decapsulation error: {ossl.stderr!r} / {jdk.stderr!r}")
    return str(hmac.compare_digest((work/"ossl.bin").read_bytes(), expected)).lower(), str(
        hmac.compare_digest((work/"jdk.bin").read_bytes(), expected)).lower()


def signature_case(row, java, work, *, wrong_context=False):
    key, message, context, signature = (bytes.fromhex(row[k])
                                        for k in ("pk", "message", "context", "signature"))
    if len(key) != 1952 or len(signature) != 3309 or len(context) > 255:
        raise ValueError("fixture is not a pure ML-DSA-65 signature")
    if wrong_context:
        context = bytes([context[0] ^ 1])+context[1:] if context else b"other-context"
    (work/"pub.der").write_bytes(spki(key))
    for filename, value in (("message", message), ("context", context), ("signature", signature)):
        (work/filename).write_bytes(value)
    command = ["openssl", "pkeyutl", "-verify", "-pubin", "-inkey", "pub.der",
               "-keyform", "DER", "-in", "message", "-sigfile", "signature"]
    if context:
        command += ["-pkeyopt", "hexcontext-string:"+context.hex()]
    ossl = run(command, work)
    if ossl.returncode not in (0, 1) or not any(mark in (ossl.stdout+ossl.stderr) for mark in (b"Signature Verified Successfully", b"Signature Verification Failure")):
        raise RuntimeError(f"unexpected OpenSSL signature output: {ossl.stdout!r} {ossl.stderr!r}")
    jdk = checked([*java, "verify", "pub.der", "message", "context", "signature"], work).strip()
    if jdk not in (b"valid", b"invalid"):
        raise RuntimeError("unexpected Java signature output")
    return str(ossl.returncode == 0).lower(), str(jdk == b"valid").lower()


def main(args):
    with gzip.open(ROOT/"data/vectors.jsonl.gz", "rt", encoding="ascii") as stream:
        vectors = [json.loads(line) for line in stream]
    jar = args.jar.resolve()
    if hashlib.sha256(jar.read_bytes()).hexdigest() != "82cf3a2af766c3bc874f6d36b9f20a8b99a8f09762dc776e8a227a45d8daaafb":
        raise ValueError("Bouncy Castle jar does not match the pinned SHA-256")
    results = []
    with TemporaryDirectory(prefix="pqc-fixture-") as temp:
        scratch = Path(temp)
        checked([args.javac, "-cp", str(jar), "-d", str(scratch), str(ROOT/"code/Provider.java")], scratch)
        java = [args.java, "-cp", str(scratch)+":"+str(jar), "Provider"]
        for row in vectors:
            case = scratch/f"{row['kind']}-{row['tcId']}"
            case.mkdir()
            if row["kind"] == "kem":
                expected = "true"
                actual = kem_case(row, java, case)
            else:
                expected = str(row["expected"]).lower()
                actual = signature_case(row, java, case)
            results.append((row["kind"], row["tcId"], expected, *actual))
        for label, row, check, kwargs, expect in [
            ("short-ciphertext", vectors[0], kem_case, {"short": True}, "true"),
            ("wrong-context", next(r for r in vectors if r["kind"] == "dsa" and r["expected"]),
             signature_case, {"wrong_context": True}, "false"),
        ]:
            case = scratch/label
            case.mkdir()
            results.append((label, row["tcId"], expect, *check(row, java, case, **kwargs)))
    with args.output.open("w", newline="") as output:
        writer = csv.writer(output, lineterminator="\n")
        writer.writerow(["kind", "tcId", "expected", "openssl", "java"])
        writer.writerows(results)
    mismatch = [r for r in results if not (r[2] == r[3] == r[4])]
    print(f"{len(results)-len(mismatch)}/{len(results)} agreed with expected results on both paths")
    if mismatch:
        raise SystemExit(f"mismatches: {mismatch}")


if __name__ == "__main__":
    cli = argparse.ArgumentParser()
    cli.add_argument("--jar", required=True, type=Path)
    cli.add_argument("--java", default="java")
    cli.add_argument("--javac", default="javac")
    cli.add_argument("--output", required=True, type=Path)
    main(cli.parse_args())
