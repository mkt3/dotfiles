#!/usr/bin/env bash

set -euo pipefail

NIX_FLAKE_DIR="${XDG_CONFIG_HOME}/nix"
DEFAULT_NIXOS_HARDWARE_CONFIG="/etc/nixos/hardware-configuration.nix"

use_synthetic_nixos_hardware() {
    export NIXOS_HARDWARE_CONFIG_OVERRIDE="${REPO_DIR}/scripts/nix/synthetic-hardware-configuration.nix"
}

setup_nix_github_token_from_gh() {
    if [ "${GUI_ENV:-n}" != "y" ]; then
        return 0
    fi

    if awk '
        { sub(/#.*/, "") }
        $2 == "=" && ($1 == "access-tokens" || $1 == "extra-access-tokens") {
            if ($1 == "access-tokens") found = 0
            for (i = 3; i <= NF; i++)
                if ($i ~ /^github[.]com=./) found = 1
        }
        END { exit !found }
    ' <<< "${NIX_CONFIG:-}"; then
        return 0
    fi

    if ! command -v gh > /dev/null 2>&1; then
        return 0
    fi

    local github_token=""
    github_token=$(gh auth token --hostname github.com 2>/dev/null || true)
    if [ -z "$github_token" ]; then
        return 0
    fi

    export NIX_CONFIG="${NIX_CONFIG:+${NIX_CONFIG}
}extra-access-tokens = github.com=${github_token}"
}

detect_nix_platform() {
    local nix_platform

    if [ -n "${NIX_PLATFORM_OVERRIDE:-}" ]; then
        echo "$NIX_PLATFORM_OVERRIDE"
        return 0
    fi

    nix_platform=$(printf '%s-%s\n' "$ARCH" "$OS" | tr '[:upper:]' '[:lower:]')
    echo "${nix_platform/arm64-darwin/aarch64-darwin}"
}

directory_contains() {
    local ancestor=$1
    local current=$2
    while [[ ! "$current" -ef "$ancestor" ]]; do
        [[ "$current" != / ]] || return 1
        current=${current%/*}
        current=${current:-/}
    done
    return 0
}

sync_flake_sources() (
    local nix_config_dir="$1"
    local nix_main_flake_dir="$2"
    local source_path=""
    local source_name=""

    nix_config_dir=$(CDPATH='' cd -P -- "$nix_config_dir" && pwd -P) || return 1
    mkdir -p -- "$nix_main_flake_dir" || return 1
    nix_main_flake_dir=$(CDPATH='' cd -P -- "$nix_main_flake_dir" && pwd -P) || return 1
    if directory_contains "$nix_config_dir" "$nix_main_flake_dir" ||
       directory_contains "$nix_main_flake_dir" "$nix_config_dir"; then
        printf 'Cannot sync overlapping Nix directories: source=%s destination=%s\n' \
            "$nix_config_dir" "$nix_main_flake_dir" >&2
        return 1
    fi

    local staging staged previous target
    local -a installing=() source_entries=()
    staging=$(mktemp -d "$nix_main_flake_dir/.sync.XXXXXX") || return 1
    staged="$staging/new"
    previous="$staging/old"
    # Called by the EXIT trap for both normal completion and rollback.
    # shellcheck disable=SC2329
    finish_sync() {
        local status=$? name
        if (( status != 0 )); then
            for name in ${installing[@]+"${installing[@]}"}; do
                target="$nix_main_flake_dir/$name"
                # A missing staged entry has already been moved into place.
                if [[ ! -e "$staged/$name" && ! -L "$staged/$name" ]]; then
                    if ! mv -- "$target" "$staged/$name"; then
                        printf 'Could not roll back %s; backups are in %s\n' "$target" "$previous" >&2
                        return 1
                    fi
                fi
            done
            for target in "$previous"/*; do
                if ! mv -- "$target" "$nix_main_flake_dir/"; then
                    printf 'Could not restore all Nix files; backups are in %s\n' "$previous" >&2
                    return 1
                fi
            done
        fi
        rm -rf -- "$staging"
    }
    shopt -s dotglob nullglob
    trap finish_sync EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    mkdir "$staged" "$previous" || return 1
    for source_path in "$nix_config_dir"/*; do
        source_name=${source_path##*/}
        case "$source_name" in
            nix.conf|flake_template.nix) continue ;;
        esac
        source_entries+=("./$source_name")
    done
    tar -C "$nix_config_dir" --exclude='*~' --exclude='.DS_Store' -cf - "${source_entries[@]}" |
        tar -C "$staged" -xf - || return 1
    cp -f "${REPO_DIR}/packages.toml" "$staged/packages.toml" || return 1
    mv -f "$staged/flake.source.nix" "$staged/flake.nix" || return 1

    for source_path in "$staged"/* "$staged/flake_template.nix" "$staged/flake.source.nix"; do
        source_name=${source_path##*/}
        target="$nix_main_flake_dir/$source_name"
        if [[ -e "$target" || -L "$target" ]]; then
            mv -- "$target" "$previous/" || return 1
        fi
        if [[ -e "$source_path" || -L "$source_path" ]]; then
            installing+=("$source_name")
            mv -- "$source_path" "$target" || return 1
        fi
    done
)

sync_flake_lock_to_repo() {
    local source_lock="$1"

    if [ ! -f "$source_lock" ]; then
        echo "flake.lock was not generated: $source_lock" >&2
        return 1
    fi

    cp -f "$source_lock" "${REPO_DIR}/nix/flake.lock"
}

write_host_json() (
    local host_json="$1"
    local nix_platform="$2"
    local os_name="$3"
    local tmp_file

    tmp_file=$(mktemp "${host_json}.tmp.XXXXXX") || return 1
    trap 'rm -f -- "$tmp_file"' EXIT
    env \
        HOST_CONFIG_PLATFORM="$nix_platform" \
        HOST_CONFIG_OS="$os_name" \
        HOST_CONFIG_HOSTNAME="$HOSTNAME_ENV" \
        HOST_CONFIG_USERNAME="$USER" \
        HOST_CONFIG_HOME="$HOME" \
        HOST_CONFIG_DOTFILES_DIR="$REPO_DIR" \
        HOST_CONFIG_IS_GUI="$GUI_ENV" \
        HOST_CONFIG_IS_DEV="$DEV_ENV" \
        nix eval --impure --json --file "${REPO_DIR}/scripts/nix/host-config.nix" > "$tmp_file" || return 1
    chmod 600 "$tmp_file" || return 1
    mv -f "$tmp_file" "$host_json"
)

pre_setup_nix() {
    info "Preparing Nix configuration"

    local host_json="${NIX_FLAKE_DIR}/host.json"
    local hardware_config=""
    local nix_platform=""
    local os_name=""

    nix_platform=$(detect_nix_platform)
    os_name=$(nix_os_name) || return 1
    if [ "$os_name" = nixos ]; then
        hardware_config="${NIXOS_HARDWARE_CONFIG_OVERRIDE:-$DEFAULT_NIXOS_HARDWARE_CONFIG}"
        if [ ! -f "$hardware_config" ] || [ ! -r "$hardware_config" ]; then
            error "NixOS hardware configuration missing or unreadable: $hardware_config"
        fi
    fi

    sync_flake_sources "${REPO_DIR}/nix" "$NIX_FLAKE_DIR"
    if [ -n "$hardware_config" ]; then
        cp -f "$hardware_config" "${NIX_FLAKE_DIR}/systems/nixos/hardware-configuration.nix"
    fi
    write_host_json "$host_json" "$nix_platform" "$os_name"

    info "Finished pre-setup for nix"
}
