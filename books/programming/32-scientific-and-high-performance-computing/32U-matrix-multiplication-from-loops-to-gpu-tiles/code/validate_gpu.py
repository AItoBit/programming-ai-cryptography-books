"""Build and validate both CUDA kernels, preserving one directory per run."""

import argparse
from pathlib import Path
import subprocess
import sys


def run(command, logfile):
    print(f"Writing {logfile}", flush=True)
    with logfile.open("w", encoding="utf-8") as log:
        subprocess.run(command, stdout=log, stderr=subprocess.STDOUT, check=True)


def validate(directory, architecture, nvcc, sanitizer):
    code = Path(__file__).resolve().parent
    directory = directory.resolve()
    directory.mkdir(parents=True)
    binary = directory / "tiled"

    run([nvcc, "--version"], directory / "compiler.log")
    build = [nvcc, "-std=c++17", "-O2", "-lineinfo", f"-arch={architecture}",
             str(code / "tiled.cu"), "-o", str(binary)]
    (directory / "build-command.txt").write_text(
        "\n".join(build) + "\n", encoding="utf-8"
    )
    run(build, directory / "compile.log")
    run([str(binary)], directory / "correctness.log")

    if sanitizer:
        for tool in ("memcheck", "synccheck", "racecheck"):
            run([sanitizer, "--tool", tool, "--error-exitcode", "3", str(binary)],
                directory / f"{tool}.log")

    benchmark = directory / "benchmark.log"
    run([str(binary), "--benchmark"], benchmark)
    run([sys.executable, str(code / "timing.py"), str(benchmark)],
        directory / "summary.log")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="new directory for all logs")
    parser.add_argument("--arch", default="sm_80", help="target architecture")
    parser.add_argument("--nvcc", default="nvcc", help="CUDA compiler")
    parser.add_argument("--sanitizer", help="optional path to Compute Sanitizer")
    args = parser.parse_args()
    try:
        validate(args.directory, args.arch, args.nvcc, args.sanitizer)
    except (OSError, subprocess.CalledProcessError) as error:
        print(f"Validation stopped: {error} See {args.directory} for logs.", file=sys.stderr)
        return 1
    print(f"Validation complete. Results are in {args.directory / 'summary.log'}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
