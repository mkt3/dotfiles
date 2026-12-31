# shellcheck shell=bash
target=${1:-}
if [[ ! $target =~ ^([a-zA-Z0-9_][a-zA-Z0-9_.-]*):([a-zA-Z0-9_][a-zA-Z0-9_./-]*)$ ]]; then
    exit 0
fi
host=${BASH_REMATCH[1]}
repo=${BASH_REMATCH[2]}
if [[ ${2:-} == --attach ]]; then
    if [[ $host != local ]]; then
        printf '\033]1337;SetUserVar=ssh_host=%s\007' "$(printf %s "$host" | base64)"
        exec ssh -t -- "$host" tmux-session --attach "$repo"
    fi
    exec tmux-session --attach "$repo"
fi

unset WEZTERM_PANE WEZTERM_UNIX_SOCKET
panes=$(wezterm cli --no-auto-start list --format json) || {
    echo "Cannot list WezTerm tabs. No new tab was opened." >&2
    exit 1
}
match=$(jq -sr --arg host "$host" --arg repo "$repo" '
  if length == 1 and (.[0] | type == "array") then .[0]
  else error("Invalid WezTerm tab list") end |
  [ .[] | .pane_id as $pane |
    (.tab_title // "" | split(":")) as $t |
    select($t[:3] == ["ghq", $host, ($pane | tostring)] and (($t[3] // "") | test("^[0-9]+$"))) |
    if $t[4:] == ["repo", $repo] then [0, $pane, $t[3]]
    elif $t[4:] == ["main"] then [1, $pane, $t[3]]
    else empty end ] | sort | .[0] // empty | @tsv' <<< "$panes") || exit 1
read -r switch pane pid <<< "$match"
# Explicit focus-only requests must never start SSH.
if [[ ${2:-} == --no-ssh && $host != local && $switch != 0 ]]; then
    exit 77
fi
if [[ -z $match ]]; then
    # Use the same GUI instance and window as the existing host tabs.
    window=$(jq -er --arg host "$host" '
      (map(select(.tab_title == $host or ((.tab_title // "") | startswith("ghq:" + $host + ":"))))
       + .)[0].window_id // error("No existing WezTerm window")' <<< "$panes") || exit 1
    pane=$(wezterm cli --no-auto-start spawn --window-id "$window" -- "$0" "$target" --attach) || exit 1
elif [[ $switch == 1 ]]; then
    command=(tmux-session)
    if [[ $host != local ]]; then
        command=(ssh -o BatchMode=yes -- "$host" tmux-session)
    fi
    "${command[@]}" --switch-main "$repo" "$pid"
fi
wezterm cli --no-auto-start activate-pane --pane-id "$pane"
if [[ $OSTYPE == darwin* ]]; then
    # Launch Services can resolve "WezTerm" to a second Nix app bundle.
    gui_pid=$(wezterm cli --no-auto-start list-clients --format json |
        jq -er 'if length == 1 then .[0].pid else error("Ambiguous WezTerm GUI") end')
    [[ $gui_pid =~ ^[1-9][0-9]*$ ]] || exit 1
    /usr/bin/osascript -l JavaScript - "$gui_pid" <<'JXA'
ObjC.import('AppKit')
function run(argv) {
  const gui = $.NSRunningApplication.runningApplicationWithProcessIdentifier(Number(argv[0]))
  if (!gui.activateWithOptions($.NSApplicationActivateIgnoringOtherApps)) {
    throw new Error('Could not activate the running WezTerm GUI')
  }
}
JXA
fi
