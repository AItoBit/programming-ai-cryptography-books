# Replaying the 32P and 32F analyses

All four regenerated CSV reports matched the [published 32U archive at revision 6a04b74](https://github.com/AItoBit/programming-ai-cryptography-books/tree/6a04b74abd42f9c0bf408c842d1a7f1f640e82bc/books/programming/32-scientific-and-high-performance-computing/32U-matrix-multiplication-from-loops-to-gpu-tiles) byte for byte. This replay used saved observations. It collected no new hardware timings.

| Study | Regenerated report | Data rows | Comparison |
| --- | --- | ---: | --- |
| 32P | `orders.csv` | 3 | Identical |
| 32P | `summary.csv` | 9 | Identical |
| 32F | `summary.csv` | 92 | Identical |
| 32F | `projections.csv` | 24 | Identical |

[checks.txt](checks.txt) records the output digests and counts. [manifest.txt](manifest.txt) lists SHA-256 digests for the 45 archived files the replay checks.

## What the results establish

**32P.** The audit covered 945 timed intervals and 45 final-output checks on an Intel UHD GPU and two CPU implementations. All outputs matched the binary32 reference. On the balanced field the fixed summation tree returned 0.00018310546875 against an exact signal of 0.000244140625. The 25% error exceeded the 1% signal tolerance on all three implementations. Summing the same rounded field in wide integer ticks recovered the exact signal. A second physical GPU comparison remains pending.

**32F.** The verifier checked 1,504 solves in 376 trials with four exchange depths per trial. All 32 guest rows matched the saved serial transcript. On two guests sharing one physical host, increasing the depth from one to eight cut sends from 220 to 66 and raised stencil updates from 360,448 to 399,872. Both schedules used 104,720 payload bytes and 88 iterations. The median solve time over eight trials fell from 211.900 to 95.365 ms. The 24 larger-scale cases remain model projections.

## Run the replay

Use Python 3.12 with a writable copy of the 32U directory. The recorded run used Python 3.12.14. Preserve LF line endings in the archived sources and reports for exact file comparisons. From the 32U directory, run these commands in a Python environment.

```sh
python -m pip install numpy==2.3.5
python -B evidence/replay/replay.py
```

[replay.py](replay.py) looks for `32P-reproducing-scientific-results-across-accelerators` and `mpi-study` directly under 32U. If the studies are in a separate checkout of the pinned revision, pass their directories with `--accel` and `--mpi`. The wrapper checks archived files, runs the original scripts in a temporary workspace, compares all four reports, checks the guest transcript and removes the temporary reports. A mismatch exits with an error. Neither a GPU nor MPI is required for this replay.

To retain the generated reports, run the underlying commands in Bash from the archived 32U directory. The last command prints their location.

```bash
P=32P-reproducing-scientific-results-across-accelerators
F=mpi-study
D=$(mktemp -d)
(
  cd "$P" || exit 1
  python -B scripts/order_test.py --out "$D/orders.csv"
  python -B scripts/audit.py results/opencl results/cpu results/fortran --out "$D/p.csv"
)
(
  cd "$F" || exit 1
  inputs=(results/{shm,tcp,shm_repeat,tcp_repeat,guest}.csv)
  python -B scripts/verify.py --csv "${inputs[@]}"
  python -B scripts/analyze.py "${inputs[@]}" --out "$D/f"
)
cmp "$D/orders.csv" "$P/results/orders.csv"
cmp "$D/p.csv" "$P/results/summary.csv"
cmp "$D/f/summary.csv" "$F/results/summary.csv"
cmp "$D/f/projections.csv" "$F/results/projections.csv"
echo "$D"
```
