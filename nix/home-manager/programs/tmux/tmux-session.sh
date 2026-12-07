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
    local key=$1 label=$2 session=$3
    if [[ -n $session ]]; then
        printf '%s\t\033[32m\ue5fe %s\033[0m\n' "$key" "$label"
    else
        printf '%s\t\033[34m\ue5ff %s\033[0m\n' "$key" "$label"
    fi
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

candidates=$(list_candidates)
selected=$(fzf --ansi --height 100% --delimiter=$'\t' --with-nth=2 --accept-nth=1 <<< "$candidates") || {
    status=$?
    case $status in
        1|130) exit 0 ;;
        *) exit "$status" ;;
    esac
}
[[ -n $selected ]] || exit 0

id=$(find_or_create_session "$selected") || exit $?

if [[ -n ${TMUX:-} ]]; then
    exec tmux switch-client -t "$id"
fi
exec tmux attach-session -t "$id"
