#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$root/evidence"
bash --version | sed -n '1p'
pwsh -NoProfile -NonInteractive -Command '$PSVersionTable.PSVersion.ToString()'
git --version
original="$tmp/original repository"
bash_clone="$tmp/clean bash clone"
ps_clone="$tmp/clean powershell clone"
output="$tmp/output with spaces"
git init -q -b main "$original"
mkdir -p "$original/src with spaces"
cp "$root/data/hello world.txt" "$original/src with spaces/hello world.txt"
git -C "$original" add .
GIT_AUTHOR_DATE=2026-01-01T00:00:00Z GIT_COMMITTER_DATE=2026-01-01T00:00:00Z \
    git -C "$original" -c user.name=Lab -c user.email=lab@example.invalid commit -qm fixture
git clone -q --no-local "$original" "$bash_clone"
git clone -q --no-local "$original" "$ps_clone"
b() { bash "$root/code/release.sh" "$@"; }
p() { pwsh -NoProfile -NonInteractive -File "$root/code/release.ps1" -Command "$1" -Checkout "$2" -Artifact "$3"; }
expect_failure() {
    local label=$1
    shift
    if "$@" > "$tmp/failure.log" 2>&1; then
        printf 'unexpected success: %s\n' "$label" >&2
        return 1
    fi
    printf 'rejected: %s\n' "$label"
}

b build "$bash_clone" "$output/bash.tar"
p build "$ps_clone" "$output/powershell.tar"
b test "$bash_clone" "$output/powershell.tar"
p test "$ps_clone" "$output/bash.tar"
cmp -- "$output/bash.tar" "$output/powershell.tar"
tar -tf "$output/bash.tar" > "$root/evidence/archive-members.txt"
tar -xOf "$output/bash.tar" 'release/src with spaces/hello world.txt' | cmp - "$root/data/hello world.txt"
cp "$output/bash.tar" "$tmp/known-good.tar"
printf 'changes outside HEAD\n' >> "$bash_clone/src with spaces/hello world.txt"
expect_failure 'Bash dirty tree' b build "$bash_clone" "$output/bash.tar"
expect_failure 'PowerShell missing checkout' p build "$tmp/missing root" "$output/powershell.tar"
cmp "$tmp/known-good.tar" "$output/bash.tar"
cmp "$tmp/known-good.tar" "$output/powershell.tar"
expect_failure 'Bash missing checkout' b build "$tmp/missing root" "$output/bash.tar"
printf 'dirty\n' >> "$ps_clone/src with spaces/hello world.txt"
expect_failure 'PowerShell dirty tree' p build "$ps_clone" "$output/powershell.tar"
cmp "$tmp/known-good.tar" "$output/bash.tar"
cmp "$tmp/known-good.tar" "$output/powershell.tar"
printf 'not a tar archive' > "$output/corrupt.tar"
expect_failure 'Bash differing archive' b test "$original" "$output/corrupt.tar"
expect_failure 'PowerShell differing archive' p test "$original" "$output/corrupt.tar"
printf 'fixture commit '
git -C "$original" rev-parse HEAD
(cd "$output" && sha256sum bash.tar powershell.tar) | tee "$root/evidence/archive-sha256.txt"
printf 'Two fresh clones, both shells, equal bytes, and six negative cases passed\n'
