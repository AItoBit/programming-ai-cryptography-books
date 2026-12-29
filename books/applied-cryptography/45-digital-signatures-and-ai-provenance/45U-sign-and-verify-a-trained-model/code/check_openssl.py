"""Verify the committed Ed25519 fixture with the OpenSSL command-line verifier."""
from pathlib import Path
import subprocess
import tempfile

from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PublicKey
from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat

from model_release import DATA, read_bounded


def main():
    raw_key = read_bounded(DATA / "demo-public-key.ed25519", 32)
    key = Ed25519PublicKey.from_public_bytes(raw_key)
    with tempfile.TemporaryDirectory() as tmp:
        pem = Path(tmp) / "key.pem"
        pem.write_bytes(key.public_bytes(Encoding.PEM, PublicFormat.SubjectPublicKeyInfo))
        subprocess.run(
            ["openssl", "pkeyutl", "-verify", "-pubin", "-inkey", str(pem), "-rawin",
             "-in", str(DATA / "model.json"), "-sigfile", str(DATA / "model.ed25519")],
            check=True,
        )


if __name__ == "__main__":
    main()
