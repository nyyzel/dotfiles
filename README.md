My **sway** dotfiles.
![fastfetch](./pictures/fastfetch.png)
| Distro        | Fedora     |
| ------------- | ---------- |
| WC            | Sway       |
| Terminal      | Alacritty  |
| Shell         | Bash       |
| File Manager  | Thunar     |
| Launcher      | Fuzzel     |
| Notifications | Mako       |
| Bar           | Swaybar    |
# Installation
1. Clone the repo to your **home directory**
```bash
git clone https://github.com/nyyzel/dotfiles.git
```
2. Install **stow**
```bash
sudo dnf in -y stow
```
(for fedora)
3. Install **dependencies** (list below)
4. Stow the **dotfiles directory**
```bash
cd dotfiles
stow .
```
5. Clone my wallpapers repo in *Home/Pictures* for default wallpapers (optional)
```bash
git clone https://github.com/nyyzel/Walls.git
```
# Keybinds
**mod = super**
mod+q = close focused window
mod+w = alacritty
mod+e = thunar
mod+r = fuzzel
mod+f = fullscreen focused window
mod+v = control center
mod+shift+v = tools
mod+shift+n = sleep
mod+shift+m = logout
mod+1-7 = switch workspace
mod+shift+1-7 = move focused window to workspace
mod+h/j/k/l = move focus
mod+shift+h/j/k/l = move focused window
prsc = screenshot the screen
mod+prsc = screenshot a region of screen
capslock = toggle keyboard layout (english and ukrainian by default)
# Features
- Changing sway colorscheme in 1 click
- Self-written scripts for control center, colorscheme change, and statusbar
- Useful tools menu (W.I.P.)
- High functional Wi-Fi, Bluetooth, Sound management scripts, coded by claude (maybe i will rewrite it myself later)
- Own colorschemes
# Colorschemes
- Hyphen (custom)
- Shades Of Gray (custom)
- Rose Pine
- Catppuccin Mocha
- Everforest
- Nord
- Ferra
# Dependencies
- alacritty
- autotiling
- brightnessctl
- fuzzel
- fzf
- glib2 (gsettings)
- gtk-murrine-engine
- jetbrains mono nerd font
- mako
- network manager (nmcli)
- starship
- sway
- swaybg
- swayidle
- swaylock
- thunar
- wireplumber (wpctl)
- wl-clip-persist
You also need some gtk themes(catppuccin, everforest, graphite, graphite blue, graphite red), black papirus icon theme, bibata modern classic, and oxygen silver cursor themes.
