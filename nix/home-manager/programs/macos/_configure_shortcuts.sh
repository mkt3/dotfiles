#!/usr/bin/env bash

set -euo pipefail

# Keep these settings imperative because defaults(1) must merge them into
# dictionaries that can also contain entries managed outside this repository.
disable_shortcut() {
  local plist=${2:-'<dict><key>enabled</key><false/></dict>'}
  /usr/bin/defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add "$1" "$plist"
}

# Disable Spotlight's Cmd+Space because the window manager uses it for fullscreen.
disable_shortcut 64 "<dict><key>enabled</key><false/><key>value</key><dict><key>parameters</key><array><integer>65535</integer><integer>49</integer><integer>1048576</integer></array><key>type</key><string>standard</string></dict></dict>"

# Disable the macOS input-source shortcuts because macSKK manages input.
disable_shortcut 60
disable_shortcut 61

# Disable the dictation shortcut.
disable_shortcut 164
