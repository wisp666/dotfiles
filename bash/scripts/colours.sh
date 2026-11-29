#!/usr/bin/env bash

[[ ${bashbase_colours_loaded:-0} == 1 ]] && return 0
bashbase_colours_loaded=1

BASHBASE_THEME=${BASHBASE_THEME:-default}
BASHBASE_COLOUR_MODE=${BASHBASE_COLOUR_MODE:-auto}

bashbase_theme_list() {
    printf '%s\n' default accessible high-contrast
}

bashbase_theme_colour() {
    local role=$1
    case "$BASHBASE_THEME:$role" in
        default:USERNAME|default:SUCCESS) REPLY='#6EE787' ;;
        default:DIRECTORY) REPLY='#79B8FF' ;;
        default:GIT) REPLY='#D2A8FF' ;;
        default:GIT_STATUS|default:WARNING) REPLY='#FFA657' ;;
        default:DATETIME) REPLY='#E3B341' ;;
        default:SEPARATOR) REPLY='#555555' ;;
        default:INPUT) REPLY='#A5D6FF' ;;
        default:ERROR|default:ROOT) REPLY='#FF7B72' ;;
        default:VENV) REPLY='#56D4DD' ;;
        accessible:USERNAME|accessible:DIRECTORY|accessible:GIT|accessible:DATETIME|accessible:SUCCESS|accessible:VENV)
            REPLY='#56B4E9'
            ;;
        accessible:GIT_STATUS|accessible:WARNING|accessible:ERROR|accessible:ROOT)
            REPLY='#E69F00'
            ;;
        accessible:SEPARATOR|accessible:INPUT) REPLY='#F0F0F0' ;;
        high-contrast:USERNAME|high-contrast:SUCCESS) REPLY='#00FF5F' ;;
        high-contrast:DIRECTORY) REPLY='#00D7FF' ;;
        high-contrast:GIT) REPLY='#FF87FF' ;;
        high-contrast:GIT_STATUS|high-contrast:WARNING) REPLY='#FFFF00' ;;
        high-contrast:DATETIME|high-contrast:INPUT|high-contrast:SEPARATOR) REPLY='#FFFFFF' ;;
        high-contrast:ERROR|high-contrast:ROOT) REPLY='#FF5F5F' ;;
        high-contrast:VENV) REPLY='#00FFFF' ;;
        *) return 2 ;;
    esac
}

bashbase_detect_colour_mode() {
    case "${COLORTERM:-}" in
        *truecolor*|*24bit*) REPLY=truecolor ;;
        *)
            case "${TERM:-}" in
                *-direct) REPLY=truecolor ;;
                *256color*) REPLY=256 ;;
                ''|dumb) REPLY=none ;;
                *) REPLY=16 ;;
            esac
            ;;
    esac
}

