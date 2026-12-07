#!/usr/bin/env bash

set -euo pipefail

rg --files -0 -g '*.sh' -g sketchybarrc -g pre-commit "$1" | xargs -0 shellcheck
