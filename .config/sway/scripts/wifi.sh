#!/usr/bin/env bash
# wifi.sh - enable/disable Wi-Fi and connect to networks using nmcli + fzf
# Requires: NetworkManager (nmcli), fzf

set -u

for cmd in nmcli fzf; do
    command -v "$cmd" >/dev/null 2>&1 || { echo "Error: '$cmd' is required but not installed." >&2; exit 1; }
done

FZF_OPTS=(--height=60% --reverse --border --no-sort --cycle)

wifi_state() { nmcli radio wifi; }   # "enabled" or "disabled"

toggle_wifi() {
    if [[ "$(wifi_state)" == "enabled" ]]; then
        nmcli radio wifi off && echo "Wi-Fi disabled."
    else
        nmcli radio wifi on && echo "Wi-Fi enabled."
        sleep 2   # give the adapter a moment to come up
    fi
}

ensure_enabled() {
    if [[ "$(wifi_state)" != "enabled" ]]; then
        echo "Wi-Fi is disabled. Enabling..."
        nmcli radio wifi on
        sleep 3
    fi
}

connect_network() {
    ensure_enabled
    echo "Scanning..."
    nmcli dev wifi rescan >/dev/null 2>&1
    sleep 1

    # SSID is the last field so SSIDs containing ':' survive parsing (-e no = don't escape colons)
    local list
    list=$(nmcli -t -e no -f IN-USE,SIGNAL,SECURITY,SSID dev wifi list 2>/dev/null |
        while IFS=: read -r inuse signal sec ssid; do
            [[ -z "$ssid" ]] && continue          # skip hidden networks
            [[ "$inuse" == "*" ]] && mark="*" || mark=" "
            [[ -z "$sec" ]] && sec="open"
            # hidden first column (SSID) is used for extraction; the rest is display
            printf '%s\t%s %-32s %3s%%  %s\n' "$ssid" "$mark" "$ssid" "$signal" "$sec"
        done |
        sort -t$'\t' -k1,1 -u |                    # dedupe by SSID
        sort -t$'\t' -k2 -r)

    if [[ -z "$list" ]]; then
        echo "No networks found."
        return 1
    fi

    local choice ssid
    choice=$(printf '%s\n' "$list" |
        fzf "${FZF_OPTS[@]}" --delimiter=$'\t' --with-nth=2 \
            --header="Select a network (* = connected)" --prompt="Wi-Fi > ") || return 0
    ssid=${choice%%$'\t'*}
    [[ -z "$ssid" ]] && return 0

    # Already-saved connection? Just bring it up.
    if nmcli -t -e no -f NAME connection show | grep -Fxq -- "$ssid"; then
        echo "Connecting to saved network '$ssid'..."
        nmcli connection up id "$ssid" && return 0
        echo "Saved profile failed; trying a fresh connection..."
    fi

    # --ask prompts for the password securely (not visible in process list)
    echo "Connecting to '$ssid'..."
    nmcli --ask dev wifi connect "$ssid"
}

disconnect_network() {
    local dev
    dev=$(nmcli -t -e no -f DEVICE,TYPE,STATE dev | awk -F: '$2=="wifi" && $3=="connected"{print $1; exit}')
    if [[ -z "$dev" ]]; then
        echo "Not connected to any Wi-Fi network."
    else
        nmcli dev disconnect "$dev" && echo "Disconnected from $dev."
    fi
}

forget_network() {
    local name
    name=$(nmcli -t -e no -f NAME,TYPE connection show |
        awk -F: '$NF=="802-11-wireless"{sub(/:802-11-wireless$/,""); print}' |
        fzf "${FZF_OPTS[@]}" --header="Select a saved network to forget" --prompt="Forget > ") || return 0
    [[ -n "$name" ]] && nmcli connection delete id "$name"
}

show_status() {
    echo "Wi-Fi radio: $(wifi_state)"
    nmcli -t -e no -f ACTIVE,SSID,SIGNAL dev wifi 2>/dev/null |
        awk -F: '$1=="yes"{printf "Connected to: %s (%s%%)\n", $2, $3}'
}

pause() { read -n1 -s -r -p "Press any key to continue..."; echo; }

main() {
    while true; do
        local state toggle_label action
        state=$(wifi_state)
        [[ "$state" == "enabled" ]] && toggle_label="Disable Wi-Fi" || toggle_label="Enable Wi-Fi"

        action=$(printf '%s\n' \
            "Connect to network" \
            "$toggle_label" \
            "Disconnect" \
            "Forget saved network" \
            "Status" \
            "Quit" |
            fzf "${FZF_OPTS[@]}" --header="Wi-Fi is currently: $state" --prompt="Action > ") || exit 0

        clear
        case "$action" in
            "Connect to network")   connect_network; pause ;;
            "Enable Wi-Fi"|"Disable Wi-Fi") toggle_wifi; pause ;;
            "Disconnect")           disconnect_network; pause ;;
            "Forget saved network") forget_network; pause ;;
            "Status")               show_status; pause ;;
            "Quit"|"")              exit 0 ;;
        esac
    done
}

main
