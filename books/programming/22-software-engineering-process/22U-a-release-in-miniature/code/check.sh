#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
out="$root/evidence"
git --version
printf 'Bash %s\n' "$BASH_VERSION"
python3 --version
gzip --version | head -1
mkdir -p "$out" "$tmp/repo" "$tmp/source" "$tmp/consumer"
repo="$tmp/repo"
export LC_ALL=C
git init --initial-branch=main --object-format=sha1 -q "$repo"
git -C "$repo" config user.name 'Rangeunit Release Lab'
git -C "$repo" config user.email 'release@example.invalid'
git -C "$repo" config commit.gpgsign false
cp -R "$root/project/." "$repo/"
cp "$root/baseline/__init__.py" "$repo/src/rangeunit/"
cp "$root/baseline/test_range.py" "$repo/tests/"
cp "$root/baseline/CHANGELOG.md" "$repo/"
rm -r "$repo/examples"
sed -i 's/^version = "0.2.0"/version = "0.1.0"/' "$repo/pyproject.toml"
(cd "$repo" && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=src python3 -m unittest discover -v -s tests)
export GIT_AUTHOR_DATE='2026-12-01T00:00:00+00:00'
export GIT_COMMITTER_DATE="$GIT_AUTHOR_DATE"
git -C "$repo" add .
git -C "$repo" commit -qm 'Release rangeunit 0.1.0'
git -C "$repo" tag -a v0.1.0 -m 'Version 0.1.0'
cp -R "$root/project/." "$repo/"
(cd "$repo" && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=src python3 -m unittest discover -v -s tests)
export GIT_AUTHOR_DATE='2026-12-02T00:00:00+00:00'
export GIT_COMMITTER_DATE="$GIT_AUTHOR_DATE"
git -C "$repo" add .
git -C "$repo" commit -qm 'Release rangeunit 0.2.0'
git -C "$repo" tag -a v0.2.0 -m 'Version 0.2.0'
test -z "$(git -C "$repo" status --porcelain --untracked-files=all)"
git -C "$repo" log --oneline --decorate > "$out/history.txt"
git -C "$repo" diff --stat v0.1.0 v0.2.0 >> "$out/history.txt"
git -C "$repo" bundle create "$out/rangeunit.bundle" --all
(cd "$repo" && git bundle verify "$out/rangeunit.bundle") > "$out/bundle.log" 2>&1
git clone -q "$out/rangeunit.bundle" "$tmp/replayed"
test "$(git -C "$repo" rev-parse v0.2.0)" = "$(git -C "$tmp/replayed" rev-parse v0.2.0)"
archive="$out/rangeunit-0.2.0.tar.gz"
git -C "$repo" archive --format=tar --prefix=rangeunit-0.2.0/ v0.2.0 | gzip -n > "$archive"
git -C "$tmp/replayed" archive --format=tar --prefix=rangeunit-0.2.0/ v0.2.0 | gzip -n > "$tmp/repeated.gz"
cmp "$archive" "$tmp/repeated.gz"
cp "$archive" "$tmp/changed.gz"
printf 'changed\n' >> "$tmp/changed.gz"
expected=$(sha256sum "$archive" | awk '{print $1}')
if printf '%s  %s\n' "$expected" "$tmp/changed.gz" | sha256sum -c - > "$out/negative-digest.log" 2>&1; then
    echo 'unexpectedly accepted corrupted archive' >&2
    exit 1
fi
grep -F FAILED "$out/negative-digest.log"
tar -xzf "$archive" -C "$tmp/source"
src="$tmp/source/rangeunit-0.2.0"
python3 -m venv "$tmp/builder"
python3 -m venv "$tmp/client"
builder="$tmp/builder/bin/python"
client="$tmp/client/bin/python"
"$builder" -m pip install --disable-pip-version-check --no-input 'pip==25.1.1' 'setuptools==80.9.0' 'wheel==0.45.1'
"$builder" -m pip freeze --all > "$out/build-lock.txt"
"$builder" -m pip wheel --no-build-isolation --no-index --no-deps "$src" -w "$out"
wheel="$out/rangeunit-0.2.0-py3-none-any.whl"
"$client" -m pip install --no-index --no-deps "$wheel"
"$client" -m pip --version
(cd "$tmp/consumer" && "$client" -I "$src/examples/demo.py") | tee "$out/installed-example.txt"
diff -u "$root/data/expected.txt" "$out/installed-example.txt"
(cd "$tmp/consumer" && "$client" -I -m unittest discover -v -s "$src/tests")
(cd "$out" && sha256sum rangeunit.bundle rangeunit-0.2.0.tar.gz rangeunit-0.2.0-py3-none-any.whl > SHA256SUMS)
echo 'Two tagged releases, matching source archives, isolated installation and examples verified.'
