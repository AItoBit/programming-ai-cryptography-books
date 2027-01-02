#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
root="$PWD"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null PYTHONDONTWRITEBYTECODE=1 LC_ALL=C TZ=UTC
export GIT_AUTHOR_NAME='FairShare Lab' GIT_AUTHOR_EMAIL='lab@example.invalid'
export GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME" GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"
export GIT_AUTHOR_DATE=2027-01-02T00:00:00Z
export GIT_COMMITTER_DATE="$GIT_AUTHOR_DATE"
git --version
python3 --version
mkdir -p data "$tmp/upstream" "$tmp/export" "$tmp/reader"
cp code/project/* "$tmp/upstream/"
git -C "$tmp/upstream" init -q -b main
git -C "$tmp/upstream" add .
git -C "$tmp/upstream" commit -qm "Release initial FairShare library"
git -C "$tmp/upstream" tag v1.0.0
git clone -q --no-local "$tmp/upstream" "$tmp/contributor"
git -C "$tmp/contributor" switch -qc first-contribution
(cd "$tmp/contributor" && python3 -B -m unittest discover -v) 2>&1
python3 code/check_docs.py "$tmp/contributor"
cp code/solution/* "$tmp/contributor/"
git -C "$tmp/contributor" diff --check
(cd "$tmp/contributor" && python3 -B -m unittest discover -v) 2>&1
python3 code/check_docs.py "$tmp/contributor"
git -C "$tmp/contributor" add README.md fairshare.py __main__.py test_offset.py
git -C "$tmp/contributor" commit -qm "Rotate assignment of spare tasks"
test -z "$(git -C "$tmp/contributor" status --porcelain)"
git clone -q --no-local "$tmp/upstream" "$tmp/maintainer"
git -C "$tmp/maintainer" fetch -q "$tmp/contributor" first-contribution
git -C "$tmp/maintainer" merge --ff-only -q FETCH_HEAD
git -C "$tmp/maintainer" tag v1.1.0
test "$(git -C "$tmp/maintainer" rev-list --count v1.0.0..v1.1.0)" = 1
git -C "$tmp/maintainer" archive v1.1.0 | tar -x -C "$tmp/export"
for item in LICENSE CONTRIBUTING.md README.md fairshare.py __main__.py; do test -f "$tmp/export/$item"; done
install -m 0644 "$tmp/export/"{LICENSE,CONTRIBUTING.md,README.md,fairshare.py,__main__.py} "$tmp/reader/"
touch -t 202701020000 "$tmp/reader/"*
python3 -m zipapp "$tmp/reader" -o data/fairshare.pyz
archive="$root/data/fairshare.pyz"
(cd "$tmp" && test "$(python3 -I "$archive" 11 4 --offset 3)" = "3,3,2,3")
(cd "$tmp" && python3 -I -c 'import sys; sys.path.insert(0, sys.argv[1]); from fairshare import distribute; assert distribute(11,4,3)==[3,3,2,3]' "$archive")
(cd "$tmp" && if python3 -I "$archive" 11 4 --offset -1; then exit 1; fi) > data/rejected.txt 2>&1
grep -q 'require nonnegative integers' data/rejected.txt
git -C "$tmp/maintainer" log -2 --format='%h %s' | tee data/history.txt
git -C "$tmp/maintainer" ls-tree -r --name-only v1.1.0 > data/release-tree.txt
sha256sum "$archive" | sed 's| .*/|  |' | tee data/release-checksum.txt
