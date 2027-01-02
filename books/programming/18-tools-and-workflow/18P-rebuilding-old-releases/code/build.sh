#!/usr/bin/env bash
set -euo pipefail
root=$1
environment=$2
out="$root/out/$environment"
mkdir -p "$out"
export LC_ALL=C TZ=UTC SOURCE_DATE_EPOCH=1700000000
{
    gcc --version | sed -n '1p'
    make --version | sed -n '1p'
    tar --version | sed -n '1p'
    ld --version | sed -n '1p'
} >"$out/tools.txt"
while IFS=$'\t' read -r id url checksum target manifest; do
    for trial in 1 2; do
        work="$root/work/$environment/$id-$trial"
        mkdir -p "$work"
        tar -xf "$root/sources/$id.tar" --strip-components=1 -C "$work"
        flags=(--disable-nls)
        if [[ "$id" == sed-* ]]; then flags+=(--without-selinux --without-acl); fi
        (
            cd "$work"
            ./configure "CFLAGS=-O2 -g0 -ffile-prefix-map=$work=/build/src" "LDFLAGS=-Wl,--build-id=none" "${flags[@]}"
            make -j2
        ) >"$out/$id-$trial.log" 2>&1 || { tail -60 "$out/$id-$trial.log" >&2; exit 1; }
        dest="$out/$id-$trial"
        mkdir -p "$dest/bin"
        executable="$work/$target"
        if [[ ! -x "$executable" && "$id" == hello-* ]]; then executable="$work/hello"; fi
        test -x "$executable"
        cp "$executable" "$dest/bin/program"
        "$dest/bin/program" --version >"$out/$id-$trial.version"
        version=$(head -n1 "$out/$id-$trial.version")
        [[ "$version" == *"$(basename "$id" | cut -d- -f2)"* ]]
        if [[ "$id" == hello-* ]]; then
            [[ "$("$dest/bin/program")" == 'Hello, world!' ]]
        else
            [[ "$(printf 'alpha\n' | "$dest/bin/program" 's/alpha/beta/')" == beta ]]
        fi
        readelf -l "$dest/bin/program" >"$out/$id-$trial.elf"
        tar --sort=name --format=ustar --owner=0 --group=0 --numeric-owner \
            --mtime="@$SOURCE_DATE_EPOCH" -cf "$out/$id-$trial.tar" -C "$dest" bin
    done
done < "$root/releases.tsv"
