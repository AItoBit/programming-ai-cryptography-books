#!/usr/bin/env bash
set -euo pipefail
test "$(uname -m)" = x86_64
. /etc/os-release
test "$ID" = ubuntu
test "$VERSION_ID" = 24.04
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
url=https://github.com/souffle-lang/souffle/releases/download/2.5/x86_64-ubuntu-2404-souffle-2.5-Linux.deb
curl -fsSL --retry 2 "$url" -o "$temp/souffle.deb"
chmod 0755 "$temp"
sha256sum "$temp/souffle.deb" | cut -d' ' -f1 > data/souffle-deb-sha256.txt
sudo apt-get -qq install --no-install-recommends -y "$temp/souffle.deb"
souffle --version | tee data/souffle-version.txt
grep -Eq '2\.5' data/souffle-version.txt
