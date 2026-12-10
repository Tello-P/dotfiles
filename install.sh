#!/usr/bin/env bash
# Instala estos dotfiles en Ubuntu 26.04+. Se puede ejecutar varias veces.
#   ./install.sh               instala paquetes, fuentes y config
#   ./install.sh --solo-config solo enlaza la config
set -euo pipefail
REPO="$(builtin cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"

PKGS=(xorg i3 i3blocks i3lock picom rofi dunst kitty xfce4-terminal feh flameshot dex
  policykit-1-gnome playerctl xss-lock brightnessctl pulseaudio-utils alsa-utils pavucontrol
  thunar xdotool xinput arandr autorandr x11-xserver-utils xclip fzf zoxide bat tree neovim starship fastfetch
  imagemagick libnotify-bin power-profiles-daemon lm-sensors jq acpi curl xz-utils git
  arc-theme papirus-icon-theme fonts-noto-core fonts-font-awesome bash-completion)

instalar_paquetes() {
  sudo apt-get update
  local ok=() p
  for p in "${PKGS[@]}"; do
    if apt-cache show "$p" >/dev/null 2>&1; then ok+=("$p"); else echo "AVISO: no existe el paquete $p"; fi
  done
  sudo apt-get install -y "${ok[@]}"
}

instalar_fuentes() {
  local f dir="$HOME/.local/share/fonts"
  for f in JetBrainsMono Meslo; do
    [ -d "$dir/$f" ] && continue
    mkdir -p "$dir/$f.tmp"
    if curl -fL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$f.tar.xz" | tar -xJ -C "$dir/$f.tmp"; then
      mv "$dir/$f.tmp" "$dir/$f"
    else
      rm -rf "${dir:?}/$f.tmp"; echo "AVISO: no se pudo instalar la fuente $f"
    fi
  done
  fc-cache -f
}

guardar() { # aparta un fichero existente en la copia de seguridad
  mkdir -p "$BACKUP/$(dirname "$1")"
  mv "$HOME/$1" "$BACKUP/$1"
}

enlazar() {
  local src rel
  while IFS= read -r -d '' src; do
    rel="${src#"$REPO/home/"}"
    [ "$HOME/$rel" -ef "$src" ] && continue
    if [ -e "$HOME/$rel" ] || [ -L "$HOME/$rel" ]; then guardar "$rel"; fi
    mkdir -p "$HOME/$(dirname "$rel")"
    ln -s "$src" "$HOME/$rel"
  done < <(find "$REPO/home" -type f -print0)
}

enlazar_cursor() {
  local rel=.icons/Qogir-Dark
  [ "$HOME/$rel" -ef "$REPO/extra/icons/Qogir-Dark" ] && return
  if [ -e "$HOME/$rel" ] || [ -L "$HOME/$rel" ]; then guardar "$rel"; fi
  mkdir -p "$HOME/.icons"
  ln -s "$REPO/extra/icons/Qogir-Dark" "$HOME/$rel"
}

copiar() { # fichero_en_extra destino (copia: xfconf sustituye los enlaces)
  cmp -s "$REPO/extra/$1" "$HOME/$2" && return
  if [ -e "$HOME/$2" ]; then guardar "$2"; fi
  mkdir -p "$HOME/$(dirname "$2")"
  cp "$REPO/extra/$1" "$HOME/$2"
}

configurar_terminal() { # solo la primera vez, para no pisar cambios posteriores
  local marca="$HOME/.local/state/dotfiles-terminal-v2"
  [ -e "$marca" ] && return
  copiar xfce4-terminal.xml .config/xfce4/xfconf/xfce-perchannel-xml/xfce4-terminal.xml
  # xfconf puede estar en marcha con los valores antiguos en memoria
  if [ -n "${DISPLAY:-}" ] && command -v xfconf-query >/dev/null 2>&1; then
    xfconf-query -c xfce4-terminal -p /font-use-system -n -t bool -s false || true
    xfconf-query -c xfce4-terminal -p /font-name -n -t string -s "MesloLGS Nerd Font Mono 10" || true
  fi
  mkdir -p "$(dirname "$marca")"
  touch "$marca"
}

if [ "${1:-}" != "--solo-config" ]; then
  instalar_paquetes
  instalar_fuentes
fi
enlazar
fc-cache -f 2>/dev/null || true
enlazar_cursor
configurar_terminal
copiar fondoPantalla.jpg "Imágenes/fondoPantalla.jpg"

[ -d "$BACKUP" ] && echo "Tus ficheros anteriores están en $BACKUP"
echo "Listo. Cierra sesión y elige i3 en la pantalla de login."
