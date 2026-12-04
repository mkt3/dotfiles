#!/usr/bin/env bash

set -euo pipefail

paper_notes_dir="$1"
org_roam_dir="$2"
paper_link="$3"

if [[ -d "$paper_notes_dir/papers" && -d "$org_roam_dir" ]]; then
  mkdir -p "${paper_link%/*}"

  if [[ -L "$paper_link" ]]; then
    if [[ "$(readlink "$paper_link")" != "$paper_notes_dir/papers" ]]; then
      echo "paper notes: existing Org-roam link points elsewhere: $paper_link" >&2
    fi
  elif [[ -e "$paper_link" ]]; then
    echo "paper notes: skipping Org-roam link because the path already exists: $paper_link" >&2
  elif ! ln -s "$paper_notes_dir/papers" "$paper_link"; then
    echo "paper notes: could not create the Org-roam link: $paper_link" >&2
  fi
fi
