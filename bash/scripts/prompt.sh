#!/usr/bin/env bash

[[ ${bashbase_prompt_loaded:-0} == 1 ]] && return 0
bashbase_prompt_loaded=1

bashbase_prompt_register() {
    local hook=$1
    local declaration existing
    declaration=$(declare -p PROMPT_COMMAND 2>/dev/null) || declaration=
    if [[ $declaration == "declare -a"* ]]; then
        for existing in "${PROMPT_COMMAND[@]}"; do
            [[ $existing == "$hook" ]] && return 0
        done
        PROMPT_COMMAND+=("$hook")
    else
        case ";${PROMPT_COMMAND:-};" in
            *";${hook};"* ) ;;
            *) PROMPT_COMMAND="${PROMPT_COMMAND:+$PROMPT_COMMAND; }$hook" ;;
        esac
    fi
}

bashbase_prompt_title() {
    local title=${PWD/#$HOME/\~}

    if [[ -n ${SSH_CONNECTION:-} || -n ${SSH_TTY:-} ]]; then
        title="${HOSTNAME%%.*}: $title"
    fi

    title=${title//[[:cntrl:]]/}
    printf '\033]0;%s\007' "$title"
}

bashbase_prompt_field() {
    local value
    case $1 in
        git_branch) value=${BASHBASE_PROMPT_GIT_BRANCH:-} ;;
        git_indicators) value=${BASHBASE_PROMPT_GIT_INDICATORS:-} ;;
        venv) value=${BASHBASE_PROMPT_VENV_NAME:-} ;;
        *) return 2 ;;
    esac
    value=${value//[[:cntrl:]]/}
    printf '%s' "$value"
}

# Untrusted prompt text is emitted by substitutions, so Bash won't parse it again as PS1 syntax.
bashbase_prompt_update() {
    local status=$?
    local git_info
    git_info=$(bashbase_git_info 2>/dev/null) || git_info=
    if [ -n "$git_info" ]; then
        BASHBASE_PROMPT_GIT_BRANCH=${git_info%%$'\t'*}
        BASHBASE_PROMPT_GIT_INDICATORS=${git_info#*$'\t'}
    else
        BASHBASE_PROMPT_GIT_BRANCH=
        BASHBASE_PROMPT_GIT_INDICATORS=
    fi

    local venv_path=${VIRTUAL_ENV%/}
    BASHBASE_PROMPT_VENV_NAME=${venv_path##*/}

    PS1='\[$(bashbase_prompt_title)\]\n╭─ '"${BASHBASE_PROMPT_USERNAME}"'\u@\h '"${BASHBASE_PROMPT_DIRECTORY}"'\w'"${BASHBASE_PROMPT_NORMAL}"
    if [ -n "$BASHBASE_PROMPT_GIT_BRANCH" ]; then
        PS1+=" ${BASHBASE_PROMPT_GIT}[\$(bashbase_prompt_field git_branch)"
        if [ -n "$BASHBASE_PROMPT_GIT_INDICATORS" ]; then
            PS1+=" ${BASHBASE_PROMPT_GIT_STATUS}\$(bashbase_prompt_field git_indicators)"
        fi
        PS1+="${BASHBASE_PROMPT_GIT}]${BASHBASE_PROMPT_NORMAL}"
    fi
    if [ -n "$BASHBASE_PROMPT_VENV_NAME" ]; then
        PS1+=" ${BASHBASE_PROMPT_VENV}(\$(bashbase_prompt_field venv))${BASHBASE_PROMPT_NORMAL}"
    fi
    PS1+=$'\n'

    if (( EUID == 0 )); then
        PS1+="╰─${BASHBASE_PROMPT_ROOT}#${BASHBASE_PROMPT_RESET} ${BASHBASE_PROMPT_INPUT}"
    else
        PS1+="╰─\$ ${BASHBASE_PROMPT_INPUT}"
    fi

    PS0="${BASHBASE_RAW_DATETIME}\D{%Y-%m-%d %H:%M:%S}${BASHBASE_RAW_RESET}"$'\n\n'
    return "$status"
}

PS0="${BASHBASE_RAW_DATETIME}\D{%Y-%m-%d %H:%M:%S}${BASHBASE_RAW_RESET}"$'\n\n'

bashbase_prompt_register bashbase_prompt_update