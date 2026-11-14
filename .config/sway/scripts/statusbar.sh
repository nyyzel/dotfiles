#!/bin/bash

while true; do

    # Time
    time=$(date +' %H:%M')

    # Date
    date=$(date +'󰃮 %d\%m\%g')

    # Volume
    volume_output=$(wpctl get-volume @DEFAULT_AUDIO_SINK@)
    volume_converted=$(echo "$volume_output" | awk '{print int($2 * 100)}')
    if echo "$volume_output" | grep -q "\[MUTED\]"; then
        volume_icon=""
    else
        volume_icon=""
    fi
    volume="$volume_icon ${volume_converted}%"

    # Battery
    battery_path=""
    for p in /sys/class/power_supply/*; do
        if [ -f "$p/capacity" ]; then
            battery_path="$p"
            break
        fi
    done
    if [ -n "$battery_path" ]; then
        battery_capacity=$(cat "$battery_path/capacity")
        battery=" ${battery_capacity}%"
    else
        battery=""
    fi

    # RAM
    ram_usage=$(free -b | awk '/Mem:/ {printf "%.2fGB\n", ($2-$7)/1024^3}')
    ram=" $ram_usage"

    # Status
    if nmcli -t -f TYPE,STATE device | grep -q '^wifi:connected$'; then
        wifi=" "
    else
        wifi=""
    fi
    status="$wifi"

    # Output
    echo "$ram / $battery / $volume / $status / $time "
    sleep 0.1

done
