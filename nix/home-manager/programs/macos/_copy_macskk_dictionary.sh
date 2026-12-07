#!/usr/bin/env bash

set -euo pipefail

# macSKK cannot read a dictionary through a symbolic link outside its sandbox.
# Deploy a regular-file copy from the Git-managed source when it is available.
shared_skk_source="$1"
macskk_dictionary_dir="$HOME/Library/Containers/net.mtgto.inputmethod.macSKK/Data/Documents/Dictionaries"
dictionary_name=${shared_skk_source##*/}
macskk_shared_skk="$macskk_dictionary_dir/$dictionary_name"

[[ -f "$shared_skk_source" ]] || exit 0

/bin/mkdir -p "$macskk_dictionary_dir"
if [[ -d "$macskk_shared_skk" && ! -L "$macskk_shared_skk" ]]; then
  printf 'Expected a dictionary file, found a directory: %s\n' "$macskk_shared_skk" >&2
  exit 1
fi
if [[ ! -L "$macskk_shared_skk" && -f "$macskk_shared_skk" ]] && /usr/bin/cmp -s "$shared_skk_source" "$macskk_shared_skk"; then
  exit 0
fi

staged=$(/usr/bin/mktemp "$macskk_dictionary_dir/.$dictionary_name.XXXXXX")
trap '/bin/rm -f "$staged"' EXIT
/bin/cp "$shared_skk_source" "$staged"
/bin/mv -fh "$staged" "$macskk_shared_skk"
