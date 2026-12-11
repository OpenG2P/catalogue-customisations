#!/usr/bin/env bash
# Fetch the catalogue UI source (master-data-ui in the master-data-service repo).
#
#   scripts/fetch-ui-source.sh <dest-dir> [ref]
#
# repo, ref and path come from ui-source.json. A ref given here (a branch, tag
# or commit SHA) is used instead of the file's; CI passes the commit SHA it
# resolved the file's ref to. <dest-dir> is replaced. What was fetched is
# recorded in <dest-dir>/.catalogue-ui-source.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
dest=${1:?usage: fetch-ui-source.sh <dest-dir> [ref]}

source_field() {
    node -e 'const s = require(process.argv[1]); process.stdout.write(String(s[process.argv[2]] ?? ""))' \
        "$root/ui-source.json" "$1"
}

repo=$(source_field repo)
path=$(source_field path)
ref=${2:-$(source_field ref)}
if [[ -z $repo || -z $path || -z $ref ]]; then
    echo "ui-source.json must give repo, ref and path" >&2
    exit 1
fi

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "Fetching $path from $repo at $ref"
git -C "$tmp" init -q
git -C "$tmp" remote add origin "$repo"
# Fetch + checkout (not clone -b) so the ref may be a branch, a tag or a SHA.
git -C "$tmp" fetch -q --depth 1 origin "$ref"
git -C "$tmp" checkout -q FETCH_HEAD
commit=$(git -C "$tmp" rev-parse HEAD)

if [[ ! -f "$tmp/$path/package.json" ]]; then
    echo "No package.json at $path in $repo at $ref" >&2
    exit 1
fi

rm -rf "$dest"
mkdir -p "$dest"
cp -a "$tmp/$path/." "$dest/"
printf 'repo=%s\npath=%s\nref=%s\ncommit=%s\n' "$repo" "$path" "$ref" "$commit" >"$dest/.catalogue-ui-source"
echo "Fetched commit $commit"
