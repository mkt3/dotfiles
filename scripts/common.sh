#!/usr/bin/env bash

set -euo pipefail

common_script_dir="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
. "${common_script_dir}/repository.sh"
# shellcheck source=/dev/null
. "${common_script_dir}/logging.sh"

# shellcheck source=/dev/null
. "${REPO_DIR}/nix/home-manager/programs/zsh/env.sh"

nix_os_name() {
    case "$DISTRO" in
        Darwin) printf 'darwin\n' ;;
        NixOS) printf 'nixos\n' ;;
        Ubuntu) printf 'ubuntu\n' ;;
        *) error "Unsupported operating system: $DISTRO. Expected Darwin, NixOS, or Ubuntu." ;;
    esac
}
