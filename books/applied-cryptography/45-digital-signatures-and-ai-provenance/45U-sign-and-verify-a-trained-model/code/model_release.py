"""Train a two-feature perceptron and verify an exact-byte release."""
from __future__ import annotations

import argparse
import csv
from dataclasses import dataclass
import json
from pathlib import Path

from cryptography.exceptions import InvalidSignature
from cryptography.hazmat.primitives.asymmetric.ed25519 import (
    Ed25519PrivateKey,
    Ed25519PublicKey,
)

SCHEMA = "aitobit.linear-binary.v1"
MAX_MODEL_BYTES = 4096
MAX_COEFFICIENT = 1_000_000
DATA = Path(__file__).resolve().parents[1] / "data"


class ReleaseError(ValueError):
    """A release was refused before a model could be returned."""


class SignatureError(ReleaseError):
    """The envelope or its authentication is invalid."""


class SchemaError(ReleaseError):
    """Authenticated bytes do not encode a supported model."""


@dataclass(frozen=True)
class Model:
    weights: tuple[int, int]
    bias: int

    def predict(self, x1: int, x2: int) -> int:
        score = self.weights[0] * x1 + self.weights[1] * x2 + self.bias
        return 1 if score >= 0 else -1


def train(rows: tuple[tuple[int, int, int], ...], epochs: int = 4) -> Model:
    """Use a fixed order, unit steps and the nonnegative-score tie rule."""
    model = Model((0, 0), 0)
    for _ in range(epochs):
        for x1, x2, label in rows:
            if model.predict(x1, x2) != label:
                w1, w2 = model.weights
                model = Model((w1 + label * x1, w2 + label * x2),
                              model.bias + label)
    return model


def read_training(path: Path) -> tuple[tuple[int, int, int], ...]:
    with path.open(encoding="utf-8", newline="") as stream:
        reader = csv.DictReader(stream)
        if reader.fieldnames != ["x1", "x2", "label"]:
            raise ValueError("expected the x1,x2,label header")
        rows = []
        for row in reader:
            if set(row) != {"x1", "x2", "label"}:
                raise ValueError("unexpected training columns")
            x1, x2, label = int(row["x1"]), int(row["x2"]), int(row["label"])
            if x1 not in (0, 1) or x2 not in (0, 1) or label not in (-1, 1):
                raise ValueError("expected binary features and a signed label")
            rows.append((x1, x2, label))
    return tuple(rows)


def encode_model(model: Model) -> bytes:
    """Produce one reproducible spelling for this particular producer."""
    payload = {"schema": SCHEMA, "weights": model.weights, "bias": model.bias}
    return (json.dumps(payload, sort_keys=True, separators=(",", ":")) +
            "\n").encode("utf-8")


def unique_object(pairs: list[tuple[str, object]]) -> dict[str, object]:
    obj: dict[str, object] = {}
    for key, value in pairs:
        if key in obj:
            raise SchemaError("duplicate JSON member")
        obj[key] = value
    return obj


def reject_number(token: str) -> None:
    raise SchemaError(f"unsupported numeric literal: {token[:24]}")


def coefficient(value: object) -> bool:
    # Exact type prevents bool from passing the integer check.
    return type(value) is int and -MAX_COEFFICIENT <= value <= MAX_COEFFICIENT


def parse_model(payload: bytes) -> Model:
    try:
        obj = json.loads(payload.decode("utf-8"), object_pairs_hook=unique_object,
                         parse_float=reject_number, parse_constant=reject_number)
    except SchemaError:
        raise
    except (ValueError, RecursionError) as exc:
        raise SchemaError("expected a UTF-8 JSON object") from exc
    if type(obj) is not dict or set(obj) != {"schema", "weights", "bias"}:
        raise SchemaError("expected the schema, weights and bias members")
    if obj["schema"] != SCHEMA:
        raise SchemaError("unsupported schema version")
    weights = obj["weights"]
    if type(weights) is not list or len(weights) != 2:
        raise SchemaError("expected exactly two weights")
    if not all(coefficient(w) for w in [*weights, obj["bias"]]):
        raise SchemaError("coefficients must be bounded integers")
    return Model((weights[0], weights[1]), obj["bias"])


def verify_release(payload: bytes, signature: bytes, trusted_key: bytes) -> Model:
    """Authenticate the same immutable bytes subsequently passed to the parser."""
    if len(payload) > MAX_MODEL_BYTES:
        raise ReleaseError("model exceeds the byte limit")
    if len(signature) != 64 or len(trusted_key) != 32:
        raise SignatureError("expected a 64-byte signature and a 32-byte key")
    try:
        public_key = Ed25519PublicKey.from_public_bytes(trusted_key)
        public_key.verify(signature, payload)
    except (ValueError, InvalidSignature) as exc:
        raise SignatureError("signature rejected by the trusted key") from exc
    return parse_model(payload)


def read_bounded(path: Path, limit: int) -> bytes:
    """Read no more than limit plus one bytes to detect an oversized file."""
    with path.open("rb") as stream:
        data = stream.read(limit + 1)
    if len(data) > limit:
        raise ReleaseError(f"{path.name} exceeds the {limit}-byte limit")
    return data


def make_demo() -> tuple[bytes, bytes, bytes]:
    payload = encode_model(train(read_training(DATA / "training.csv")))
    key = Ed25519PrivateKey.generate()
    return payload, key.sign(payload), key.public_key().public_bytes_raw()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    sub = parser.add_subparsers(dest="action", required=True)
    sub.add_parser("demo", help="train and sign using an in-memory disposable key")
    verify = sub.add_parser("verify", help="verify using a public key you trust")
    verify.add_argument("model", type=Path)
    verify.add_argument("signature", type=Path)
    verify.add_argument("trusted_key", type=Path)
    args = parser.parse_args()
    try:
        if args.action == "demo":
            payload, signature, trusted_key = make_demo()
        else:
            payload = read_bounded(args.model, MAX_MODEL_BYTES)
            signature = read_bounded(args.signature, 64)
            trusted_key = read_bounded(args.trusted_key, 32)
        model = verify_release(payload, signature, trusted_key)
    except (OSError, ReleaseError) as exc:
        parser.exit(1, f"Rejected: {exc}\n")
    print(f"Accepted: weights={model.weights}, bias={model.bias}")
    print("Predictions at (0,0), (0,1), (1,0), (1,1):",
          [model.predict(a, b) for a, b in ((0, 0), (0, 1), (1, 0), (1, 1))])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
