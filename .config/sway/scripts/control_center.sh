#!/bin/bash

options=("Wi-Fi" "Bluezz" "Sound" "Change Wallpaper" "Special Symbols" "Shutdown" "Reboot" "Quit")
choice=$(printf '%s\n' "${options[@]}" | fzf --reverse --style minimal)
case $choice in
    "Wi-Fi") $HOME/.config/sway/scripts/wifi.sh ;;
    "Bluezz") $HOME/.config/sway/scripts/bluezz.sh ;;
    "Sound") $HOME/.config/sway/scripts/sound.sh ;;
    "Change Wallpaper") $HOME/.config/sway/scripts/change_wallpaper.sh ;;
    "Special Symbols") $HOME/.config/sway/scripts/specsymbols.sh ;;
    "Shutdown") shutdown now ;;
    "Reboot") reboot ;;
    *) echo ;;
esac
