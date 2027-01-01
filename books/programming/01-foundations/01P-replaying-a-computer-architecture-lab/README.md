# 01P · Replaying a Computer Architecture Lab

**Draft.** Simulator state and every in-region PC agreed. Physical RISC-V board state and hardware counter records are pending.

Page 5 of the catalog PDF and languages.json require RISC-V, C and Python. code/corpus.S is the RV64I workload and Linux syscall harness. code/reference.c computes independent structural counts and expected results. code/model.py is the second simulator and executes the same ELF as QEMU. code/replay.py compares both. The Lean library is the additional formal model. It proves the arithmetic and scoped structural count.

| Component | Recorded version |
| --- | --- |
| GNU Binutils cross tools | Debian 2.44-3 for RISC-V |
| QEMU Linux-user | Debian 10.0.13+ds-0+deb13u1 |
| Host compiler and interpreter | GCC 14.2.0 / CPython 3.12.16 |
| Lean / Verso | 4.19.0 / v4.19.0-patch1 (locked manifest) |
| ReportLab | 4.4.10 |

Build and run from this directory:

```bash
bash code/build.sh /tmp/01P-normal
bash code/build.sh /tmp/01P-counters counters
gcc -std=c17 -O2 -Wall -Wextra -Werror -pedantic code/reference.c -o /tmp/01P-reference
/tmp/01P-reference > /tmp/01P-reference.csv
cmp data/expected.csv /tmp/01P-reference.csv
python -B code/replay.py /tmp/01P-normal /tmp/01P-reference.csv "$(command -v qemu-riscv64)" /tmp/01P-simulator
cmp data/matrix.csv /tmp/01P-simulator/matrix.csv
(cd lean && lake build)
(cd verso && lake build manual && .lake/build/bin/manual)
python verso/portable.py verso/_out/html-single
python pdf/build.py verso/_out/book.json
python pdf/check_formats.py verso/_out/book.json
```

Use RISCV_PREFIX if the GNU cross tools live outside PATH. data/binary-manifest.sha256 records the local ELF hashes, with normal build directory 01P-rv and counter build directory 01P-rv-counters. data contains the actual normalized trace sequences and QEMU logs. The PDF check uses pdftotext.

Copy the verified ELF files to an authorized physical Linux RV64 board, then run:

```bash
BOARD_ID='actual hardware model and revision' bash code/run_board.sh /path/normal /tmp/01P-board /path/counter
python -B code/check_board.py data/expected.csv /tmp/01P-board
```

Omit the third argument if user-mode counters are unavailable. Archive hardware metadata, binary hashes, state words and repeated raw counter observations. The first board qualification must establish physical hardware execution, matching architectural state, and scope-correct retired/cycle values. Virtual CSR output from the local QEMU smoke test is not part of the board record.
