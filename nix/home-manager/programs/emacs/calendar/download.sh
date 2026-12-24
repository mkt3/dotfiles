#!/usr/bin/env bash
# File IDs belong to the local Google account, outside the dotfiles repository.
set -euo pipefail
umask 077
destination=${1:?Expected the absolute Org GTD directory}
config="${XDG_CONFIG_HOME:-$HOME/.config}/org-calendar"
mkdir -p "$destination"
staging=$(mktemp -d)
trap 'rm -rf "$staging"' EXIT

for name in Personal Home; do
    id=$(<"$config/$name.id")
    [[ $id =~ ^[[:alnum:]_-]+$ && $id != -* ]] || exit 1
    (cd "$staging" && gdrive files download "$id")
    file="$staging/$name.org"
    grep -qxF '#+GCAL_VERSION: 1' "$file"
    # Reject swapped file IDs and unscoped calendar records.
    awk -v prefix="$name/" '/^:GCAL_ID: |^#\+GCAL_CANCELLED: / && index($2, prefix) != 1 {exit 1}' "$file"
done

for name in Personal Home; do
    file="$staging/$name.org"
    target="$destination/$name.org"
    if ! cmp -s "$file" "$target"; then
        temp=$(mktemp "$destination/.$name.XXXXXXXX")
        cp "$file" "$temp"
        mv -f "$temp" "$target"
    fi
done
