#!/usr/bin/env bash
# Copia el cursor Qogir-Dark donde lo puede leer el Firefox snap. Cierra y reabre Firefox.
REPO="$(builtin cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
S="$HOME/snap/firefox"
[ -e "$S/current" ] || { echo "No encuentro el Firefox snap en $S (abrelo una vez antes)"; exit 1; }

pkill -x firefox; sleep 2
for d in "$S"/{common,current}/{.icons,.local/share/icons}; do
  mkdir -p "$d/default" "$d/Qogir-Dark" &&
  cp -a "$REPO/extra/icons/Qogir-Dark/." "$d/Qogir-Dark/" &&
  cp -L "$REPO/home/.icons/default/index.theme" "$d/default/index.theme" || exit 1
done
gsettings set org.gnome.desktop.interface cursor-theme Qogir-Dark
gsettings set org.gnome.desktop.interface cursor-size 24

echo "--- diagnostico (pegaselo a Claude si se sigue viendo raro)"
snap run --shell firefox -c 'echo "HOME=$HOME"; echo "DATA=$XDG_DATA_HOME"; echo "CURSOR=$XCURSOR_PATH"; ls "$HOME/.icons"'
gsettings get org.gnome.desktop.interface cursor-theme

XCURSOR_THEME=Qogir-Dark XCURSOR_SIZE=24 setsid -f firefox >/dev/null 2>&1
