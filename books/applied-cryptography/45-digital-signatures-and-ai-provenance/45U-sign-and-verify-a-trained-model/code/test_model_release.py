import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey

from exercises import independent_keys, newline_mutation, signed_wrong_schema, training_trace
from model_release import (
    DATA, MAX_MODEL_BYTES, Model, ReleaseError, SchemaError, SignatureError,
    encode_model, make_demo, parse_model, read_bounded, verify_release,
)


class ModelReleaseTests(unittest.TestCase):
    def setUp(self):
        self.key = Ed25519PrivateKey.generate()
        self.trusted = self.key.public_key().public_bytes_raw()

    def authorize(self, payload):
        return verify_release(payload, self.key.sign(payload), self.trusted)

    def test_training_and_tie(self):
        trace, labels = training_trace()
        self.assertEqual(trace, [
            Model((0, 0), 0), Model((0, 1), 0), Model((1, 1), 0),
            Model((1, 1), -1), Model((1, 1), -1),
        ])
        self.assertEqual(labels, [-1, 1, 1, 1])
        self.assertEqual(trace[-1].predict(0, 1), 1)

    def test_signed_roundtrip(self):
        model = Model((1, 1), -1)
        expected = b'{"bias":-1,"schema":"aitobit.linear-binary.v1","weights":[1,1]}\n'
        self.assertEqual(encode_model(model), expected)
        self.assertEqual(self.authorize(expected), model)

    def test_committed_bundle(self):
        path = DATA / "model.json"
        payload = read_bounded(path, MAX_MODEL_BYTES)
        signature = read_bounded(DATA / "model.ed25519", 64)
        trusted_key = read_bounded(DATA / "demo-public-key.ed25519", 32)
        self.assertEqual(payload, encode_model(training_trace()[0][-1]))
        self.assertEqual(verify_release(payload, signature, trusted_key), Model((1, 1), -1))

    def test_changed_byte_same_model(self):
        self.assertEqual(newline_mutation(), (True, "signature rejected"))

    def test_changed_coefficient_never_reaches_parser(self):
        payload, signature, key = make_demo()
        changed = payload.replace(b'[1,1]', b'[1,2]')
        self.assertNotEqual(payload, changed)
        with patch("model_release.parse_model") as decoder:
            with self.assertRaises(SignatureError):
                verify_release(changed, signature, key)
            decoder.assert_not_called()

    def test_signed_wrong_schema(self):
        self.assertEqual(signed_wrong_schema(), "valid signature, schema rejected")

    def test_wrong_key(self):
        self.assertEqual(independent_keys(), "expected key accepted, unrelated key rejected")

    def test_schema_matrix(self):
        base = {"weights": [0, 1], "schema": "aitobit.linear-binary.v1", "bias": 0}
        cases = [
            [], {"weights": [1, 2]}, dict(base, extra=0), dict(base, schema="v2"),
            dict(base, weights=[1]), dict(base, weights=[1, 2, 3]),
            dict(base, weights="1,2"), dict(base, weights=[False, 1]),
            dict(base, bias=1.0), dict(base, bias=float("nan")), dict(base, bias=float("inf")),
            dict(base, bias=-1_000_001), dict(base, bias=1_000_001),
        ]
        for case in cases:
            with self.subTest(case=case):
                with self.assertRaises(SchemaError):
                    self.authorize(json.dumps(case).encode("utf-8"))
        for payload in (b"\xff", b'{"x":0,"x":1}', b"{", b"[" * 1500 + b"]" * 1500):
            with self.subTest(length=len(payload)):
                with self.assertRaises(SchemaError):
                    self.authorize(payload)
        for lower, upper in ((-1_000_000, 1_000_000), (1_000_000, -1_000_000)):
            self.assertEqual(self.authorize(encode_model(Model((lower, upper), 0))),
                             Model((lower, upper), 0))

    def test_preflight_limits(self):
        payload, signature, key = make_demo()
        with patch("model_release.parse_model") as decoder:
            for args in ((payload, signature[:-1], key), (payload, signature, key[:-1]),
                         (b"x" * (MAX_MODEL_BYTES + 1), signature, key)):
                with self.subTest(lengths=tuple(map(len, args))):
                    with self.assertRaises(ReleaseError):
                        verify_release(*args)
            decoder.assert_not_called()
        self.assertEqual(parse_model(payload.ljust(MAX_MODEL_BYTES)), Model((1, 1), -1))
        self.assertEqual(self.authorize(payload.ljust(MAX_MODEL_BYTES)), Model((1, 1), -1))
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "input"
            path.write_bytes(b"abcd")
            self.assertEqual(read_bounded(path, 4), b"abcd")
            with self.assertRaises(ReleaseError):
                read_bounded(path, 3)

    def test_rfc8032_test1(self):
        seed = bytes.fromhex("9d61b19deffd5a60ba844af492ec2cc4"
                             "4449c5697b326919703bac031cae7f60")
        public = bytes.fromhex("d75a980182b10ab7d54bfed3c964073a"
                               "0ee172f3daa62325af021a68f707511a")
        signature = bytes.fromhex("e5564300c360ac729086e2cc806e828a"
                                  "84877f1eb8e5d974d873e06522490155"
                                  "5fb8821590a33bacc61e39701cf9b46b"
                                  "d25bf5f0595bbe24655141438e7a100b")
        key = Ed25519PrivateKey.from_private_bytes(seed)
        self.assertEqual(key.public_key().public_bytes_raw(), public)
        self.assertEqual(key.sign(b""), signature)
        key.public_key().verify(signature, b"")
        with self.assertRaises(SchemaError):
            verify_release(b"", signature, public)


if __name__ == "__main__":
    unittest.main()
