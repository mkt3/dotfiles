# shellcheck shell=bash

declare -A session_ids=() repo_sessions=()

read_sessions() {
    session_ids=()
    repo_sessions=()
    local id name dir
    while IFS=$'\t' read -r id name dir; do
        session_ids["$name"]=$id
        if [[ $name != "$TMUX_MAIN_SESSION_NAME" ]]; then
            repo_sessions["$dir"]=$id
        fi
    done < <(tmux list-sessions -F $'#{session_id}\t#{session_name}\t#{session_path}' 2>/dev/null)
}

repo_session_name() {
    local dir=$1 name parent owner qualified suffix
    name=${dir##*/}
    name=${name//[:.]/_}
    if [[ $name == "$TMUX_MAIN_SESSION_NAME" || -n ${session_ids[$name]-} ]]; then
        parent=${dir%/*}
        owner=${parent##*/}
        qualified=${owner//[:.]/_}-$name
        name=$qualified
        suffix=2
        while [[ -n ${session_ids[$name]-} ]]; do
            name=$qualified-$suffix
            ((suffix++))
        done
    fi
    printf '%s\n' "$name"
}

print_row() {
    local key=$1 label=$2 session=$3 color icon
    if [[ -n $session ]]; then
        color=32
        icon=$'\ue5fe'
    else
        color=34
        icon=$'\ue5ff'
    fi
    printf '%s\t\033[%sm%s %s\033[0m\n' "$key" "$color" "$icon" "$label"
}

list_candidates() {
    local root repos dir
    root=$(ghq root) || return
    repos=$(ghq list --full-path | sort) || return
    read_sessions
    while IFS= read -r dir; do
        [[ -n $dir ]] || continue
        print_row "$dir" "${dir#"$root"/}" "${repo_sessions[$dir]-}"
    done <<< "$repos"
    print_row "$TMUX_MAIN_SESSION_NAME" "$TMUX_MAIN_SESSION_NAME" "${session_ids[$TMUX_MAIN_SESSION_NAME]-}"
}

find_or_create_session() {
    local selected=$1 dir name id
    # Refresh after the picker closes. A different client may have created a session.
    while true; do
        read_sessions
        if [[ $selected == "$TMUX_MAIN_SESSION_NAME" ]]; then
            dir=$HOME
            name=$TMUX_MAIN_SESSION_NAME
            id=${session_ids[$name]-}
        else
            dir=$selected
            id=${repo_sessions[$dir]-}
            name=
        fi
        [[ -z $id ]] || break

        name=${name:-$(repo_session_name "$dir")}
        if id=$(tmux new-session -dP -F '#{session_id}' -s "$name" -c "$dir"); then
            break
        fi
        # Retry a name collision, but report other creation errors.
        tmux has-session -t "=$name" 2>/dev/null || return 1
    done
    printf '%s\n' "$id"
}

# Publish only to the outer terminal of the affected client.
if [[ $# == 2 && ($1 == --publish || $1 == --clear) ]]; then
    tty=$2
    [[ $tty == /dev/* && -c $tty && -O $tty ]] || exit 0
    value=
    if [[ $1 == --publish ]]; then
        while IFS=$'\t' read -r client pid name dir; do
            [[ $client == "$tty" ]] || continue
            if [[ $name == "$TMUX_MAIN_SESSION_NAME" ]]; then
                value="$pid:main"
            elif [[ $dir == "$GHQ_ROOT/"* ]]; then
                value="$pid:repo:${dir#"$GHQ_ROOT"/}"
            else
                value="$pid:other:$name"
            fi
            break
        done < <(tmux list-clients -F $'#{client_tty}\t#{client_pid}\t#{session_name}\t#{session_path}')
    fi
    printf '\033]1337;SetUserVar=tmux_state=%s\007' "$(printf %s "$value" | base64 -w 0)" > "$tty"
    exit 0
fi

if [[ $# == 2 && $1 == --attach || $# == 3 && $1 == --switch-main ]]; then
    repo=$2
    [[ $repo =~ ^[a-zA-Z0-9_][a-zA-Z0-9_./-]*$ && /$repo/ != */../* ]] || exit 2
    selected=$(ghq list -e -p "$repo")
    if [[ ! -d $selected || $selected != "$GHQ_ROOT/$repo" ]]; then
        echo "Expected one ghq repository: $repo" >&2
        exit 1
    fi
    id=$(find_or_create_session "$selected") || exit $?
    if [[ $1 == --attach ]]; then
        exec tmux attach-session -t "$id"
    fi
    # Recheck after lookup to avoid replacing active work.
    while read -r pid tty name; do
        if [[ $pid == "$3" && $name == "$TMUX_MAIN_SESSION_NAME" ]]; then
            exec tmux switch-client -c "$tty" -t "$id"
        fi
    done < <(tmux list-clients -F '#{client_pid} #{client_tty} #{session_name}')
    echo "The selected tab is no longer on main" >&2
    exit 1
fi

candidates=$(list_candidates)
selected=$(fzf --ansi --height 100% --delimiter=$'\t' --with-nth=2 --accept-nth=1 <<< "$candidates") || exit "$(fzf_exit_code "$?")"
[[ -n $selected ]] || exit 0

id=$(find_or_create_session "$selected") || exit $?

if [[ -n ${TMUX:-} ]]; then
    exec tmux switch-client -t "$id"
fi
exec tmux attach-session -t "$id"
