#!/usr/bin/env bash

ensure_trusted_users() {
    awk -v user="$1" -f "${REPO_DIR}/scripts/nix/ensure-trusted-users.awk"
}

restart_ubuntu_nix_daemon() {
    if command -v systemctl >/dev/null 2>&1 && systemctl list-unit-files nix-daemon.service >/dev/null 2>&1; then
        sudo systemctl restart nix-daemon.service || warning "Failed to restart nix-daemon.service. Restart it manually before running Nix commands with flake nixConfig."
    else
        warning "Restart the Nix daemon before running Nix commands with flake nixConfig."
    fi
}

configure_ubuntu_nix_daemon_settings() (
    if [ "${DISTRO:-}" != "Ubuntu" ]; then
        return 0
    fi

    if ! command -v sudo >/dev/null 2>&1; then
        warning "Skipping Nix daemon trusted-users setup because sudo is unavailable."
        return 0
    fi

    local nix_conf="/etc/nix/nix.custom.conf"
    local tmp_file=""
    tmp_file=$(mktemp)

    trap 'rm -f "$tmp_file"' EXIT

    sudo mkdir -p "$(dirname "$nix_conf")"
    sudo touch "$nix_conf"
    sudo cat "$nix_conf" | ensure_trusted_users "$USER" > "$tmp_file"

    if sudo cmp -s "$tmp_file" "$nix_conf"; then
        info "Nix daemon trusted-users is already configured for Ubuntu."
        return 0
    fi

    sudo install -m 0644 "$tmp_file" "$nix_conf"
    info "Updated $nix_conf to trust the current user."

    restart_ubuntu_nix_daemon
)
