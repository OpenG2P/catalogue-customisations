#!/usr/bin/env bash
# Local development of the customised catalogue UI.
#
#   scripts/ui.sh setup   fetch the source named in ui-source.json into .ui-source/,
#                         make .app/ (source + ui-overrides/), install packages
#   scripts/ui.sh sync    make .app/ again from .ui-source/ + ui-overrides/; run it
#                         after editing ui-overrides/ (a running dev server reloads)
#   scripts/ui.sh dev     setup if needed, sync, start the Next.js dev server
#   scripts/ui.sh build   setup if needed, sync, production build (as the image does)
#   scripts/ui.sh reset   delete .ui-source/ and .app/ and set up again (picks up
#                         new commits when ui-source.json names a branch)
#
# .app/ is generated: edit ui-overrides/, never .app/. Kept across syncs:
# .app/.env (your local settings), node_modules and .next.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
src="$root/.ui-source"
app="$root/.app"
staging="$root/.app-staging"

usage() {
    sed -n '2,14p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
}

source_field() {
    node -e 'const s = require(process.argv[1]); process.stdout.write(String(s[process.argv[2]] ?? ""))' \
        "$root/ui-source.json" "$1"
}

# .ui-source/ matches ui-source.json (same repo, path and ref).
source_is_current() {
    local recorded="$src/.catalogue-ui-source"
    [[ -f $recorded ]] &&
        grep -qxF "repo=$(source_field repo)" "$recorded" &&
        grep -qxF "path=$(source_field path)" "$recorded" &&
        grep -qxF "ref=$(source_field ref)" "$recorded"
}

fetch() {
    if ! source_is_current; then
        bash "$root/scripts/fetch-ui-source.sh" "$src"
    fi
}

sync() {
    rm -rf "$staging"
    mkdir -p "$staging"
    cp -a "$src/." "$staging/"
    bash "$root/scripts/apply-ui-overrides.sh" "$staging"
    mkdir -p "$app"
    # --checksum: only files that really changed are written, so a running dev
    # server reloads just those.
    rsync -a --delete --checksum \
        --exclude /node_modules --exclude /.next --exclude /.env --exclude /.deps-stamp \
        "$staging/" "$app/"
    rm -rf "$staging"
}

deps() {
    local stamp
    stamp=$(cksum <"$app/package-lock.json")
    if [[ ! -d "$app/node_modules" || ! -f "$app/.deps-stamp" || $(cat "$app/.deps-stamp") != "$stamp" ]]; then
        (cd "$app" && npm ci)
        printf '%s\n' "$stamp" >"$app/.deps-stamp"
    fi
}

case ${1:-} in
setup)
    fetch
    sync
    deps
    ;;
sync)
    [[ -d $src ]] || fetch
    sync
    ;;
dev)
    fetch
    sync
    deps
    cd "$app"
    exec npm run dev
    ;;
build)
    fetch
    sync
    deps
    cd "$app"
    exec npm run build
    ;;
reset)
    rm -rf "$src" "$app" "$staging"
    fetch
    sync
    deps
    ;;
*)
    usage
    exit 1
    ;;
esac
