#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
ghc=${GHC:-ghc}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
"$ghc" --numeric-version
printf '%s\n' 'ghc -O2 -Wall -Werror Main.hs'
"$ghc" -O2 -Wall -Werror -outputdir "$work" -o "$work/inlining" Main.hs
"$work/inlining"
