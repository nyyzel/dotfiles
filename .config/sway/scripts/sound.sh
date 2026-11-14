#!/usr/bin/env bash
# sound.sh - manage PipeWire audio with wpctl (WirePlumber) + fzf
# Switch output/input devices, change volume, mute, per-app volume, device profiles.
#
# Requires:  wpctl, fzf
# Optional:  pw-dump + jq   (only for the "Device profiles" menu entry)
#
# Interactive:  ./sound.sh
# Quick actions (handy for compositor keybindings):
#   ./sound.sh up | down | mute | mic-mute

set -u

for cmd in wpctl fzf; do
    command -v "$cmd" >/dev/null 2>&1 || { echo "Error: '$cmd' is required but not installed." >&2; exit 1; }
done

MAX_VOL=${MAX_VOL:-100}   # upper limit in percent (MAX_VOL=150 allows boost)
STEP=${STEP:-5}

SINK=@DEFAULT_AUDIO_SINK@
SOURCE=@DEFAULT_AUDIO_SOURCE@

FZF_OPTS=(--height=60% --reverse --border --no-sort --cycle)

# ---------------------------------------------------------------- helpers

# pick HEADER PROMPT  (reads "id<TAB>display" lines on stdin, prints chosen id)
pick() {
    local choice
    choice=$(fzf "${FZF_OPTS[@]}" --delimiter=$'\t' --with-nth=2 --header="$1" --prompt="$2") || return 1
    printf '%s\n' "${choice%%$'\t'*}"
}

# wp_list SECTION -> "id<TAB>is_default<TAB>name"
# SECTION is one of: Devices, Sinks, Sources, Streams (the Audio block of `wpctl status`)
wp_list() {
    wpctl status 2>/dev/null | awk -v want="$1" '
        { gsub(/│|├|└|─/, " ") }                      # drop tree-drawing glyphs, keep column alignment
        /^[^ ]/ { top = $0; sec = ""; next }            # top-level headers: PipeWire, Audio, Video, Settings
        top != "Audio" { next }
        /^ +[A-Za-z][A-Za-z ]*: *$/ {                   # section header, e.g. "Sinks:"
            sec = $0; gsub(/^ +| *:? *$/, "", sec); base = -1; next }
        sec != want { next }
        {
            if (!match($0, /[0-9]+\. /)) next
            pre = substr($0, 1, RSTART - 1)
            id = substr($0, RSTART, RLENGTH - 2)
            rest = substr($0, RSTART + RLENGTH)
            col = RSTART
            if (want == "Streams") {                    # only stream nodes, not their ports
                if (base < 0) base = col
                if (col != base) next
            }
            def = (pre ~ /\*/) ? 1 : 0
            sub(/ +\[vol: [^]]*\] *$/, "", rest)             # strip trailing [vol: ..] tag
            if (want == "Devices") sub(/ +\[[^]]*\] *$/, "", rest)   # strip [alsa] / [bluez5] tag
            sub(/ +$/, "", rest)
            print id "\t" def "\t" rest
        }'
}

# default_name Sinks|Sources
default_name() { wp_list "$1" | awk -F'\t' '$2 == 1 { print $3; exit }'; }

# ---------------------------------------------------------------- volume primitives

get_vol() {  # percent, integer
    wpctl get-volume "$1" 2>/dev/null | awk '/Volume:/ { printf "%d", $2 * 100 + 0.5 }'
}

is_muted() { wpctl get-volume "$1" 2>/dev/null | grep -q 'MUTED'; }

set_vol() {  # target percent (clamped to 0..MAX_VOL)
    local v=$2
    (( v < 0 )) && v=0
    (( v > MAX_VOL )) && v=$MAX_VOL
    wpctl set-volume "$1" "${v}%"
}

change_vol() {  # target delta
    local cur
    cur=$(get_vol "$1")
    [[ -z "$cur" ]] && { echo "Could not read volume." >&2; return 1; }
    set_vol "$1" $(( cur + $2 ))
}

toggle_mute() { wpctl set-mute "$1" toggle; }

# ---------------------------------------------------------------- menus

# volume_menu LABEL TARGET
volume_menu() {
    local label=$1 target=$2 vol header action input
    while true; do
        vol=$(get_vol "$target")
        [[ -z "$vol" ]] && { echo "Device is no longer available."; sleep 1; return 1; }
        header="$label: ${vol}%"
        is_muted "$target" && header+="  [MUTED]"

        action=$(printf '%s\n' \
            "Volume +${STEP}%" \
            "Volume -${STEP}%" \
            "Volume +10%" \
            "Volume -10%" \
            "Set exact value" \
            "Toggle mute" \
            "Back" |
            fzf "${FZF_OPTS[@]}" --header="$header" --prompt="Volume > ") || return 0

        case "$action" in
            "Volume +${STEP}%") change_vol "$target" "$STEP" ;;
            "Volume -${STEP}%") change_vol "$target" "-$STEP" ;;
            "Volume +10%")      change_vol "$target" 10 ;;
            "Volume -10%")      change_vol "$target" -10 ;;
            "Set exact value")
                read -r -p "Volume (0-${MAX_VOL}): " input
                if [[ "$input" =~ ^[0-9]+$ ]]; then set_vol "$target" "$input"
                else echo "Not a number."; sleep 1; fi ;;
            "Toggle mute")      toggle_mute "$target" ;;
            *)                  return 0 ;;
        esac
    done
}

