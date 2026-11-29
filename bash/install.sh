#!/usr/bin/env bash

set -euo pipefail

bashbase_install_usage() {
    cat <<'EOF'
Usage: bash/install.sh [--dry-run] [--uninstall]

  --dry-run    Show changes without modifying files
  --uninstall  Remove only the BashBase-managed bashrc block and link
EOF
}

bashbase_dry_run=0
bashbase_uninstall=0
for arg in "$@"; do
    case $arg in
        --dry-run) bashbase_dry_run=1 ;;
        --uninstall) bashbase_uninstall=1 ;;
        -h|--help) bashbase_install_usage; exit 0 ;;
        *) printf 'Unknown option: %s\n' "$arg" >&2; bashbase_install_usage >&2; exit 2 ;;
    esac
done

if [[ -z ${HOME:-} ]]; then
    printf 'Unable to determine HOME.\n' >&2
    exit 1
fi

bashbase_script=$(realpath -- "${BASH_SOURCE[0]}")
bashbase_install_dir=${bashbase_script%/*}
bashbase_entry=$bashbase_install_dir/.bashbase
bashbase_link=$HOME/.bashbase
bashbase_rc=$HOME/.bashrc
bashbase_start='# >>> BashBase configuration >>>'
bashbase_end='# <<< BashBase configuration <<<'
bashbase_block='# >>> BashBase configuration >>>
if [ -f "$HOME/.bashbase" ] && [[ $- == *i* ]]; then
    # shellcheck disable=SC1091
    source "$HOME/.bashbase"
fi
# <<< BashBase configuration <<<'
bashbase_summary=()
bashbase_temp=
trap 'if [[ -n $bashbase_temp ]]; then rm -f -- "$bashbase_temp"; fi' EXIT

if (( ! bashbase_uninstall )) && [[ ! -f $bashbase_entry ]]; then
    printf 'BashBase entry file is missing: %s\n' "$bashbase_entry" >&2
    exit 1
fi

bashbase_marker_state=absent
if [[ -L $bashbase_rc && ! -e $bashbase_rc ]]; then
    printf 'Refusing to modify broken symlink: %s\n' "$bashbase_rc" >&2
    exit 1
elif [[ -e $bashbase_rc || -L $bashbase_rc ]]; then
    if [[ ! -f $bashbase_rc ]]; then
        printf 'Expected a regular file or symlink to a regular file: %s\n' "$bashbase_rc" >&2
        exit 1
    fi
    if ! bashbase_marker_state=$(awk -v start="$bashbase_start" -v end="$bashbase_end" '
        index($0, start) {
            if ($0 != start) malformed=1
            else { starts++; start_line=NR }
        }
        index($0, end) {
            if ($0 != end) malformed=1
            else { ends++; end_line=NR }
        }
        END {
            if (starts > 1 || ends > 1 || starts != ends ||
                (starts == 1 && start_line >= end_line)) malformed=1
            if (malformed) exit 1
            print starts == 1 ? "present" : "absent"
        }
    ' "$bashbase_rc"); then
        printf 'BashBase block markers in %s are malformed, duplicated or incomplete.\n' "$bashbase_rc" >&2
        exit 1
    fi
fi

bashbase_backup_rc() {
    local backup
    backup=$(mktemp -- "$bashbase_rc.bashbase.backup.XXXXXX") || {
        printf 'Could not create a backup for %s.\n' "$bashbase_rc" >&2
        return 1
    }
    if ! cp -p -- "$bashbase_rc" "$backup"; then
        rm -f -- "$backup"
        printf 'Could not back up %s.\n' "$bashbase_rc" >&2
        return 1
    fi
    bashbase_summary+=("backed up $bashbase_rc to $backup")
}

bashbase_confirm() {
    if [[ ${BASHBASE_INSTALL_ASSUME_YES:-0} == 1 ]]; then
        return 0
    fi
    local reply
    printf '%s [y/N] ' "$1" >&2
    read -r reply || return 1
    [[ ${reply,,} == y || ${reply,,} == yes ]]
}

if (( bashbase_uninstall )); then
    if [[ $bashbase_marker_state == present ]]; then
        if (( bashbase_dry_run )); then
            bashbase_summary+=("would remove BashBase block from $bashbase_rc")
        else
            bashbase_backup_rc
            bashbase_temp=$(mktemp -- "$HOME/.bashrc.bashbase.tmp.XXXXXX")
            awk -v start="$bashbase_start" -v end="$bashbase_end" '
                $0 == start { skip=1; next }
                $0 == end { skip=0; next }
                !skip { print }
            ' "$bashbase_rc" > "$bashbase_temp"
            cat -- "$bashbase_temp" > "$bashbase_rc"
            bashbase_summary+=("removed BashBase block from $bashbase_rc")
        fi
    else
        bashbase_summary+=("no BashBase block found in $bashbase_rc")
    fi

    if [[ -L $bashbase_link ]]; then
        if [[ $(realpath -m -- "$bashbase_link") == "$(realpath -m -- "$bashbase_entry")" ]]; then
            if (( bashbase_dry_run )); then
                bashbase_summary+=("would remove $bashbase_link")
            else
                rm -- "$bashbase_link"
                bashbase_summary+=("removed $bashbase_link")
            fi
        else
            bashbase_summary+=("left unrelated symlink $bashbase_link")
        fi
    elif [[ -e $bashbase_link ]]; then
        bashbase_summary+=("left conflicting non-symlink $bashbase_link")
    else
        bashbase_summary+=("no $bashbase_link link found")
    fi
else
    if [[ -e $bashbase_link || -L $bashbase_link ]]; then
        if [[ ! -L $bashbase_link ]]; then
            printf 'Refusing to replace non-symlink path: %s\n' "$bashbase_link" >&2
            exit 1
        elif [[ $(realpath -m -- "$bashbase_link") == "$(realpath -- "$bashbase_entry")" ]]; then
            bashbase_summary+=("$bashbase_link already links to BashBase")
        elif (( bashbase_dry_run )); then
            bashbase_summary+=("would ask before replacing conflicting symlink $bashbase_link")
        elif bashbase_confirm "$bashbase_link points elsewhere. Replace this symlink?"; then
            rm -- "$bashbase_link"
            ln -s -- "$bashbase_entry" "$bashbase_link"
            bashbase_summary+=("replaced conflicting symlink $bashbase_link")
        else
            printf 'Installation cancelled; left %s unchanged.\n' "$bashbase_link" >&2
            exit 1
        fi
    elif (( bashbase_dry_run )); then
        bashbase_summary+=("would create symlink $bashbase_link -> $bashbase_entry")
    else
        ln -s -- "$bashbase_entry" "$bashbase_link"
        bashbase_summary+=("created symlink $bashbase_link -> $bashbase_entry")
    fi

    if [[ $bashbase_marker_state == present ]]; then
        bashbase_summary+=("BashBase block already exists in $bashbase_rc")
    elif (( bashbase_dry_run )); then
        if [[ -e $bashbase_rc || -L $bashbase_rc ]]; then
            bashbase_summary+=("would back up and add a BashBase block to $bashbase_rc")
        else
            bashbase_summary+=("would create $bashbase_rc with a BashBase block")
        fi
    else
        bashbase_rc_existed=0
        if [[ -e $bashbase_rc || -L $bashbase_rc ]]; then
            bashbase_backup_rc
            bashbase_rc_existed=1
        fi
        bashbase_temp=$(mktemp -- "$HOME/.bashrc.bashbase.tmp.XXXXXX")
        if [[ -e $bashbase_rc || -L $bashbase_rc ]]; then
            cat -- "$bashbase_rc" > "$bashbase_temp"
        fi
        printf '\n%s\n' "$bashbase_block" >> "$bashbase_temp"
        cat -- "$bashbase_temp" > "$bashbase_rc"
        if (( bashbase_rc_existed )); then
            bashbase_summary+=("added BashBase block to $bashbase_rc")
        else
            bashbase_summary+=("created $bashbase_rc with a BashBase block")
        fi
    fi
fi

printf 'BashBase installation summary:\n'
printf ' - %s\n' "${bashbase_summary[@]}"
