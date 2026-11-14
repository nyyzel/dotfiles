#!/bin/bash

wallpaper_selected=$(zenity --file-selection --title="Select an image" --file-filter='Images | *.png *.jpg *.jpeg')
echo "output * bg $wallpaper_selected fill" > $HOME/.config/sway/modules/wallpaper
sway reload
