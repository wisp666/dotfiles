#!/usr/bin/env bash

[[ ${bashbase_ls_colours_loaded:-0} == 1 ]] && return 0
bashbase_ls_colours_loaded=1

bashbase_apply_ls_colours() {
    local bold=1 underline=4 archive image video audio extension
    local -a archives=(7z arc arj bz bz2 deb dz ear gz jar lha lrz lz lz4 lzh lzma lzo rar rpm tar taz tbz tbz2 tgz tlz txz tzst war xz z zip zst)
    local -a images=(avif bmp gif ico jpeg jpg mng pcx png pbm pgm ppm svg svgz tif tiff tga webp xbm xpm)
    local -a videos=(avi m4v mkv mov mp4 mpeg mpg webm wmv)
    local -a audio_files=(aac aif aiff flac m4a m4b mid midi mka mp3 mpa mpeg3 ogg opus ra wav wma)

    if [[ ${BASHBASE_COLOUR_MODE_ACTIVE:-} == none ]]; then
        archive=
        image=
        video=
        audio=
        LS_COLORS=
        GREP_COLORS=
    else
        archive=$BASHBASE_ANSI_PARAMS_WARNING
        image=$BASHBASE_ANSI_PARAMS_VENV
        video=$BASHBASE_ANSI_PARAMS_GIT
        audio=$BASHBASE_ANSI_PARAMS_DIRECTORY

        LS_COLORS="di=${bold};${BASHBASE_ANSI_PARAMS_DIRECTORY}"
        LS_COLORS+=":ln=${underline};${BASHBASE_ANSI_PARAMS_VENV}"
        LS_COLORS+=":pi=${BASHBASE_ANSI_PARAMS_WARNING}"
        LS_COLORS+=":so=${BASHBASE_ANSI_PARAMS_GIT}"
        LS_COLORS+=":bd=${BASHBASE_ANSI_PARAMS_DATETIME}"
        LS_COLORS+=":cd=${BASHBASE_ANSI_PARAMS_DATETIME}"
        LS_COLORS+=":or=${bold};${underline};${BASHBASE_ANSI_PARAMS_ERROR}"
        LS_COLORS+=":mi=${bold};${underline};${BASHBASE_ANSI_PARAMS_ERROR}"
        LS_COLORS+=":ex=${bold};${BASHBASE_ANSI_PARAMS_SUCCESS}"
        LS_COLORS+=":su=${bold};${underline};${BASHBASE_ANSI_PARAMS_ERROR}"
        LS_COLORS+=":sg=${bold};${underline};${BASHBASE_ANSI_PARAMS_WARNING}"
        LS_COLORS+=":tw=${bold};${underline};${BASHBASE_ANSI_PARAMS_GIT_STATUS}"
        LS_COLORS+=":ow=${bold};${underline};${BASHBASE_ANSI_PARAMS_WARNING}"
        LS_COLORS+=":st=${bold};${underline};${BASHBASE_ANSI_PARAMS_DIRECTORY}"

        GREP_COLORS="ms=${bold};${underline};${BASHBASE_ANSI_PARAMS_ERROR}"
        GREP_COLORS+=":mc=${bold};${underline};${BASHBASE_ANSI_PARAMS_WARNING}"
        GREP_COLORS+=":sl=${BASHBASE_ANSI_PARAMS_GIT}"
        GREP_COLORS+=":cx=${BASHBASE_ANSI_PARAMS_GIT}"
        GREP_COLORS+=":fn=${BASHBASE_ANSI_PARAMS_DIRECTORY}"
        GREP_COLORS+=":ln=${BASHBASE_ANSI_PARAMS_DATETIME}"
        GREP_COLORS+=":bn=${BASHBASE_ANSI_PARAMS_DATETIME}"
        GREP_COLORS+=":se=${BASHBASE_ANSI_PARAMS_SEPARATOR}"
    fi

    if [[ ${BASHBASE_COLOUR_MODE_ACTIVE:-} == none ]]; then
        export LS_COLORS GREP_COLORS
        return
    fi

    for extension in "${archives[@]}"; do
        LS_COLORS+=":*.${extension}=${archive}:*.${extension^^}=${archive}"
    done
    for extension in "${images[@]}"; do
        LS_COLORS+=":*.${extension}=${image}:*.${extension^^}=${image}"
    done
    for extension in "${videos[@]}"; do
        LS_COLORS+=":*.${extension}=${video}:*.${extension^^}=${video}"
    done
    for extension in "${audio_files[@]}"; do
        LS_COLORS+=":*.${extension}=${audio}:*.${extension^^}=${audio}"
    done
    export LS_COLORS GREP_COLORS
}

bashbase_apply_ls_colours
