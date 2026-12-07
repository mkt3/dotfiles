# shellcheck shell=sh

# Platform Arch
OS="$(uname -s)"
ARCH="$(uname -m)"
export OS ARCH
DISTRO="$OS"
if [ "$DISTRO" = "Linux" ]; then
    DISTRO=$(awk -F= '$1 == "NAME" { gsub(/"/, "", $2); print $2 }' /etc/os-release)
fi
export DISTRO

# PATH
XDG_STATE_HOME=${XDG_STATE_HOME:-${HOME}/.local/state}
XDG_CONFIG_HOME=${XDG_CONFIG_HOME:-${HOME}/.config}
XDG_CACHE_HOME=${XDG_CACHE_HOME:-${HOME}/.cache}
export XDG_STATE_HOME XDG_CONFIG_HOME XDG_CACHE_HOME

if [ -d /proc/driver/nvidia/gpus ] && [ -n "$(ls -A /proc/driver/nvidia/gpus 2>/dev/null)" ]; then
    export CUDA_CACHE_PATH="${XDG_CACHE_HOME}/nv"
fi

_dotfiles_nix_default_profile=/nix/var/nix/profiles/default
_dotfiles_nix_bin_path="/run/current-system/sw/bin:${_dotfiles_nix_default_profile}/bin"
if [ "$DISTRO" = "NixOS" ]; then
    export PATH="${_dotfiles_nix_bin_path}:${PATH}"
    export PATH="${XDG_STATE_HOME}/nix/profiles/profile/bin:/etc/profiles/per-user/${USER}/bin:/run/wrappers/bin:${PATH}"
elif [ "$DISTRO" = "Darwin" ]; then
    MAC_DEFAULT_PATH="/usr/local/bin:/usr/bin:/bin:/usr/local/sbin:/usr/sbin:/sbin"
    export SHELL_SESSIONS_DISABLE=1

    # homebrew
    export PATH="/opt/homebrew/bin:${MAC_DEFAULT_PATH}"

    # nix
    export NIX_USER_PROFILE_DIR="/etc/profiles/per-user/${USER}"
    export PATH="${_dotfiles_nix_bin_path}:${PATH}"
    export PATH="${NIX_USER_PROFILE_DIR}/bin:${PATH}"
    export NIX_SSL_CERT_FILE="${_dotfiles_nix_default_profile}/etc/ssl/certs/ca-bundle.crt"
    export XDG_CONFIG_DIRS="/run/current-system/sw/etc/xdg:${_dotfiles_nix_default_profile}/etc/xdg"
    export XDG_DATA_DIRS="/run/current-system/sw/share:${_dotfiles_nix_default_profile}/share"
    export NIX_PROFILES="${_dotfiles_nix_default_profile} /run/current-system/sw ${NIX_USER_PROFILE_DIR}"

    if [ ! -w /nix/var/nix/db ]; then
        export NIX_REMOTE=daemon
    fi
else
    LINUX_DEFAULT_PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"
    export PATH="${LINUX_DEFAULT_PATH}:${PATH}"

    if [ -e "${_dotfiles_nix_default_profile}/etc/profile.d/nix-daemon.sh" ]; then
        # shellcheck source=/dev/null
        . "${_dotfiles_nix_default_profile}/etc/profile.d/nix-daemon.sh"
    fi

    export PATH="${XDG_STATE_HOME}/nix/profiles/profile/bin:${_dotfiles_nix_default_profile}/bin:${PATH}"
    export LOCALE_ARCHIVE="/usr/lib/locale/locale-archive"
    export PATH="/usr/local/cuda/bin:${PATH}"
fi

export PATH="${HOME}/.local/bin:${PATH}"
unset _dotfiles_nix_default_profile _dotfiles_nix_bin_path
