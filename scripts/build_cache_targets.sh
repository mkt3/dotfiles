#!/usr/bin/env bash

set -euo pipefail

script_dir="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck source=/dev/null
. "${script_dir}/repository.sh"
# shellcheck source=/dev/null
. "${REPO_DIR}/scripts/nix/cache_profile.sh"

output_file="${CACHE_TARGETS_OUTPUT:-}"
if [[ -d $output_file ]]; then
    printf 'Expected an output file, got a directory: %s\n' "$output_file" >&2
    exit 1
fi
if [[ -n $output_file ]]; then
    pending_file=$(mktemp -- "${output_file}.XXXXXX")
else
    pending_file=$(mktemp)
fi
trap 'rm -f -- "$pending_file"' EXIT

printf 'Building cache target %s\n' "$HOSTNAME_ENV" >&2
check_flake_script="${REPO_DIR}/scripts/check_flake.sh"
REPO_DIR="$REPO_DIR" \
USE_SYNTHETIC_NIXOS_HARDWARE="y" \
SKIP_FLAKE_SHOW="y" \
BUILD_OUTPUT_FILE="$pending_file" \
    bash "$check_flake_script" > /dev/null

store_path="$(<"$pending_file")"
if [ -z "$store_path" ]; then
    printf 'Cache target %s did not produce a store path\n' "$HOSTNAME_ENV" >&2
    exit 1
fi

printf 'Built cache target %s: %s\n' "$HOSTNAME_ENV" "$store_path" >&2

if [[ -n $output_file ]]; then
    mv -f -- "$pending_file" "$output_file"
fi
cat -- "${output_file:-$pending_file}"
