"""Build the same guest filesystem from public Debian binary packages."""

import hashlib
import io
import json
import shutil
import subprocess
import sys
import tarfile
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path as P


def fetch(row):
    folder = P("deb")
    folder.mkdir(exist_ok=True)
    name, sha256 = row
    path = folder / P(name).name
    if not path.is_file():
        with urllib.request.urlopen(
            "https://deb.debian.org/debian/" + name
        ) as response:
            path.write_bytes(response.read())
    data = path.read_bytes()
    if hashlib.sha256(data).hexdigest() != sha256:
        raise ValueError("SHA256 mismatch in " + name)
    # Unpack the data tarball of an ar-format deb. Ignore maintainer scripts.
    if data[:8] != b"!<arch>\n":
        raise ValueError(name)
    idx = 8
    while idx < len(data):
        size = int(data[idx + 48 : idx + 58])
        if data[idx : idx + 5] == b"data.":
            return data[idx + 60 : idx + 60 + size]
        idx += 60 + size + size % 2
    raise ValueError("Missing data archive")


def extract(data):
    with tarfile.open(fileobj=io.BytesIO(data), mode="r|*") as tar:
        for t in tar:
            if not t.isfile():
                continue
            name = P(t.name).name
            if name.startswith("vmlinuz-"):
                out = P("vmlinuz")
            elif name.endswith(".ko") and name.startswith(
                ("virtio", "net", "failover", "crc32", "libcrc")
            ):
                out = P("mods") / name
            elif (
                name in ("hydra_pmi_proxy", "mpiexec.hydra")
                or t.name == "./bin/busybox"
            ):
                out = P("bin") / name
            elif name.endswith(".h") and "mpich/" in t.name:
                out = P("inc") / name
            elif (
                ".so" in name and "/lib/" in t.name and name.startswith(("ld-", "lib"))
            ):
                out = P("lib") / name
            else:
                continue
            out.parent.mkdir(exist_ok=True)
            out.write_bytes(tar.extractfile(t).read())


if __name__ == "__main__":
    with ThreadPoolExecutor(4) as pool:
        for data in pool.map(fetch, json.loads(P("packages.json").read_text())):
            extract(data)
    shutil.copyfile(next(P("lib").glob("libmpich.so.12.*")), "lib/libmpich.so")
    src = sys.argv[1] if len(sys.argv) > 1 else "../src/solver.cpp"
    subprocess.run(
        [
            sys.executable,
            "-m",
            "ziglang",
            "c++",
            "-target",
            "x86_64-linux-gnu.2.36",
            "-O3",
            "-ffp-contract=off",
            "-std=c++17",
            "-DMPICH_SKIP_MPICXX",
            "-Iinc",
            src,
            "-Llib",
            "-lmpich",
            "-o",
            "bin/solver",
        ],
        check=True,
    )