# switch_device Sinks|Sources
switch_device() {
    local section=$1 title list id
    [[ "$section" == "Sinks" ]] && title="output" || title="input"

    list=$(wp_list "$section" | awk -F'\t' '{ printf "%s\t%s %s\n", $1, ($2 == 1 ? "*" : " "), $3 }')
    [[ -z "$list" ]] && { echo "No $title devices found."; return 1; }

    id=$(printf '%s\n' "$list" | pick "Select $title device (* = default)" "${title^} > ") || return 0
    [[ -z "$id" ]] && return 0

    # WirePlumber moves streams that follow the default to the new device automatically
    wpctl set-default "$id" && echo "Default $title set to: $(default_name "$section")"
}

app_volumes() {
    local list id name
    list=$(wp_list Streams | while IFS=$'\t' read -r id _ name; do
        vol=$(get_vol "$id"); muted=""
        is_muted "$id" && muted="[muted]"
        printf '%s\t%-28s %4s%% %s\n' "$id" "$name" "${vol:-?}" "$muted"
    done)
    [[ -z "$list" ]] && { echo "No applications are using audio."; sleep 1; return 0; }

    id=$(printf '%s\n' "$list" | pick "Select an application" "App > ") || return 0
    [[ -z "$id" ]] && return 0
    name=$(wp_list Streams | awk -F'\t' -v i="$id" '$1 == i { print $3; exit }')
    volume_menu "${name:-App $id}" "$id"
}

# list_profiles DEVICE_ID -> "index<TAB>marker description"   (needs pw-dump + jq)
list_profiles() {
    pw-dump "$1" 2>/dev/null | jq -r '
        .[0].info.params as $p
        | ($p.Profile[0].index // -1) as $cur
        | ($p.EnumProfile // [])[]
        | select(.available != "no")
        | "\(.index)\t\(if .index == $cur then "*" else " " end) \(.description // .name)"'
}

device_profiles() {
    if ! command -v pw-dump >/dev/null 2>&1 || ! command -v jq >/dev/null 2>&1; then
        echo "Listing profiles needs 'pw-dump' (pipewire) and 'jq'."
        return 1
    fi
    local devs dev profs prof
    devs=$(wp_list Devices | awk -F'\t' '{ printf "%s\t%s\n", $1, $3 }')
    [[ -z "$devs" ]] && { echo "No audio devices found."; return 1; }

    dev=$(printf '%s\n' "$devs" | pick "Select an audio device" "Device > ") || return 0
    [[ -z "$dev" ]] && return 0

    profs=$(list_profiles "$dev")
    [[ -z "$profs" ]] && { echo "This device has no selectable profiles."; return 1; }

    prof=$(printf '%s\n' "$profs" | pick "Select a profile (* = active)" "Profile > ") || return 0
    [[ -z "$prof" ]] && return 0
    wpctl set-profile "$dev" "$prof" && echo "Profile changed."
}

show_status() {
    local out in
    out=$(default_name Sinks); in=$(default_name Sources)
    printf 'Output: %s\n        volume %s%%%s\n' "${out:-none}" "$(get_vol $SINK)"   "$(is_muted $SINK   && echo '  [muted]')"
    printf 'Input:  %s\n        volume %s%%%s\n' "${in:-none}"  "$(get_vol $SOURCE)" "$(is_muted $SOURCE && echo '  [muted]')"
}

pause() { read -n1 -s -r -p "Press any key to continue..."; echo; }

main_menu() {
    local header action out_muted in_muted
    while true; do
        out_muted=""; in_muted=""
        is_muted $SINK   && out_muted=" [muted]"
        is_muted $SOURCE && in_muted=" [muted]"
        header="Out: $(default_name Sinks) $(get_vol $SINK)%${out_muted}"$'\n'
        header+="In:  $(default_name Sources) $(get_vol $SOURCE)%${in_muted}"

        action=$(printf '%s\n' \
            "Output volume" \
            "Input (mic) volume" \
            "Switch output device" \
            "Switch input device" \
            "Application volumes" \
            "Device profiles (e.g. Bluetooth A2DP/HFP)" \
            "Status" \
            "Quit" |
            fzf "${FZF_OPTS[@]}" --header="$header" --prompt="Sound > ") || exit 0

        case "$action" in
            "Output volume")        volume_menu "Output" $SINK ;;
            "Input (mic) volume")   volume_menu "Input" $SOURCE ;;
            "Switch output device") clear; switch_device Sinks; pause ;;
            "Switch input device")  clear; switch_device Sources; pause ;;
            "Application volumes")  clear; app_volumes ;;
            "Device profiles"*)     clear; device_profiles; pause ;;
            "Status")               clear; show_status; pause ;;
            *)                      exit 0 ;;
        esac
    done
}

main() {
    case "${1:-}" in
        up)       change_vol $SINK "$STEP" ;;
        down)     change_vol $SINK "-$STEP" ;;
        mute)     toggle_mute $SINK ;;
        mic-mute) toggle_mute $SOURCE ;;
        "")       main_menu ;;
        *)        echo "Usage: ${0##*/} [up|down|mute|mic-mute]" >&2; exit 1 ;;
    esac
}

[[ "${BASH_SOURCE[0]}" == "$0" ]] && main "$@"
