"""Runnable solutions for the four numbered exercises."""
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey

from model_release import (
    DATA, Model, SchemaError, SignatureError, encode_model, make_demo,
    parse_model, read_training, train, verify_release,
)


def training_trace() -> tuple[list[Model], list[int]]:
    rows = read_training(DATA / "training.csv")
    snapshots = [train(rows, epochs) for epochs in range(5)]
    model = snapshots[-1]
    return snapshots, [model.predict(x1, x2) for x1, x2, _ in rows]


def newline_mutation() -> tuple[bool, str]:
    payload, signature, trusted_key = make_demo()
    changed = payload[:-1] + b" "
    same_model = parse_model(changed) == parse_model(payload)
    try:
        verify_release(changed, signature, trusted_key)
    except SignatureError:
        return same_model, "signature rejected"
    raise AssertionError("the changed release was accepted")


def signed_wrong_schema() -> str:
    payload = encode_model(Model((1, 1), -1)).replace(b'"bias":-1', b'"bias":true')
    key = Ed25519PrivateKey.generate()
    signature, trusted_key = key.sign(payload), key.public_key().public_bytes_raw()
    key.public_key().verify(signature, payload)
    try:
        verify_release(payload, signature, trusted_key)
    except SchemaError:
        return "valid signature, schema rejected"
    raise AssertionError("the Boolean bias was accepted")


def independent_keys() -> str:
    payload, signature, trusted_key = make_demo()
    unrelated = Ed25519PrivateKey.generate().public_key().public_bytes_raw()
    model = verify_release(payload, signature, trusted_key)
    assert model == Model((1, 1), -1)
    try:
        verify_release(payload, signature, unrelated)
    except SignatureError:
        return "expected key accepted, unrelated key rejected"
    raise AssertionError("the unrelated key was accepted")


if __name__ == "__main__":
    for solution in (training_trace, newline_mutation, signed_wrong_schema, independent_keys):
        print(f"{solution.__name__}: {solution()}")
