#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export LC_ALL=C PYTHONDONTWRITEBYTECODE=1 GOPROXY=off GOSUMDB=off GOWORK=off GOTOOLCHAIN=local
export CARGO_NET_OFFLINE=true SYFT_CHECK_FOR_APP_UPDATE=false
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
root="$PWD"
mkdir -p data/frozen data/native "$tmp/bin"
go version
rustc --version
cargo --version
python3 --version
curl -fsSL --retry 2 https://github.com/anchore/syft/releases/download/v1.38.0/syft_1.38.0_linux_amd64.tar.gz -o "$tmp/syft.tar.gz"
printf '%s  %s\n' bc664debb00db1b9b4b9dae4ba1a29d99621e33b641b94b78b9048374b812a3d "$tmp/syft.tar.gz" | sha256sum -c
tar -xzf "$tmp/syft.tar.gz" -C "$tmp/bin" syft
syft="$tmp/bin/syft"
"$syft" version
python3 code/freeze.py data/frozen
(cd data/frozen/go && go test -mod=vendor ./... && go test -mod=vendor -tags extra ./...)
export CARGO_TARGET_DIR="$tmp/target"
(cd data/frozen/rust && cargo generate-lockfile --offline && cargo test --locked --offline &&
    cargo test --locked --offline --all-features)
stamp=$(find "$CARGO_TARGET_DIR" -path '*/out/stamp.rs' -type f | sort | head -n 1)
test "$(cat "$stamp")" = 'pub const STAMP: u32 = 23;'
install -D "$stamp" data/frozen/rust/generated/stamp.rs
PYTHONPATH="$root/data/frozen/python/site" python3 -B -m unittest discover -s data/frozen/python -v 2>&1
inventory_dir="$root/data/native"
format='{{if and .Module (not .Module.Main)}}{{.Module.Path}},{{.Module.Version}}{{end}}'
for trial in 1 2; do
    (cd data/frozen/go && go list -mod=vendor -deps -f "$format" ./... > "$inventory_dir/go-default-$trial.txt" &&
        go list -mod=vendor -deps -tags extra -f "$format" ./... > "$inventory_dir/go-extra-$trial.txt")
    (cd data/frozen/rust && cargo metadata --locked --offline --format-version 1 |
        sed "s|$root|/snapshot|g" > "$inventory_dir/cargo-default-$trial.json")
    (cd data/frozen/rust && cargo metadata --locked --offline --all-features --format-version 1 |
        sed "s|$root|/snapshot|g" > "$inventory_dir/cargo-extra-$trial.json")
    for eco in go rust python; do
        "$syft" scan "dir:data/frozen/$eco" -o syft-json > "data/native/syft-$eco-$trial.json"
    done
done
python3 code/analyze.py data/frozen data/native
find data/frozen -type f -print0 | sort -z | xargs -0 sha256sum > data/tree-sha256.txt
