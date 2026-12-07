#!/usr/bin/env bash

set -euo pipefail

script_dir="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck source=/dev/null
. "${script_dir}/repository.sh"
# shellcheck source=/dev/null
. "${REPO_DIR}/scripts/nix/cache_profile.sh"

tmp_dir=$(mktemp -d)
tmp_dir="$(CDPATH='' cd -- "$tmp_dir" && pwd -P)"
pending_file=""
cleanup() {
    if [[ -n $pending_file ]]; then
        rm -f -- "$pending_file"
    fi
    rm -rf -- "$tmp_dir"
}
trap cleanup EXIT

output_file="${CACHE_TARGETS_OUTPUT:-${tmp_dir}/store-paths}"
if [[ -d $output_file ]]; then
    printf 'Expected an output file, got a directory: %s\n' "$output_file" >&2
    exit 1
fi
pending_file=$(mktemp "${output_file}.XXXXXX")

printf 'Building cache target %s\n' "$HOSTNAME_ENV" >&2
env \
    REPO_DIR="$REPO_DIR" \
    USE_SYNTHETIC_NIXOS_HARDWARE="y" \
    SKIP_FLAKE_SHOW="y" \
    BUILD_OUTPUT_FILE="$pending_file" \
    /usr/bin/env bash "${REPO_DIR}/scripts/check_flake.sh" > /dev/null

store_path="$(<"$pending_file")"
if [ -z "$store_path" ]; then
    printf 'Cache target %s did not produce a store path\n' "$HOSTNAME_ENV" >&2
    exit 1
fi

printf 'Built cache target %s: %s\n' "$HOSTNAME_ENV" "$store_path" >&2

mv -f -- "$pending_file" "$output_file"
cat "$output_file"
