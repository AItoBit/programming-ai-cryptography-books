#!/usr/bin/env bash
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/sources" "$root/evidence"
cp "$root/data/releases.tsv" "$tmp/releases.tsv"
cp "$root/code/build.sh" "$tmp/build.sh"
docker --version
nix --version
bash --version | sed -n '1p'
while IFS=$'\t' read -r id url checksum target manifest; do
    curl -fsSL --retry 2 --max-time 90 "$url" -o "$tmp/sources/$id.tar"
    printf '%s  %s\n' "$checksum" "$tmp/sources/$id.tar" | sha256sum -c -
done < "$tmp/releases.tsv"
image=$(cat "$root/data/docker-image.txt")
docker pull --platform linux/amd64 "$image"
docker image inspect --format '{{json .RepoDigests}}' "$image" | tee "$root/evidence/docker-digests.json"
docker run --rm --pull=never --platform linux/amd64 --network=none \
    --user "$(id -u):$(id -g)" -v "$tmp:/lab" "$image" bash /lab/build.sh /lab docker
nix-shell "$root/code/environment.nix" --pure --run "bash '$tmp/build.sh' '$tmp' nix"
printf 'release\tcomparison\tbinary_equal\tarchive_equal\n' >"$root/evidence/comparisons.tsv"
printf 'release\tenvironment\ttrial\tbinary_digest\tarchive_digest\n' >"$root/evidence/digests.tsv"
compare() {
    local id=$1 label=$2 left=$3 right=$4 binary=no archive=no
    if cmp -s "$left/bin/program" "$right/bin/program"; then binary=yes; fi
    if cmp -s "$left.tar" "$right.tar"; then archive=yes; fi
    printf '%s\t%s\t%s\t%s\n' "$id" "$label" "$binary" "$archive" >>"$root/evidence/comparisons.tsv"
}
while IFS=$'\t' read -r id url checksum target manifest; do
    compare "$id" docker-repeat "$tmp/out/docker/$id-1" "$tmp/out/docker/$id-2"
    compare "$id" nix-repeat "$tmp/out/nix/$id-1" "$tmp/out/nix/$id-2"
    compare "$id" docker-vs-nix "$tmp/out/docker/$id-1" "$tmp/out/nix/$id-1"
    for environment in docker nix; do
        mkdir -p "$root/evidence/$environment"
        for j in 1 2; do
            path="$tmp/out/$environment/$id-$j"
            read -r binary_hash _ < <(sha256sum "$path/bin/program")
            read -r archive_hash _ < <(sha256sum "$path.tar")
            printf '%s\t%s\t%s\t%s\t%s\n' "$id" "$environment" "$j" "$binary_hash" "$archive_hash" >>"$root/evidence/digests.tsv"
            cp "$path.elf" "$path.version" "$root/evidence/$environment/"
        done
        cp "$tmp/out/$environment/tools.txt" "$root/evidence/$environment/"
    done
done < "$tmp/releases.tsv"
case_dir="$tmp/out/docker/hello-2.10-1"
tar --sort=name --format=ustar --owner=0 --group=0 --numeric-owner \
    --mtime=@1700000001 -cf "$tmp/changed-time.tar" -C "$case_dir" bin
if cmp -s "$case_dir.tar" "$tmp/changed-time.tar"; then
    echo 'expected metadata-only control to differ' >&2
    exit 1
fi
tar -xOf "$tmp/changed-time.tar" bin/program | cmp - "$case_dir/bin/program"
printf 'Metadata control: archive differs, extracted executable equal\n'
cat "$root/evidence/comparisons.tsv"
