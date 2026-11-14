#!/bin/bash

cs_options=("hyphen" "shades_of_gray" "rose_pine" "catppuccin_mocha" "everforest" "nord" "ferra")
choice=$(printf '%s\n' "${cs_options[@]}" | fzf --reverse --style minimal)
echo "include $HOME/.config/sway/modules/colorschemes/$choice" > $HOME/.config/sway/modules/custom
cp $HOME/.config/alacritty/colorschemes/$choice.toml $HOME/.config/alacritty/alacritty.toml
cp $HOME/.config/fuzzel/colorschemes/$choice.ini $HOME/.config/fuzzel/fuzzel.ini
cp $HOME/.config/mako/colorschemes/$choice $HOME/.config/mako/config
cp $HOME/.config/swaylock/colorschemes/$choice $HOME/.config/swaylock/config
makoctl reload
sway reload
notify-send "Colorscheme changed to $choice"
