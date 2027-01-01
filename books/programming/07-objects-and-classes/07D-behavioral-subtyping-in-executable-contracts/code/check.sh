#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
: "${GOBO:?Set GOBO to an unpacked Gobo 26.12 toolchain directory}"
export GOBO
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cp -R code/src code/contracts.ecf "$work/"
"$GOBO/bin/gec" --version
printf '%s\n' 'Compile: gec --thread=2 contracts.ecf; ECF assertions enabled.'
(cd "$work" && "$GOBO/bin/gec" --thread=2 contracts.ecf)
"$work/contracts" valid > "$work/valid.csv"
diff -u data/valid.csv "$work/valid.csv"
cat "$work/valid.csv"
fail_case() {
    local scenario="$1" tag="$2" category="$3"
    local status=0
    "$work/contracts" "$scenario" > "$work/$scenario.out" 2> "$work/$scenario.err" || status=$?
    test "$status" -eq 1
    grep -F "$tag:" "$work/$scenario.err"
    grep -F "$category violated." "$work/$scenario.err" | head -1
    if grep -Fq unexpected_acceptance "$work/$scenario.out"; then
        return 1
    fi
}
fail_case broken appended_one Postcondition
diff -u data/broken-prefix.csv "$work/broken.out"
fail_case full room Precondition
fail_case empty nonempty Precondition
printf '%s\n' 'Audited refinement, detached snapshots, saturation checks and all three expected violations verified.'
