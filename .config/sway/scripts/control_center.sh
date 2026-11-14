#!/bin/bash

options=("Wi-Fi" "Bluezz" "Sound" "Change Colorscheme" "Change Wallpaper" "Focus Mode" "Shutdown" "Reboot" "Quit")
choice=$(printf '%s\n' "${options[@]}" | fzf --reverse --style minimal)
case $choice in
    "Wi-Fi") $HOME/.config/sway/scripts/wifi.sh ;;
    "Bluezz") $HOME/.config/sway/scripts/bluezz.sh ;;
    "Sound") $HOME/.config/sway/scripts/sound.sh ;;
    "Change Colorscheme") $HOME/.config/sway/scripts/change_colorscheme.sh ;;
    "Change Wallpaper") $HOME/.config/sway/scripts/change_wallpaper.sh ;;
    "Focus Mode") $HOME/.config/sway/scripts/focus_mode.sh ;;
    "Shutdown") shutdown now ;;
    "Reboot") reboot ;;
    *) echo ;;
esac
