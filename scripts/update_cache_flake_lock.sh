#!/usr/bin/env bash

set -euo pipefail

script_dir="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"
# shellcheck source=/dev/null
. "${script_dir}/repository.sh"

# shellcheck source=/dev/null
. "${script_dir}/nix/temporary_xdg.sh"
export USER="${USER:-attic-cache-builder}"

# shellcheck source=/dev/null
. "${REPO_DIR}/scripts/common.sh"
# shellcheck source=/dev/null
. "${REPO_DIR}/scripts/nix/setup.sh"

# Target NixOS after common.sh detects the OS of the current machine.
# shellcheck source=/dev/null
. "${REPO_DIR}/scripts/nix/cache_profile.sh"
export DISTRO="$CHECK_DISTRO"

info "Updating nvfetcher sources for the cache builder"
if command -v nvfetcher > /dev/null 2>&1; then
    nvfetcher_command=(nvfetcher)
else
    nvfetcher_command=(nix run github:berberman/nvfetcher --)
fi
"${nvfetcher_command[@]}" \
    -c "${REPO_DIR}/nix/nvfetcher.toml" \
    -o "${REPO_DIR}/nix/_sources"

export NIXOS_HARDWARE_CONFIG_OVERRIDE="${REPO_DIR}/scripts/nix/synthetic-hardware-configuration.nix"

pre_setup_nix
nix flake update --flake "path:${NIX_FLAKE_DIR}"
sync_flake_lock_to_repo "${NIX_FLAKE_DIR}/flake.lock"
