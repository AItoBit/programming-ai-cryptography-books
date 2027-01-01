# 07M · From Prototypes to Virtual Tables

The same dispatch task runs on prototype delegation in JavaScript, native
virtual methods in C++, and selector lookup on the GNU Objective-C runtime.
A C++ table owned by the program is an additional implementation of dynamic
replacement. It never modifies compiler-managed object data.

[PDF](pdf/07M.pdf) · [Verso](verso/) · [Implementations](code/) ·
[Lean model](lean/Dispatch.lean) · [Fixtures and evidence](data/)

Run `bash code/check.sh` and `(cd lean && lake build)`. Tested with Node
24.24.0, GCC 14.2.0, Clang 17.0.0 on x86-64 Linux, GNU libobjc 14.2.0-19,
Lean 4.19.0 and the manifest-pinned Verso toolchain. See
[evidence/runtime.log](evidence/runtime.log) for the actual trace and
compiler-output excerpts. The runner defaults to the system GCC headers
and linker. For a locally extracted copy of the two documented Debian
packages, use `GNU_OBJC_ROOT=/path/to/extract OBJC=clang bash code/check.sh`.