bashbase_hex_valid() {
    [[ ${1:-} =~ ^#?[[:xdigit:]]{6}$ ]]
}

bashbase_colour_params() {
    local hex=${1:-} mode=${BASHBASE_COLOUR_MODE_ACTIVE:-${BASHBASE_COLOUR_MODE:-auto}}
    local red green blue index cg_index cb_index cr cg cb distance best_distance best_index
    local -a ansi_palette=(
        '0 0 0' '128 0 0' '0 128 0' '128 128 0'
        '0 0 128' '128 0 128' '0 128 128' '192 192 192'
        '128 128 128' '255 0 0' '0 255 0' '255 255 0'
        '0 0 255' '255 0 255' '0 255 255' '255 255 255'
    )
    local -a cube=(0 95 135 175 215 255)

    if ! bashbase_hex_valid "$hex"; then
        printf 'BashBase: invalid hexadecimal colour: %s (expected #RRGGBB)\n' "$hex" >&2
        return 2
    fi
    hex=${hex#\#}
    red=$((16#${hex:0:2}))
    green=$((16#${hex:2:2}))
    blue=$((16#${hex:4:2}))

    if [[ $mode == auto ]]; then
        bashbase_detect_colour_mode || return
        mode=$REPLY
    fi

    case "$mode" in
        truecolor) REPLY="38;2;$red;$green;$blue" ;;
        256)
            best_distance=2147483647
            best_index=0
            for index in {0..5}; do
                cr=${cube[index]}
                for cg_index in {0..5}; do
                    cg=${cube[cg_index]}
                    for cb_index in {0..5}; do
                        cb=${cube[cb_index]}
                        distance=$(((red-cr)*(red-cr) + (green-cg)*(green-cg) + (blue-cb)*(blue-cb)))
                        if (( distance < best_distance )); then
                            best_distance=$distance
                            best_index=$((16 + index*36 + cg_index*6 + cb_index))
                        fi
                    done
                done
            done
            for index in {0..23}; do
                cr=$((8 + index*10))
                distance=$(((red-cr)*(red-cr) + (green-cr)*(green-cr) + (blue-cr)*(blue-cr)))
                if (( distance < best_distance )); then
                    best_distance=$distance
                    best_index=$((232 + index))
                fi
            done
            REPLY="38;5;$best_index"
            ;;
        16)
            best_distance=2147483647
            best_index=0
            for index in "${!ansi_palette[@]}"; do
                read -r cr cg cb <<< "${ansi_palette[index]}"
                distance=$(((red-cr)*(red-cr) + (green-cg)*(green-cg) + (blue-cb)*(blue-cb)))
                if (( distance < best_distance )); then
                    best_distance=$distance
                    best_index=$index
                fi
            done
            if (( best_index < 8 )); then
                REPLY=$((30 + best_index))
            else
                REPLY=$((90 + best_index - 8))
            fi
            ;;
        none) REPLY= ;;
        *)
            printf 'BashBase: invalid BASHBASE_COLOUR_MODE: %s (expected auto, truecolor, 256, 16, or none)\n' "$mode" >&2
            return 2
            ;;
    esac
}

bashbase_apply_theme() {
    local role override_name hex params raw prompt style
    local -a roles=(USERNAME DIRECTORY GIT GIT_STATUS DATETIME SEPARATOR INPUT ERROR SUCCESS WARNING VENV ROOT)
    local -A colours=() params_cache=()

    case "$BASHBASE_THEME" in
        default|accessible|high-contrast) ;;
        *)
            printf 'BashBase: unknown theme: %s (choose from: default, accessible, high-contrast)\n' "$BASHBASE_THEME" >&2
            return 2
            ;;
    esac

    case "$BASHBASE_COLOUR_MODE" in
        auto) bashbase_detect_colour_mode || return; BASHBASE_COLOUR_MODE_ACTIVE=$REPLY ;;
        truecolor|256|16|none) BASHBASE_COLOUR_MODE_ACTIVE=$BASHBASE_COLOUR_MODE ;;
        *)
            printf 'BashBase: invalid BASHBASE_COLOUR_MODE: %s (expected auto, truecolor, 256, 16, or none)\n' "$BASHBASE_COLOUR_MODE" >&2
            return 2
            ;;
    esac

    for role in "${roles[@]}"; do
        override_name=BASHBASE_COLOUR_OVERRIDE_$role
        if [[ -v $override_name ]]; then
            hex=${!override_name}
        else
            bashbase_theme_colour "$role" || return
            hex=$REPLY
        fi
        if ! bashbase_hex_valid "$hex"; then
            printf 'BashBase: invalid BASHBASE_COLOUR_OVERRIDE_%s: %s (expected #RRGGBB)\n' "$role" "$hex" >&2
            return 2
        fi
        colours[$role]=$hex
    done

    if [[ $BASHBASE_COLOUR_MODE_ACTIVE == none ]]; then
        BASHBASE_RAW_RESET=
        BASHBASE_RAW_NORMAL=
        BASHBASE_PROMPT_RESET=
        BASHBASE_PROMPT_NORMAL=
    else
        BASHBASE_RAW_RESET=$'\033[0m'
        BASHBASE_RAW_NORMAL=$'\033[0m'
        BASHBASE_PROMPT_RESET=$'\[\033[0m\]'
        BASHBASE_PROMPT_NORMAL=$'\[\033[0m\]'
    fi

    for role in "${roles[@]}"; do
        hex=${colours[$role]}
        if [[ $BASHBASE_COLOUR_MODE_ACTIVE == none ]]; then
            params=
            raw=
            prompt=
        else
            if [[ -v params_cache[$hex] ]]; then
                params=${params_cache[$hex]}
            else
                bashbase_colour_params "$hex" || return
                params=$REPLY
                params_cache[$hex]=$params
            fi
            style=
            if [[ $BASHBASE_THEME == accessible ]]; then
                case "$role" in
                    USERNAME|GIT|DATETIME|SUCCESS) style=1 ;;
                    DIRECTORY|GIT_STATUS|WARNING|ERROR|VENV) style=4 ;;
                    ROOT) style='1;4' ;;
                esac
            fi
            raw=$'\033['"${style:+$style;}$params"'m'
            printf -v prompt '\\[%s\\]' "$raw"
        fi

        printf -v "BASHBASE_COLOUR_$role" '%s' "$hex"
        printf -v "BASHBASE_ANSI_PARAMS_$role" '%s' "$params"
        printf -v "BASHBASE_RAW_$role" '%s' "$raw"
        printf -v "BASHBASE_PROMPT_$role" '%s' "$prompt"
    done
}

bashbase_theme_set() {
    if [[ $# != 1 ]]; then
        printf 'Usage: bashbase_theme_set THEME\n' >&2
        return 2
    fi
    case "$1" in
        default|accessible|high-contrast) ;;
        *)
            printf 'BashBase: unknown theme: %s\n' "$1" >&2
            bashbase_theme_list >&2
            return 2
            ;;
    esac
    BASHBASE_THEME=$1
    bashbase_apply_theme || return
    if declare -F bashbase_apply_ls_colours >/dev/null 2>&1; then
        bashbase_apply_ls_colours || return
    fi
}

bashbase_apply_theme
