# Repeat the two-guest experiment

The recorded run used two separate Linux kernels on one Windows machine. Each guest ran one MPI rank with a single emulated x86-64 processor and 256 MiB of memory. This configuration tests real message passing through two network stacks. Its timings include CPU emulation, guest scheduling and virtual network overhead. They cannot predict the latency of a physical cluster.

## Evidence

The [serial transcript](session.log) records the two kernel boot IDs, IP addresses, Hydra launch, all 32 timed solves and both exit codes. Each guest used Debian Linux 6.1.0-50-cloud-amd64, MPICH 4.0.2 and UCX 1.13.1. We used QEMU 11.2.0 with TCG, CPU model `max`, no display and a virtio-net pair connected over a private host loopback socket. Inside the guests, `UCX_TLS=tcp,self` and `UCX_NET_DEVICES=eth0` put interguest traffic on TCP. The Hydra launch helper sends a control port across this link before solving. It uses the SSH launcher's argument convention without starting an SSH service. The guest network has no external route.

The 64 by 64 grid, eight trials, four block sizes, initial warm-ups, convergence checks and counters all come from the same [solver](../src/solver.cpp) used on the native host. Every timed row is included, including stalls. Compare variants within this experiment. Absolute differences from native timings also reflect different compilers, MPI transports and execution environments.

## Procedure

Use Python 3.12 in an isolated environment and a working x86-64 QEMU system installation with firmware. Run these commands from this directory.

```sh
qemu-system-x86_64 --version
python -m pip install ziglang==0.13.0 pyelftools==0.33
python prepare.py
python cluster.py 8
```

If necessary, set the `QEMU` environment variable to the executable path and `QEMU_BIOS` to the QEMU firmware directory. On Windows, install all runtime dependencies of the QEMU distribution. In particular, MSYS2 builds using SDL2 compatibility libraries also need SDL3, even for a headless version check.

The preparation script downloads [pinned Debian binary packages](packages.json), verifies SHA-256 digests, extracts the needed files without running their installer scripts and cross-compiles the C++17 solver with Zig 0.13.0, `-O3` and `-ffp-contract=off`. If Debian has retired a package, put the identical archive in `deb/` under its original filename using [Debian Snapshot](https://snapshot.debian.org/). The launcher builds a minimal initramfs, starts the guests, prints both serial streams and saves successful measurements to `rerun.csv`. It shuts down the emulator processes on exit. A quick smoke test uses `python cluster.py 1`. Repeating the full eight-trial design gives each block size two appearances in every position.

The original C++ source had SHA-256 `26b70a2021be036b21d705c4e6b91a6b6d976cbf5adbc8caa7c3e27d4f6b1780`. The executed guest binary had SHA-256 `b716f6f60516b00e7e8a56a1bd186357eac29301aea0b92c24c108122fea36b0`. Build paths can change the executable digest. Check host counts, numerical results and communication counters independently of time.

