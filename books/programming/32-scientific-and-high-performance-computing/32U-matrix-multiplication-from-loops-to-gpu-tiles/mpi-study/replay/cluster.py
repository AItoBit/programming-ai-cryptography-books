"""Run two GNU/Linux kernels connected only through a local virtual link."""

import hashlib
import io
import os
import queue
import socket
import subprocess as sp
import sys
import threading
import time
from pathlib import Path as P

from elftools.elf.elffile import ELFFile


def mkimage(reps):
    """Write a newc archive containing one solver, its shared libraries and a small Linux init."""
    image = bytearray()

    def add(name, d=b"", mode=0o100755):
        vals = [len(image) + 1, mode, 0, 0, 1, 1, len(d), 0, 0, 0, 0, len(name) + 1, 0]
        image.extend(
            ("070701" + "".join(f"{v:08x}" for v in vals) + name + "\x00").encode()
        )
        image.extend(b"\x00" * (-len(image) % 4))
        image.extend(d)
        image.extend(b"\x00" * (-len(image) % 4))

    for name in ["dev", "bin", "mods", "proc", "tmp", "sys", "lib", "etc"]:
        add(name, mode=0o40755)
    add("lib64", b"lib", 0o120777)
    add("bin/sh", b"busybox", 0o120777)
    add("init", P("init").read_text().replace("REPS", str(reps)).encode())
    add("bin/launch", P("launch").read_text().encode())
    add("etc/hosts", b"127.0.0.1 localhost\n10.1.0.1 node1\n10.1.0.2 node2\n")
    add("etc/passwd", b"root:x:0:0:root:/tmp:/bin/sh\n")
    add("etc/group", b"root:x:0:\n")
    add("etc/nsswitch.conf", b"hosts: files\n")
    for p in P("mods").glob("*.ko"):
        add(p.as_posix(), p.read_bytes())
    add("bin/busybox", P("bin/busybox").read_bytes())
    libs = set()

    def elf(name, path):
        """Resolve the binary's shared library dependencies by their recorded SONAMEs."""
        d = path.read_bytes()
        add(name, d)
        e = ELFFile(io.BytesIO(d))
        for t in e.get_section_by_name(".dynamic").iter_tags("DT_NEEDED"):
            if t.needed in libs:
                continue
            libs.add(t.needed)
            elf(
                "lib/" + t.needed,
                min(P("lib").glob(t.needed + "*"), key=lambda x: len(x.name)),
            )

    for name in ["bin/mpiexec.hydra", "bin/hydra_pmi_proxy", "bin/solver"]:
        elf(name, P(name))
    if "ld-linux-x86-64.so.2" not in libs:
        add("lib/ld-linux-x86-64.so.2", P("lib/ld-linux-x86-64.so.2").read_bytes())
    add("TRAILER!!!")
    import gzip

    P("pair.cpio").write_bytes(gzip.compress(image, compresslevel=1, mtime=0))
    print(
        "initramfs",
        len(image),
        "solver sha256",
        hashlib.sha256(P("bin/solver").read_bytes()).hexdigest(),
        flush=True,
    )


def run(reps):
    """Launch two guests and extract CSV only when the run exits cleanly."""
    with socket.socket() as s:
        s.bind(("127.0.0.1", 0))
        addr = f"127.0.0.1:{s.getsockname()[1]}"
    lines = queue.Queue()
    guests = {}
    rows = []

    def read(n, p):
        for line in p.stdout:
            lines.put((n, line.decode("utf8", "replace").rstrip()))
        lines.put((n, f"CLOSED: {p.wait()}"))

    try:
        for n in [1, 2]:
            args = [
                os.environ.get("QEMU", "qemu-system-x86_64"),
                "-accel",
                "tcg",
                "-cpu",
                "max",
                "-smp",
                "1",
                "-m",
                "256",
                "-nodefaults",
                "-display",
                "none",
                "-serial",
                "stdio",
                "-no-reboot",
                "-kernel",
                "vmlinuz",
                "-initrd",
                "pair.cpio",
                "-append",
                f"console=ttyS0 quiet panic=1 nodenum={n}",
                "-netdev",
                "socket,id=nic," + ("listen=" if n == 1 else "connect=") + addr,
                "-device",
                f"virtio-net-pci,netdev=nic,mac=52:54:00:aa:bb:0{n},romfile=",
            ]
            if "QEMU_BIOS" in os.environ:
                args[1:1] = ["-L", os.environ["QEMU_BIOS"]]
            p = sp.Popen(
                args,
                stdin=sp.PIPE,
                stdout=sp.PIPE,
                stderr=sp.STDOUT,
                creationflags=getattr(sp, "CREATE_NO_WINDOW", 0),
            )
            guests[n] = p
            threading.Thread(target=read, args=(n, p), daemon=True).start()
            if n == 1:
                time.sleep(0.6)
        code = 1
        while True:
            n, line = lines.get(timeout=90)
            print(f"[{n}] {line}", flush=True)
            if n == 1 and line.startswith(("ranks,hosts,", "2,2,64,64,")):
                rows.append(line)
            if line.startswith("SOLVER_EXIT "):
                code = int(line.split()[-1])
                break
            if line.startswith("CLOSED:") and n == 1:
                break
        if code == 0:
            if len(rows) != 1 + 4 * reps:
                raise RuntimeError("Missing two-host records")
            P("rerun.csv").write_text(
                "\n".join(rows) + "\n", encoding="ascii", newline="\n"
            )
        return code
    finally:
        for p in guests.values():
            if p.poll() is None:
                p.terminate()
            p.wait(timeout=5)


if __name__ == "__main__":
    reps = int(sys.argv[1]) if len(sys.argv) > 1 else 8
    mkimage(reps)
    raise SystemExit(run(reps))
