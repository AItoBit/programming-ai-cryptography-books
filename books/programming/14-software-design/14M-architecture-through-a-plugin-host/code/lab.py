import csv
import hashlib
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
plugins = ROOT / "data/plugins"
evidence = ROOT / "evidence"


def main():
    host = Path(sys.argv[1])
    binaries = evidence / "plugins"
    binaries.mkdir(exist_ok=True)
    for source in sorted(plugins.glob("*.wat")):
        module = binaries / (source.stem + ".wasm")
        subprocess.run([host, "pack", source, module], check=True)
        assert module.read_bytes().startswith(b"\x00asm")
    fixed = (ROOT / "data/scene.pgm").read_text()
    checks = [
        (1, "legacy", "legacy", 0, fixed, ""),
        (2, "legacy", "legacy", 0, fixed, ""),
        (2, "legacy", "legacy", 7, fixed, ""),
        (1, "modern", "modern", 0, "", "unsupported ABI"),
        (2, "modern", "modern", 0, fixed, ""),
        (2, "modern", "modern", 7, "P2\n3 2\n255\n10 20 30\n30 40 50\n", ""),
        (2, "palette", "extended_palette", 0, "", "capability is unavailable"),
        (2, "legacy", "extended_palette", 0, "", "imports are unavailable"),
        (2, "legacy", "large_buffer", 0, "", "module did not fit runtime limits"),
        (2, "legacy", "long_calculation", 0, "", "execution fuel exhausted"),
        (2, "legacy", "out_of_range", 0, "", "pixel outside intensity range"),
        (2, "legacy", "modern", 0, "", "entry point type does not match ABI"),
        (2, "legacy", "legacy", 101, "", "strength is out of range"),
    ]
    archive = binaries / "legacy.wasm"
    legacy_hash = hashlib.sha256(archive.read_bytes()).hexdigest()
    with (evidence / "runs.csv").open("w", newline="") as f:
        w = csv.writer(f)
        w.writerow(["host", "manifest", "plugin", "strength", "status", "stdout", "diagnostic"])
        for revision, spec, program, strength, output, diagnostic in checks:
            p = subprocess.run([host, "render", str(revision), plugins / f"{spec}.txt",
                                binaries / f"{program}.wasm", str(strength)],
                               text=True, capture_output=True, timeout=10)
            want = (65, "", diagnostic + "\n") if diagnostic else (0, output, "")
            assert (p.returncode,p.stdout,p.stderr) == want, (program,p)
            w.writerow([revision,spec,program,strength,p.returncode,p.stdout,p.stderr.strip()])
    assert legacy_hash == hashlib.sha256(archive.read_bytes()).hexdigest()
    print("legacy plugin SHA-256", legacy_hash)
    print("5 exact render comparisons and 8 typed policy refusals passed")


if __name__ == "__main__":
    main()
