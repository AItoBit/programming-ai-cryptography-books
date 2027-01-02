# 18P · Rebuilding Old Releases

Catalog PDF page 22 and languages.json specify Nix, Docker and Bash. Run `bash code/check.sh` on authorized x86-64 Linux with Docker, Nix, network access to public source and compiler archives, GNU tar and Bash. The Nix expression is `code/environment.nix`. The Docker image is fixed by digest in `data/docker-image.txt`. Release source hashes and versioned upstream packaging manifests are in `data/releases.tsv`. This study compares new builds from those sources under a controlled recipe, without claiming parity with a separately packaged official binary.

Docker and Nix each build every source twice. Evidence includes source checks, tool versions, ELF program headers, binary and tar digests, and the nine byte comparisons. The metadata-only control checks that changing one timestamp alters the archive while preserving the extracted executable. GNU binaries and source archives are built or fetched on demand.

[Rebuild.lean](lean/Rebuild.lean) proves claims about archive payload and metadata records. Native behavior and archive byte comparisons are checked separately. Run `lake build` in `lean`. Run `lake build manual` and `.lake/build/bin/manual` in `verso`. From the parent use `python3 verso/portable.py verso/_out/html-single`, `python3 pdf/build.py verso/_out/book.json` and `python3 pdf/check_formats.py verso/_out/book.json`.

Primary references: [SOURCE_DATE_EPOCH](https://reproducible-builds.org/docs/source-date-epoch/), [Nix Reference Manual](https://nix.dev/manual/nix/latest/), [Docker run reference](https://docs.docker.com/reference/cli/docker/container/run/) and the Nixpkgs manifests linked in the release table.
