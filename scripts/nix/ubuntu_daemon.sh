#!/usr/bin/env bash

ensure_trusted_users() {
    awk -v user="$1" -f "${REPO_DIR}/scripts/nix/ensure-trusted-users.awk"
}

restart_ubuntu_nix_daemon() {
    if command -v systemctl >/dev/null 2>&1 && systemctl list-unit-files nix-daemon.service >/dev/null 2>&1; then
        if sudo systemctl restart nix-daemon.service; then
            return 0
        fi
        warning "Failed to restart nix-daemon.service; the next apply will retry."
    else
        warning "Restart the Nix daemon before running Nix commands with flake nixConfig."
    fi
    return 1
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
    local restart_pending="${nix_conf}.restart-pending"
    local tmp_file=""
    tmp_file=$(mktemp)

    trap 'rm -f "$tmp_file"' EXIT

    sudo mkdir -p "$(dirname "$nix_conf")"
    if sudo test -e "$nix_conf"; then
        sudo cat "$nix_conf" | ensure_trusted_users "$USER" > "$tmp_file"
    else
        ensure_trusted_users "$USER" < /dev/null > "$tmp_file"
    fi

    if sudo cmp -s "$tmp_file" "$nix_conf"; then
        if ! sudo test -e "$restart_pending"; then
            info "Nix daemon trusted-users is already configured for Ubuntu."
            return 0
        fi
    else
        sudo touch "$restart_pending" || return 1
        if sudo test -e "$nix_conf"; then
            sudo cp -- "$tmp_file" "$nix_conf" || return 1
        else
            sudo install -m 0644 "$tmp_file" "$nix_conf" || return 1
        fi
        info "Updated $nix_conf to trust the current user."
    fi
    if restart_ubuntu_nix_daemon; then
        sudo rm -f -- "$restart_pending"
    fi
)
