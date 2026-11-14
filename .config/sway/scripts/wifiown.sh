#!/bin/bash

options=("Toggle Wi-Fi" "Connect" "Disconnect" "Forget nets" "Status" "Quit")
choice=$(printf '%s\n' "${options[@]}" | fzf --reverse --style minimal)
case $choice in
    "Toggle Wi-Fi")
    case $(nmcli radio wifi) in
        "enabled") nmcli n off
        $HOME/.config/sway/scripts/wifi.sh ;;
        "disabled") nmcli n on
        $HOME/.config/sway/scripts/wifi.sh ;;
        *) echo ;;
    esac ;;
    "Connect") read -p "Network name: " netname 
    nmcli device wifi connect "$netname" --ask
    $HOME/.config/sway/scripts/wifi.sh ;;
    "Disconnect") ;;
    "Forget nets") ;;
    "Status") nmcli g
    sleep 3 
    $HOME/.config/sway/scripts/wifi.sh ;;
    *) echo ;;
esac
