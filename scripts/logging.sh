#!/usr/bin/env bash

COLOR_GRAY="\033[1;38;5;243m"
COLOR_BLUE="\033[1;34m"
COLOR_GREEN="\033[1;32m"
COLOR_RED="\033[1;31m"
COLOR_PURPLE="\033[1;35m"
COLOR_YELLOW="\033[1;33m"
COLOR_NONE="\033[0m"

title() {
    printf '\n%b=============================================%b\n' "$COLOR_GRAY" "$COLOR_NONE"
    printf '%b%s%b\n' "$COLOR_PURPLE" "$1" "$COLOR_NONE"
    printf '%b---------------------------------------------%b\n' "$COLOR_GRAY" "$COLOR_NONE"
}

error() {
    printf '%bError: %b%s\n' "$COLOR_RED" "$COLOR_NONE" "$1" >&2
    exit 1
}

warning() {
    printf '%bWarning: %b%s\n' "$COLOR_YELLOW" "$COLOR_NONE" "$1" >&2
}

info() {
    printf '%bInfo: %b%s\n' "$COLOR_BLUE" "$COLOR_NONE" "$1"
}

success() {
    printf '%b%s%b\n' "$COLOR_GREEN" "$1" "$COLOR_NONE"
}
