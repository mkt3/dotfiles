# shellcheck shell=bash

readonly main_session_name=@mainSessionName@
declare -A session_ids=() repo_sessions=()

read_sessions() {
    session_ids=()
    repo_sessions=()
    local id name dir
    while IFS=$'\t' read -r id name dir; do
        session_ids["$name"]=$id
        if [[ $name != "$main_session_name" ]]; then
            repo_sessions["$dir"]=$id
        fi
    done < <(tmux list-sessions -F $'#{session_id}\t#{session_name}\t#{session_path}' 2>/dev/null)
}

repo_session_name() {
    local dir=$1 name parent owner qualified suffix
    name=${dir##*/}
    name=${name//[:.]/_}
    if [[ $name == "$main_session_name" || -n ${session_ids[$name]-} ]]; then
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

root=$(ghq root)
repos=$(ghq list --full-path | sort)
read_sessions
list_candidates() {
    local dir
    while IFS= read -r dir; do
        [[ -n $dir ]] || continue
        print_row "$dir" "${dir#"$root"/}" "${repo_sessions[$dir]-}"
    done <<< "$repos"
    print_row "$main_session_name" "$main_session_name" "${session_ids[$main_session_name]-}"
}

if ! selected=$(fzf --ansi --height 100% --delimiter=$'\t' --with-nth=2 --accept-nth=1 < <(list_candidates)); then
    exit 0
fi
[[ -n $selected ]] || exit 0

# Refresh after the picker closes. A different client may have created a session.
while true; do
    read_sessions
    if [[ $selected == "$main_session_name" ]]; then
        dir=$HOME
        name=$main_session_name
        id=${session_ids[$name]-}
        [[ -z $id ]] || break
    else
        dir=$selected
        id=${repo_sessions[$dir]-}
        [[ -z $id ]] || break

        name=$(repo_session_name "$dir")
    fi
    if id=$(tmux new-session -dP -F '#{session_id}' -s "$name" -c "$dir"); then
        break
    fi
    # Retry a name collision, but report other creation errors.
    tmux has-session -t "=$name" 2>/dev/null || exit 1
done

if [[ -n ${TMUX:-} ]]; then
    exec tmux switch-client -t "$id"
fi
exec tmux attach-session -t "$id"
