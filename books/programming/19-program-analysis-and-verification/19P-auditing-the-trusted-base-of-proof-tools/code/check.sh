#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
out="$root/evidence/audit"
scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
mkdir -p "$out" "$scratch/lean" "$scratch/rocq"
image="${ROCQ_IMAGE:-rocq/rocq-prover@sha256:3ed9c46fa02e9fd7748a959abebb11b36f8818d10738dcc93edc67354c313ce2}"
docker pull "$image"
digest=$(docker image inspect --format '{{index .RepoDigests 0}}' "$image")
test -n "$digest"
printf '%s\n' "$digest" | tee "$out/rocq-image.txt"
python3 --version | tee "$out/python-version.txt"
lean --version | tee "$out/lean-version.txt"
lscpu > "$out/host.txt"
python3 "$root/code/exercises.py"
cp "$root"/lean/AuditCorpus/*.lean "$scratch/lean/"
printf 'engine,phase,module,replicate,elapsed_ns\n' > "$out/timings.csv"
cd "$scratch/lean"
for i in {0..7}; do
  for module in Fold Compile Store; do
    begin=$(date +%s%N)
    lean -o "$module.olean" "$module.lean" > "$out/lean-$module.log" 2>&1 || {
      cat "$out/lean-$module.log"
      exit 1
    }
    finish=$(date +%s%N)
    if ((i)); then printf 'lean,elaboration,%s,%d,%d\n' "$module" "$i" "$((finish-begin))" >> "$out/timings.csv"; fi
  done
done
chmod 0777 "$scratch/rocq"
if ! docker run --rm \
  -v "$root/code/rocq:/src:ro" -v "$scratch/rocq:/audit:rw" \
  "$digest" bash /src/run.sh /src /audit 7 > "$scratch/rocq-timing.csv"; then
  cat "$scratch/rocq-timing.csv"
  exit 1
fi
cat "$scratch/rocq-timing.csv" >> "$out/timings.csv"
cp "$scratch"/rocq/{rocq-*.log,rocq-version.txt,rocq-checker.txt} "$out/"
cat "$out/rocq-version.txt"
if grep -Eq '(^|[[:space:]])(sorry|admit|axiom|native_decide)([[:space:]]|$)' "$root"/lean/AuditCorpus/*.lean; then
  printf 'Unapproved proof directive\n' >&2
  exit 1
fi
python3 "$root/code/summarize.py" "$out"
