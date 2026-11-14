#!/bin/bash

current=$(cut -c12  $HOME/.config/sway/modules/focus | head -n1)
case $current in
    "8") echo "gaps inner 0
gaps outer 0
default_border none
default_floating_border none" > $HOME/.config/sway/modules/focus ;;
    "0") echo "gaps inner 8
gaps outer 2
default_border pixel 2
default_floating_border pixel 2" > $HOME/.config/sway/modules/focus ;;
    *) echo ;;
esac

sway reload
