#!/usr/bin/env bash

[[ ${bashbase_history_loaded:-0} == 1 ]] && return 0
bashbase_history_loaded=1

HISTSIZE=20000
HISTFILESIZE=50000
shopt -s histappend
HISTTIMEFORMAT='%Y-%m-%d %H:%M:%S  '

bashbase_history_append() {
    history -a
}

# Register without replacing existing prompt hooks.
if declare -p PROMPT_COMMAND 2>/dev/null | grep -q 'declare -a'; then
    if [[ " ${PROMPT_COMMAND[*]} " != *" bashbase_history_append "* ]]; then
        PROMPT_COMMAND+=("bashbase_history_append")
    fi
else
    case ";${PROMPT_COMMAND:-};" in
        *";bashbase_history_append;"*) ;;
        *) PROMPT_COMMAND="${PROMPT_COMMAND:+$PROMPT_COMMAND; }bashbase_history_append" ;;
    esac
fi