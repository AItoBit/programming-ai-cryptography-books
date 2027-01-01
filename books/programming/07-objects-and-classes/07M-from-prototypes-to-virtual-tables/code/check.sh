#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cxx=${CXX:-g++}
objc=${OBJC:-clang}
node --version
"$cxx" --version | head -1
"$objc" --version | head -1
node code/prototype.mjs > "$work/js.csv"
"$cxx" -std=c++20 -O2 -Wall -Wextra -Werror code/slots.cpp -o "$work/cpp"
"$work/cpp" > "$work/cpp.csv"
flags=()
if [[ -n ${GNU_OBJC_ROOT:-} ]]; then
    gcc_root="$GNU_OBJC_ROOT/usr/lib/gcc/x86_64-linux-gnu/14"
    shared="$GNU_OBJC_ROOT/usr/lib/x86_64-linux-gnu"
    flags=(-I "$gcc_root/include" -L "$gcc_root" -L "$shared" "-Wl,-rpath,$shared")
else
    flags=(-I "$("$cxx" -print-file-name=include)")
fi
"$objc" -fobjc-runtime=gcc -O2 -Wall -Wextra -Werror code/selectors.m -o "$work/objc" "${flags[@]}" -lobjc
"$work/objc" > "$work/objc.csv"
for f in js cpp objc; do diff -u data/expected.csv "$work/$f.csv"; done
printf 'Eight exact trace rows matched in JavaScript, native C++ and GNU Objective-C.\n'
"$cxx" -std=c++20 -O2 -S code/slots.cpp -o "$work/cpp.s"
"$objc" -fobjc-runtime=gcc -O2 -S code/selectors.m -o "$work/objc.s" "${flags[0]}" "${flags[1]}"
sed -n '/^_Z8dispatchRK4Basei:/,/^[[:space:]]*\.size[[:space:]]*_Z8dispatch/p' "$work/cpp.s"
awk '/call.*objc_msg_lookup/ { print }' "$work/objc.s" | sort -u
