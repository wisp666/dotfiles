#!/usr/bin/env bash

[[ ${bashbase_aliases_loaded:-0} == 1 ]] && return 0
bashbase_aliases_loaded=1

if [[ ${BASHBASE_COLOUR_MODE_ACTIVE:-} == none ]]; then
    command -v ls >/dev/null 2>&1 && alias ls='ls --color=never'
    command -v grep >/dev/null 2>&1 && alias grep='grep --color=never'
    command -v ip >/dev/null 2>&1 && alias ip='ip'
    command -v diff >/dev/null 2>&1 && alias diff='diff --color=never'
else
    command -v ls >/dev/null 2>&1 && alias ls='ls --color=auto'
    command -v grep >/dev/null 2>&1 && alias grep='grep --color=auto'
    command -v ip >/dev/null 2>&1 && alias ip='ip -c'
    command -v diff >/dev/null 2>&1 && alias diff='diff --color=auto'
fi