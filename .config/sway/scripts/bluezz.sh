#!/usr/bin/env bash
# bt.sh - enable/disable Bluetooth and connect to devices using bluetoothctl + fzf
# Requires: BlueZ (bluetoothctl), fzf

set -u

for cmd in bluetoothctl fzf; do
    command -v "$cmd" >/dev/null 2>&1 || { echo "Error: '$cmd' is required but not installed." >&2; exit 1; }
done

FZF_OPTS=(--height=60% --reverse --border --no-sort --cycle)
SCAN_SECONDS=8

bt_powered() { bluetoothctl show 2>/dev/null | awk '/Powered:/{print $2}'; }  # yes / no

bt_state() { [[ "$(bt_powered)" == "yes" ]] && echo "on" || echo "off"; }

power_on() {
    command -v rfkill >/dev/null 2>&1 && rfkill unblock bluetooth 2>/dev/null
    bluetoothctl power on >/dev/null && echo "Bluetooth enabled."
}

power_off() { bluetoothctl power off >/dev/null && echo "Bluetooth disabled."; }

toggle_power() {
    if [[ "$(bt_state)" == "on" ]]; then power_off; else power_on; sleep 1; fi
}

ensure_on() {
    if [[ "$(bt_state)" != "on" ]]; then
        echo "Bluetooth is off. Enabling..."
        power_on
        sleep 2
    fi
}

# info_field MAC FIELD  -> "yes"/"no"
info_field() { bluetoothctl info "$1" 2>/dev/null | awk -v f="$2:" '$1==f{print $2}'; }

# Print "MAC<TAB>display line" for every known device
# $1 = optional filter: "connected" | "paired" (empty = all)
device_list() {
    local filter="${1:-}"
    bluetoothctl devices | while read -r _ mac name; do
        [[ -z "$mac" ]] && continue
        local conn paired
        conn=$(info_field "$mac" Connected)
        paired=$(info_field "$mac" Paired)
        [[ "$filter" == "connected" && "$conn" != "yes" ]] && continue
        [[ "$filter" == "paired" && "$paired" != "yes" ]] && continue
        local mark=" " tag=""
        [[ "$conn" == "yes" ]] && mark="*"
        [[ "$paired" == "yes" ]] && tag="paired" || tag="new"
        printf '%s\t%s %-34s %s  %s\n' "$mac" "$mark" "${name:-$mac}" "$mac" "$tag"
    done
}

pick_device() {  # $1 = header, $2 = filter
    local list choice
    list=$(device_list "${2:-}")
    if [[ -z "$list" ]]; then
        echo "No devices found." >&2
        return 1
    fi
    choice=$(printf '%s\n' "$list" |
        fzf "${FZF_OPTS[@]}" --delimiter=$'\t' --with-nth=2 \
            --header="$1" --prompt="Bluetooth > ") || return 1
    echo "${choice%%$'\t'*}"
}

scan_devices() {
    ensure_on
    echo "Scanning for ${SCAN_SECONDS}s..."
    bluetoothctl --timeout "$SCAN_SECONDS" scan on >/dev/null 2>&1
}

connect_device() {
    ensure_on
    scan_devices
    local mac
    mac=$(pick_device "Select a device (* = connected)" "") || return 0
    [[ -z "$mac" ]] && return 0

    if [[ "$(info_field "$mac" Paired)" != "yes" ]]; then
        echo "Pairing with $mac..."
        if ! bluetoothctl pair "$mac"; then
            echo "Pairing failed. Put the device in pairing mode and try again."
            return 1
        fi
    fi

    bluetoothctl trust "$mac" >/dev/null   # auto-reconnect in future
    echo "Connecting to $mac..."
    bluetoothctl connect "$mac"
}

disconnect_device() {
    local mac
    mac=$(pick_device "Select a device to disconnect" "connected") || return 0
    [[ -n "$mac" ]] && bluetoothctl disconnect "$mac"
}

remove_device() {
    local mac
    mac=$(pick_device "Select a device to remove (unpair)" "paired") || return 0
    [[ -n "$mac" ]] && bluetoothctl remove "$mac"
}

show_status() {
    echo "Bluetooth: $(bt_state)"
    local conn
    conn=$(device_list connected | cut -f2)
    if [[ -n "$conn" ]]; then
        echo "Connected devices:"
        printf '  %s\n' "$conn"
    else
        echo "No connected devices."
    fi
}

pause() { read -n1 -s -r -p "Press any key to continue..."; echo; }

main() {
    while true; do
        local state toggle_label action
        state=$(bt_state)
        [[ "$state" == "on" ]] && toggle_label="Disable Bluetooth" || toggle_label="Enable Bluetooth"

        action=$(printf '%s\n' \
            "Connect to device" \
            "$toggle_label" \
            "Disconnect device" \
            "Remove paired device" \
            "Status" \
            "Quit" |
            fzf "${FZF_OPTS[@]}" --header="Bluetooth is currently: $state" --prompt="Action > ") || exit 0

        clear
        case "$action" in
            "Connect to device")            connect_device; pause ;;
            "Enable Bluetooth"|"Disable Bluetooth") toggle_power; pause ;;
            "Disconnect device")            disconnect_device; pause ;;
            "Remove paired device")         remove_device; pause ;;
            "Status")                       show_status; pause ;;
            "Quit"|"")                      exit 0 ;;
        esac
    done
}

main
