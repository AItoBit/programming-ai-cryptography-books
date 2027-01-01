"""Check a local public-key Sigstore bundle and the graph's version bindings."""
import argparse
import base64
import binascii
import hashlib
import json
from pathlib import Path
import re

from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import ec

MAX = 1_000_000
BUNDLE_TYPE = "application/vnd.dev.sigstore.bundle.v0.3+json"
KEY_RE = re.compile(r"[a-z][a-z0-9-]{0,31}\Z")
DIGEST_RE = re.compile(r"[0-9a-f]{64}\Z")


class InvalidGraph(ValueError):
    pass


def fields(obj, names):
    if not isinstance(obj, dict) or set(obj) != set(names):
        raise InvalidGraph(f"expected fields {' '.join(names)}")
    return obj


def parse(raw):
    if len(raw) > MAX:
        raise InvalidGraph("fixture exceeds size limit")

    def unique(pairs):
        values = dict(pairs)
        if len(values) != len(pairs):
            raise InvalidGraph("duplicate JSON key")
        return values

    return json.loads(raw.decode("utf-8"), object_pairs_hook=unique)


def artifact(raw):
    a = fields(raw, ("name", "version", "sha256"))
    if (not isinstance(a["name"], str) or not KEY_RE.fullmatch(a["name"])
            or type(a["version"]) is not int or not 1 <= a["version"] <= 2**31 - 1
            or not isinstance(a["sha256"], str) or not DIGEST_RE.fullmatch(a["sha256"])):
        raise InvalidGraph("invalid artifact reference")
    return a


def local_signature(payload, bundle_raw, trusted_key):
    if len(payload) > MAX:
        raise InvalidGraph("fixture exceeds size limit")
    bundle = fields(parse(bundle_raw), ("mediaType", "messageSignature", "verificationMaterial"))
    if bundle["mediaType"] != BUNDLE_TYPE:
        raise InvalidGraph("wrong bundle type")
    # This profile has an out-of-band public key and no certificate or service evidence.
    fields(bundle["verificationMaterial"], ("publicKey",))
    signature = fields(bundle["messageSignature"], ("messageDigest", "signature"))
    digest = fields(signature["messageDigest"], ("algorithm", "digest"))
    if digest["algorithm"] != "SHA2_256":
        raise InvalidGraph("unsupported message digest")
    if base64.b64decode(digest["digest"], validate=True) != hashlib.sha256(payload).digest():
        raise InvalidGraph("bundle digest mismatch")
    key = serialization.load_pem_public_key(trusted_key)
    if not isinstance(key, ec.EllipticCurvePublicKey) or not isinstance(key.curve, ec.SECP256R1):
        raise InvalidGraph("expected configured P-256 key")
    key.verify(base64.b64decode(signature["signature"], validate=True), payload, ec.ECDSA(hashes.SHA256()))


def decision(payload, bundle, key, policy):
    try:
        local_signature(payload, bundle, key)
    except (InvalidGraph, InvalidSignature, ValueError, TypeError, binascii.Error, RecursionError):
        return "signature-failure"
    try:
        p = fields(parse(policy), ("model", "dataset"))
        expected_model, expected_data = artifact(p["model"]), artifact(p["dataset"])
        graph = fields(parse(payload), ("schema", "model", "dataset", "reports"))
        if type(graph["schema"]) is not int or graph["schema"] != 1:
            raise InvalidGraph("wrong schema")
        model, dataset = artifact(graph["model"]), artifact(graph["dataset"])
        reports = graph["reports"]
        if not isinstance(reports, list) or not 1 <= len(reports) <= 128:
            raise InvalidGraph("expected one to 128 report vertices")
        checks = []
        seen = set()
        for raw in reports:
            report = fields(raw, ("id", "model", "dataset", "metric", "value_basis_points"))
            rid = report["id"]
            if not isinstance(rid, str) or not KEY_RE.fullmatch(rid) or rid in seen:
                raise InvalidGraph("invalid or duplicate report identifier")
            seen.add(rid)
            value = report["value_basis_points"]
            if report["metric"] != "accuracy" or type(value) is not int or not 0 <= value <= 10000:
                raise InvalidGraph("invalid metric")
            checks.append(artifact(report["model"]) == model and artifact(report["dataset"]) == dataset)
    except (InvalidGraph, ValueError, UnicodeError, RecursionError):
        return "malformed"
    return "accepted" if model == expected_model and dataset == expected_data and all(checks) else "stale"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for field in ("graph", "bundle", "key", "policy"):
        parser.add_argument(field, type=Path)
    args = parser.parse_args()
    result = decision(*(getattr(args, f).read_bytes() for f in ("graph", "bundle", "key", "policy")))
    print(result)
    raise SystemExit(0 if result == "accepted" else 1)
