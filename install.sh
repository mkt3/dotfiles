#!/usr/bin/env sh

set -eu

repository=mkt3/dotfiles
INSTALL_DIR="${INSTALL_DIR:-$HOME/workspace/ghq/github.com/$repository}"
REPO_URL="https://github.com/$repository"

# Ubuntu's Home Manager nix.conf may not exist during bootstrap.
if [ -r /etc/os-release ] && (
    # shellcheck source=/dev/null
    . /etc/os-release
    [ "${ID:-}" = ubuntu ]
); then
    export NIX_CONFIG="${NIX_CONFIG:+${NIX_CONFIG}
}use-xdg-base-directories = true"
fi

run_git() {
    nix shell nixpkgs#git --command git "$@"
}

canonical_repo_url() {
    url="${1%/}"
    url="${url%.git}"

    case "$url" in
        git@github.com:*)
            url="https://github.com/${url#git@github.com:}"
            ;;
        ssh://git@github.com/*)
            url="https://github.com/${url#ssh://git@github.com/}"
            ;;
        ssh://git@github.com:22/*)
            url="https://github.com/${url#ssh://git@github.com:22/}"
            ;;
    esac

    printf '%s\n' "$url"
}

verify_existing_checkout() {
    if ! run_git -C "$INSTALL_DIR" rev-parse --resolve-git-dir .git >/dev/null 2>&1; then
        echo "install.sh expected $INSTALL_DIR to be a git repository, but it is not."
        return 1
    fi

    origin_url="$(run_git -C "$INSTALL_DIR" remote get-url origin 2>/dev/null || true)"
    if [ "$(canonical_repo_url "$origin_url")" != "$(canonical_repo_url "$REPO_URL")" ]; then
        echo "install.sh expected $INSTALL_DIR to point to $REPO_URL, but found ${origin_url:-no origin remote}."
        return 1
    fi
}

install_nix() (
    installer="$(mktemp)"
    trap 'rm -f "$installer"' EXIT

    curl -sSfL -o "$installer" https://channels.nixos.org/nix-latest/nix-installer
    sh "$installer" install --enable-flakes
)

load_nix() {
    profile_script=""

    for profile_script in \
        "${HOME}/.nix-profile/etc/profile.d/nix.sh" \
        "/nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh" \
        "/nix/var/nix/profiles/default/etc/profile.d/nix.sh"
    do
        if [ -r "$profile_script" ]; then
            # shellcheck source=/dev/null
            . "$profile_script"
            if command -v nix >/dev/null 2>&1; then
                return 0
            fi
        fi
    done

    command -v nix >/dev/null 2>&1
}

if ! load_nix; then
    install_nix
    if ! load_nix; then
        echo "nix is installed but not available in this shell. Start a new shell and rerun install.sh."
        exit 1
    fi
fi

if [ ! -e "$INSTALL_DIR" ]; then
    echo "Cloning dotfiles..."
    run_git clone "$REPO_URL" "$INSTALL_DIR"
    make_target=apply
else
    verify_existing_checkout
    make_target=upgrade
fi

# shellcheck source=/dev/null
. "${INSTALL_DIR}/nix/home-manager/programs/zsh/env.sh"

nix shell nixpkgs#gnumake nixpkgs#git --command make -C "$INSTALL_DIR" "$make_target"
