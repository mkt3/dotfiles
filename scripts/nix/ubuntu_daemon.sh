#!/usr/bin/env bash

ensure_trusted_users() {
    awk -v user="$1" '
        function missing_users(setting,    users, count, i, has_root, has_user, missing) {
            count = split(substr(setting, index(setting, "=") + 1), users, " ")
            for (i = 1; i <= count; i++) {
                if (users[i] == "root") has_root = 1
                if (users[i] == user) has_user = 1
            }
            if (!has_root) missing = " root"
            if (!has_user && user != "root") missing = missing " " user
            return missing
        }
        /^[[:space:]]*trusted-users[[:space:]]*=/ {
            seen = 1
            match($0, /[[:space:]]*(#.*)?$/)
            suffix = substr($0, RSTART)
            setting = substr($0, 1, RSTART - 1)
            missing = missing_users(setting)
            if (missing != "") {
                if (suffix ~ /^#/) suffix = " " suffix
                $0 = setting missing suffix
            }
        }
        { print }
        END {
            if (!seen) print "trusted-users =" missing_users("")
        }
    '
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

    if command -v systemctl >/dev/null 2>&1 && systemctl list-unit-files nix-daemon.service >/dev/null 2>&1; then
        sudo systemctl restart nix-daemon.service || warning "Failed to restart nix-daemon.service. Restart it manually before running Nix commands with flake nixConfig."
    else
        warning "Restart the Nix daemon before running Nix commands with flake nixConfig."
    fi
)
