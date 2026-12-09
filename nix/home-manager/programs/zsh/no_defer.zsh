# Tmux
if [[ -z $TMUX ]]; then
    function _tmux_session_widget {
        zle .push-line
        BUFFER='tmux-session'
        CURSOR=$#BUFFER
        zle .accept-line
    }
    zle -N _tmux_session_widget
    bindkey '^Qo' _tmux_session_widget

    if [[ $- == *l* && "$TERM" != "dumb" && "$TERM" != "xterm-ghostty" ]]; then
        tmux new-session -A -s @mainSessionName@
    fi
fi

# Completion
if [[ -d ${ZSH_COMPLETION_DIR:-} ]]; then
    fpath+=("$ZSH_COMPLETION_DIR")
fi

# Prompt
autoload -Uz colors add-zsh-hook
colors

## Left prompt
if [ -n "${SSH_CONNECTION}" ]; then
    local host_color="cyan"

else
    local host_color="green"
fi

if [[ "$OS" == 'Darwin' ]];then
   OS_FONT=$'\Uf179 '
elif [[ "$OS" == 'Linux' ]];then
   OS_FONT=$'\Uf17c '
fi

USER_FONT=$'\Uf007 '
prompt_common_0="%{%(?.${fg[$host_color]}.${fg[red]})%}[${USER_FONT}%n${OS_FONT}%m]%{${reset_color}%}%u"

function _set_left_prompt {
    local timestamp=${1-}
    prompt_env_label=""
    if [[ -n ${VIRTUAL_ENV:-} ]]; then
        local env_dir=${VIRTUAL_ENV:a}
        local env_name=${env_dir:h:t}
        if [[ ${env_dir:t} != .venv ]]; then
            env_name="${env_name:+${env_name}/}${env_dir:t}"
        fi
        prompt_env_label="("$'\Ue606 '"${env_name//\%/%%})"
    fi
    local trailing_slash="/"
    [[ "$PWD" == "/" ]] && trailing_slash=""
    local directory_prompt=$'\Uf115 '"%~${trailing_slash}"$'\n'
    PROMPT="${prompt_common_0}${prompt_git}${directory_prompt}\${prompt_env_label}${timestamp}%# "
}

setopt prompt_subst
prompt_git=''
if (( $+functions[gitprompt] )); then
    prompt_git='$(gitprompt)'
fi

add-zsh-hook precmd _set_left_prompt

function _date_exec {
    # zsh-abbr calls this widget with prompt_subst disabled.
    setopt localoptions prompt_subst
    _set_left_prompt '[%D{%Y/%m/%d} %*] '
    zle .reset-prompt
    zle .accept-line
}

zle -N accept-line _date_exec

function format_duration() {
    local total_seconds=$1
    local hours=$(( total_seconds / 3600 ))
    local minutes=$(( (total_seconds % 3600) / 60 ))
    local seconds=$(( total_seconds % 60 ))

    local -a parts=()
    (( hours > 0 )) && parts+=("${hours}h")
    (( hours > 0 || minutes > 0 )) && parts+=("${minutes}m")
    parts+=("${seconds}s")
    print -r -- "${(j: :)parts}"
}

function _time_and_date_precmd() {
    [[ -n ${TIMER_START:-} ]] || return 0
    local duration=$(( SECONDS - TIMER_START ))

    if (( duration > 300 )); then
        print -P -- "\nCommand finished at %D{%Y-%m-%d %H:%M:%S}, took $(format_duration "$duration")"
    fi

    TIMER_START=""
}

function _time_and_date_preexec() {
    TIMER_START=$SECONDS
}

add-zsh-hook preexec _time_and_date_preexec
add-zsh-hook precmd _time_and_date_precmd

zstyle ':completion:*' matcher-list 'm:{a-z}={A-Z}'
