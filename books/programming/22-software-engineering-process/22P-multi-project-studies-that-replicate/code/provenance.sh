#!/usr/bin/env bash
set -euo pipefail
mkdir -p data
printf 'project,observed_head\n' > data/project-git.csv
while IFS=, read -r project first last; do
    if [[ "$project" == project ]]; then continue; fi
    head=$(git ls-remote --exit-code "https://github.com/$project.git" HEAD | cut -f1)
    [[ "$head" =~ ^[0-9a-f]{40}$ ]]
    printf '%s,%s\n' "$project" "$head" >> data/project-git.csv
done < code/cohorts.csv
printf 'file,git_blob\n' > data/input-blobs.csv
for path in code/cohorts.csv data/delays.csv data/disposition.csv data/project-git.csv; do
    printf '%s,%s\n' "$path" "$(git hash-object --no-filters "$path")" >> data/input-blobs.csv
done
