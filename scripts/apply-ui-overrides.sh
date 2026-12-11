#!/usr/bin/env bash
# Copy ui-overrides/ onto a catalogue UI source tree.
#
#   scripts/apply-ui-overrides.sh <app-dir>
#
# Each file in ui-overrides/ replaces the file at the same path in <app-dir>,
# or is added when the source has no file there. Paths listed in
# ui-protected-paths.txt are refused and the script fails; paths marked
# "warn:" there are copied with a warning. Ends with the files replaced and the
# files added: after a catalogue upgrade, a file that moves from "replaced" to
# "added" was moved or renamed upstream, and your copy no longer replaces it.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
app=${1:?usage: apply-ui-overrides.sh <app-dir>}
overrides="$root/ui-overrides"
protected="$root/ui-protected-paths.txt"

if [[ ! -f "$app/package.json" ]]; then
    echo "No catalogue UI source at $app (no package.json)" >&2
    exit 1
fi

trim() {
    local s=$1
    s=${s#"${s%%[![:space:]]*}"}
    s=${s%"${s##*[![:space:]]}"}
    printf '%s' "$s"
}

deny=()
warn=()
if [[ -f $protected ]]; then
    while IFS= read -r line || [[ -n $line ]]; do
        line=$(trim "${line%%#*}")
        [[ -z $line ]] && continue
        if [[ $line == warn:* ]]; then
            warn+=("$(trim "${line#warn:}")")
        else
            deny+=("$line")
        fi
    done <"$protected"
fi

# A pattern ending in / covers everything under it; otherwise the exact path.
matches() {
    local path=$1 pattern=$2
    if [[ $pattern == */ ]]; then
        [[ $path == "$pattern"* ]]
    else
        [[ $path == "$pattern" ]]
    fi
}

files=()
if [[ -d $overrides ]]; then
    while IFS= read -r -d '' f; do
        files+=("${f#"$overrides"/}")
    done < <(find "$overrides" -type f ! -name .gitkeep ! -name .DS_Store -print0 | sort -z)
fi

if [[ ${#files[@]} -eq 0 ]]; then
    echo "ui-overrides/ is empty: building the standard catalogue UI"
    exit 0
fi

refused=()
for rel in "${files[@]}"; do
    for pattern in ${deny[@]+"${deny[@]}"}; do
        if matches "$rel" "$pattern"; then
            refused+=("$rel")
            break
        fi
    done
done
if [[ ${#refused[@]} -gt 0 ]]; then
    echo "ui-overrides/ holds protected files (see ui-protected-paths.txt):" >&2
    printf '  %s\n' "${refused[@]}" >&2
    exit 1
fi

replaced=()
added=()
for rel in "${files[@]}"; do
    for pattern in ${warn[@]+"${warn[@]}"}; do
        if matches "$rel" "$pattern"; then
            echo "WARNING: ui-overrides/$rel replaces the catalogue's own; bring it in line by hand at every upgrade"
        fi
    done
    if [[ -e "$app/$rel" ]]; then
        replaced+=("$rel")
    else
        added+=("$rel")
    fi
    mkdir -p "$(dirname "$app/$rel")"
    cp "$overrides/$rel" "$app/$rel"
done

echo "Replaced ${#replaced[@]} file(s):"
[[ ${#replaced[@]} -gt 0 ]] && printf '  %s\n' "${replaced[@]}"
echo "Added ${#added[@]} file(s):"
[[ ${#added[@]} -gt 0 ]] && printf '  %s\n' "${added[@]}"
exit 0
