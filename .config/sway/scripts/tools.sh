#!/bin/bash

options=("Special symbols" "Converter" "Compressor" "Clock" "Quit")
choice=$(printf '%s\n' "${options[@]}" | fzf --reverse --style minimal)
case $choice in
    "Special symbols") $HOME/.config/sway/scripts/specsymbols.sh ;;
    "Converter") $HOME/.config/sway/scripts/script.sh ;;
    "Compressor") $HOME/.config/sway/scripts/script.sh ;;
    "Clock") $HOME/.config/sway/scripts/clock.sh ;;
    *) echo ;;
esac
