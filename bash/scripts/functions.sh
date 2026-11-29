#!/usr/bin/env bash

[[ ${bashbase_functions_loaded:-0} == 1 ]] && return 0
bashbase_functions_loaded=1

histgrep() {
    if [ "$#" -eq 0 ]; then
        printf 'Usage: histgrep PATTERN\n'
        return 2
    fi

    local pattern=$*
    history | command grep --color=always -E -- "$pattern"
}
