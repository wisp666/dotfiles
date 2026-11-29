#!/usr/bin/env bash

[[ ${bashbase_git_loaded:-0} == 1 ]] && return 0
bashbase_git_loaded=1

# Returns structured Git information: branch<TAB>indicators.
bashbase_git_info() {
    command -v git >/dev/null 2>&1 || return 1

    local git_output branch indicators code rest
    git_output=$(git status --porcelain=v1 --branch 2>/dev/null) || return 1

    local first_line=${git_output%%$'\n'*}
    rest=${git_output#*$'\n'}
    [[ $rest == "$git_output" ]] && rest=

    if [[ $first_line =~ ^##[[:space:]](.*)$ ]]; then
        branch=${BASH_REMATCH[1]}
    else
        branch=$(git symbolic-ref --short HEAD 2>/dev/null) || branch=
    fi

    if [[ $branch == *"Initial commit"* || $branch == *"No commits yet"* || $branch == "" ]]; then
        if [[ $branch =~ (No[[:space:]]commits[[:space:]]yet[[:space:]]on[[:space:]]|Initial[[:space:]]commit[[:space:]]on[[:space:]])(.+)$ ]]; then
            branch=${BASH_REMATCH[2]}
        else
            branch=$(git symbolic-ref --short HEAD 2>/dev/null) || branch="HEAD"
        fi
    fi
    branch=${branch%%...*}
    if [[ $branch == "HEAD (no branch)" || $branch == "HEAD" || $branch == "(HEAD detached"* ]]; then
        branch="HEAD"
    fi
    if [[ $branch == "HEAD (detached"* ]]; then
        branch="HEAD"
    fi

    indicators=
    local saw_merge_conflict=0
    while IFS= read -r code; do
        [ -n "$code" ] || continue
        if [[ $code == UU* || $code == AA* || $code == DD* || $code == AU* || $code == UA* || $code == DU* || $code == UD* ]]; then
            saw_merge_conflict=1
        elif [[ $code == [MADRCU]*\ * ]]; then
            # Porcelain XY codes are inspected without parsing human-readable text.
            :
        fi
        [[ ${code:0:1} == "M" || ${code:0:1} == "T" || ${code:0:1} == "C" || ${code:1:1} == "M" || ${code:1:1} == "T" || ${code:1:1} == "C" ]] && [[ $indicators != *"!"* ]] && indicators+="!"
        [[ ${code:0:1} == "A" || ${code:1:1} == "A" ]] && [[ $indicators != *"+"* ]] && indicators+="+" 
        [[ ${code:0:1} == "?" ]] && [[ $indicators != *"?"* ]] && indicators+="?"
        [[ ${code:0:1} == "D" || ${code:1:1} == "D" ]] && [[ $indicators != *"x"* ]] && indicators+="x"
        [[ ${code:0:1} == "R" || ${code:1:1} == "R" ]] && [[ $indicators != *">"* ]] && indicators+=">"
    done <<< "$rest"

    if [[ $first_line == *"[ahead "* || $first_line == *", ahead "* ]]; then
        [[ $indicators != *"*"* ]] && indicators+="*"
    fi
    if [[ $first_line == *"[behind "* || $first_line == *", behind "* ]]; then
        [[ $indicators != *"v"* ]] && indicators+="v"
    fi
    (( saw_merge_conflict )) && [[ $indicators != *"~"* ]] && indicators+="~"

    printf '%s\t%s' "$branch" "$indicators"
}