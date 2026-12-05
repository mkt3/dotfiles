#!/usr/bin/env bash

set -euo pipefail

script_dir="$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)"

# shellcheck source=/dev/null
. "${script_dir}/common.sh"
# shellcheck source=/dev/null
. "${REPO_DIR}/scripts/nix/setup.sh"

NIX_DIR="${XDG_CONFIG_HOME}/nix"

run_with_nh_environment() {
    env \
        "NH_FLAKE=${NIX_DIR}" \
        "NH_OS_FLAKE=${NIX_DIR}" \
        "NH_HOME_FLAKE=${NIX_DIR}" \
        "NH_DARWIN_FLAKE=${NIX_DIR}" \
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
    local package
    local package_output
    local packages=()
    local is_dev=false is_gui=false

    if [ "$DISTRO" != "Ubuntu" ]; then
        return 0
    fi

    [[ ${DEV_ENV:-n} == y ]] && is_dev=true
    [[ ${GUI_ENV:-n} == y ]] && is_gui=true
    package_output=$(nix eval --raw --file "${REPO_DIR}/nix/apt-packages.nix" \
        --apply "packages: packages { isDev = $is_dev; isGUI = $is_gui; }")

    while IFS= read -r package; do
        if [ -n "$package" ]; then
            packages+=("$package")
        fi
    done <<< "$package_output"

    if [ ${#packages[@]} -eq 0 ]; then
        return 0
    fi

    title "Install/Update packages from apt"
    sudo apt-get -y install "${packages[@]}"
}

backup_before_nix_darwin() {
    local file="$1"
    local backup="${file}.before-nix-darwin"
    if [[ ( -e "$file" || -L "$file" ) && ! -e "$backup" && ! -L "$backup" ]]; then
        sudo mv -n "$file" "$backup"
    fi
}

apply_configuration() {
    case "$DISTRO" in
        Darwin)
            local darwin_args=(darwin switch "$NIX_DIR" -H "$HOSTNAME_ENV")
            title "Setup with nix-darwin"
            if ! command -v darwin-rebuild >/dev/null 2>&1; then
                echo "Setting up initial nix-darwin..."
                backup_before_nix_darwin /etc/shells
                backup_before_nix_darwin /etc/nix/nix.conf
                NIX_SSL_CERT_FILE=/nix/var/nix/profiles/default/etc/ssl/certs/ca-bundle.crt \
                    run_nixpkgs_nh "${darwin_args[@]}"
            else
                run_available_nh "${darwin_args[@]}"
            fi
            ;;
        NixOS)
            title "Setup NixOS"
            run_available_nh os switch "$NIX_DIR" -H "$HOSTNAME_ENV"
            ;;
        *)
            title "Install/Update packages from Home Manager"
            run_available_nh home switch "$NIX_DIR" -c "$USER"
            ;;
    esac
}

title "Prepare Nix configuration"
NIX_GITHUB_TOKEN_LOG=n setup_nix_github_token_from_gh
pre_setup_nix
configure_ubuntu_nix_daemon_settings
install_apt_packages
apply_configuration
success "Complete!"
