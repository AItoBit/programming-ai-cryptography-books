"""Collect and validate both benchmark traces on one explicitly selected GPU."""
import argparse
import hashlib
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile


def collect(root, run_id, metadata, cuda, triton, validate):
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_-]*", run_id):
        raise ValueError("run ID must be a path-safe identifier")
    root.mkdir(parents=True, exist_ok=True)
    destination = root / run_id
    if os.path.lexists(destination):
        raise FileExistsError(f"run already exists: {destination}")

    staging = Path(tempfile.mkdtemp(prefix=f".{run_id}-partial-", dir=root))
    csv_files = ("metadata-before.csv", "cuda.csv", "triton.csv", "metadata-after.csv")
    try:
        for command, filename in zip((metadata, cuda, triton, metadata), csv_files, strict=True):
            argv = [*command, run_id] if filename in ("cuda.csv", "triton.csv") else command
            with (staging / filename).open("wb") as output:
                subprocess.run(argv, stdout=output, check=True)
        subprocess.run([*validate, str(staging / "cuda.csv"), str(staging / "triton.csv")], check=True)
        lines = [f"{hashlib.sha256((staging / name).read_bytes()).hexdigest()}  {name}\n"
                 for name in csv_files]
        (staging / "SHA256SUMS").write_text("".join(lines), encoding="ascii")
        # Staging and output share a parent. An already completed bundle is nonempty,
        # so renaming a second directory onto it cannot overwrite it.
        staging.rename(destination)
    except (OSError, subprocess.CalledProcessError):
        print(f"Incomplete capture retained in {staging}", file=sys.stderr)
        raise
    return destination


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output_root", type=Path)
    parser.add_argument("run_id")
    parser.add_argument("gpu_uuid", help="physical GPU UUID starting with GPU-")
    parser.add_argument("cuda_bench", type=Path, help="path to the built executable")
    args = parser.parse_args()
    if not re.fullmatch(r"GPU-[0-9a-fA-F]{8}(?:-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}", args.gpu_uuid):
        parser.error("specify one physical GPU by its full GPU UUID")
    os.environ["CUDA_VISIBLE_DEVICES"] = args.gpu_uuid
    output_root = args.output_root.resolve()
    cuda_bench = args.cuda_bench.resolve()
    os.chdir(Path(__file__).resolve().parent.parent)
    metadata = ["nvidia-smi", "-i", args.gpu_uuid, "--format=csv",
                "--query-gpu=name,uuid,driver_version,power.limit,clocks.sm,clocks.mem"]
    destination = collect(output_root, args.run_id, metadata, [str(cuda_bench)],
                          [sys.executable, "-B", "code/triton_bench.py"],
                          ["Rscript", "code/validate_run.R"])
    print(f"Validated GPU capture: {destination}")


if __name__ == "__main__":
    main()
