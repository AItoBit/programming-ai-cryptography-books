#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
mkdir -p evidence
unset CONVERTER_MUTANT
/usr/bin/python3 --version
/usr/bin/python3 -m pytest --version
/usr/bin/python3 code/converter.py 32 F C
/usr/bin/python3 -m pytest -p no:cacheprovider -q code/test_converter.py
/usr/bin/python3 code/solutions.py evidence/mutation-probes.csv
expect_failure() {
    local name="$1" probe="$2" detail="$3"
    local report="evidence/pytest-$name.txt"
    local status
    if CONVERTER_MUTANT="$name" /usr/bin/python3 -m pytest -p no:cacheprovider -q \
            "code/test_converter.py::test_table[$probe]" >"$report" 2>&1; then
        echo "mutation survived: $name" >&2
        return 1
    else
        status=$?
        test "$status" -eq 1
    fi
    grep -F "$detail" "$report"
    grep -F "1 failed" "$report"
}
expect_failure scale one-degree "1 C to F: expected 169/5, observed 34"
expect_failure offset freezing "0 C to F: expected 32, observed 33"
