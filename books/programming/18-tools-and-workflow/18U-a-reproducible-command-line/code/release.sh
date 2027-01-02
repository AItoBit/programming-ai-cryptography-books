#!/usr/bin/env bash
set -euo pipefail
if [[ $# -ne 3 || ( $1 != build && $1 != test ) ]]; then
    printf '%s\n' 'usage: release.sh build|test CHECKOUT ARTIFACT' >&2
    exit 2
fi
command=$1
checkout=$2
artifact=$3
git -C "$checkout" diff --quiet HEAD --
parent=$(dirname -- "$artifact")
mkdir -p -- "$parent"
tmp=$(mktemp -- "$parent/.release.XXXXXX")
trap 'rm -f -- "$tmp"' EXIT
git -C "$checkout" archive --format=tar --prefix=release/ HEAD > "$tmp"
if [[ $command == build ]]; then
    [[ ! -d "$artifact" ]]
    mv -f -- "$tmp" "$artifact"
else
    cmp -- "$tmp" "$artifact"
fi
