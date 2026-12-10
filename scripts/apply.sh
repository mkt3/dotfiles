#!/usr/bin/env bash

set -euo pipefail

script_dir="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"

# shellcheck source=/dev/null
. "${script_dir}/common.sh"
# shellcheck source=/dev/null
. "${REPO_DIR}/scripts/nix/setup.sh"
# shellcheck source=/dev/null
. "${REPO_DIR}/scripts/nix/ubuntu_daemon.sh"

run_with_nh_environment() {
    env \
        "NH_FLAKE=${NIX_FLAKE_DIR}" \
        "NH_OS_FLAKE=${NIX_FLAKE_DIR}" \
        "NH_HOME_FLAKE=${NIX_FLAKE_DIR}" \
        "NH_DARWIN_FLAKE=${NIX_FLAKE_DIR}" \
        "$@"
}

run_nixpkgs_nh() {
    run_with_nh_environment \
        nix run nixpkgs#nh -- "$@"
}

run_available_nh() {
    if command -v nh >/dev/null 2>&1; then
        run_with_nh_environment nh "$@"
    else
        run_nixpkgs_nh "$@"
    fi
}

install_apt_packages() {
    local package_output package_indexes index_file
    local have_package_index=false
    local packages=()

    if [ "$DISTRO" != "Ubuntu" ]; then
        return 0
    fi

    package_output=$(nix eval --raw --file "${NIX_FLAKE_DIR}/apt-packages.nix")

    if [ -z "$package_output" ]; then
        return 0
    fi
    mapfile -t packages <<< "$package_output"

    title "Install/Update packages from apt"
    package_indexes=$(apt-get indextargets --format "\$(FILENAME)" 'Created-By: Packages')
    while IFS= read -r index_file; do
        if [[ -s "$index_file" ]]; then
            have_package_index=true
            break
        fi
    done <<< "$package_indexes"
    if [[ $have_package_index == false ]]; then
        sudo apt-get update || return 1
    fi
    sudo apt-get -y install "${packages[@]}"
}

restore_darwin_backups() {
    local file backup
    for file in "$@"; do
        backup="${file}.before-nix-darwin"
        if [[ ! -e "$file" && ! -L "$file" && ( -e "$backup" || -L "$backup" ) ]]; then
            sudo mv -n "$backup" "$file" || warning "Could not restore $file from $backup."
        fi
    done
}

initial_darwin_switch() (
    local file backup
    local -a backups=()
    trap 'exit 130' INT
    trap 'exit 143' TERM
    for file in /etc/shells /etc/nix/nix.conf; do
        backup="${file}.before-nix-darwin"
        if [[ ( -e "$file" || -L "$file" ) && ! -e "$backup" && ! -L "$backup" ]]; then
            backups+=("$file")
            trap 'restore_darwin_backups "${backups[@]}"' EXIT
            sudo mv -n "$file" "$backup"
        fi
    done
    run_nixpkgs_nh "$@"
    trap - EXIT
)

apply_darwin_configuration() {
    local darwin_args=(darwin switch "$NIX_FLAKE_DIR" -H "$HOSTNAME_ENV")
    title "Setup with nix-darwin"
    if ! command -v darwin-rebuild >/dev/null 2>&1; then
        echo "Setting up initial nix-darwin..."
        initial_darwin_switch "${darwin_args[@]}"
    else
        run_available_nh "${darwin_args[@]}"
    fi
}

apply_configuration() {
    case "$DISTRO" in
        Darwin) apply_darwin_configuration ;;
        NixOS)
            title "Setup NixOS"
            run_available_nh os switch "$NIX_FLAKE_DIR" -H "$HOSTNAME_ENV"
            ;;
        Ubuntu)
            title "Install/Update packages from Home Manager"
            run_available_nh home switch "$NIX_FLAKE_DIR" -c "$USER"
            ;;
    esac
}

title "Prepare Nix configuration"
setup_nix_github_token_from_gh
pre_setup_nix
configure_ubuntu_nix_daemon_settings
install_apt_packages
apply_configuration
success "Complete!"
