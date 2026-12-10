#!/usr/bin/env bash

temporary_xdg_dir=$(mktemp -d)
temporary_xdg_dir="$(CDPATH='' cd -- "$temporary_xdg_dir" && pwd -P)"
trap 'rm -rf -- "$temporary_xdg_dir"' EXIT

export XDG_CONFIG_HOME="${temporary_xdg_dir}/config"
# The temporary config directory hides Home Manager's nix.conf.
export NIX_CONFIG="${NIX_CONFIG:+${NIX_CONFIG}
}use-xdg-base-directories = true"
