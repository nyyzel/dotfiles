#!/bin/bash

options=("–" "—" "Ы" "ы" "Ё" "ё" "Ъ" "ъ")
choice=$(printf '%s\n' "${options[@]}" | fzf --reverse --style minimal)
wl-copy $choice