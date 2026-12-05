#!/usr/bin/env bash

if [ -z "${REPO_DIR:-}" ]; then
    REPO_DIR="$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
fi
