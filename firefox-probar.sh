#!/usr/bin/env bash
# Abre Firefox varias veces con perfiles vacios para averiguar que oculta los menus. No toca tu perfil.
set -uo pipefail
FF="${FF:-/usr/bin/firefox}"
LOG="$HOME/firefox-pruebas.txt"
if pgrep -x firefox >/dev/null; then echo "Cierra Firefox y vuelve a ejecutarme."; exit 1; fi
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
PICOM=0
: > "$LOG"

probar() { # nombre  prefs  [comando env...]
  local nombre="$1" prefs="$2" d r; shift 2
  d="$(mktemp -d -p "$TMP")"
  printf '%b' "$prefs" > "$d/user.js"
  echo; echo ">>> $nombre: abre los menus de extensiones y favoritos, y CIERRA Firefox."
  env "$@" "$FF" --no-remote --profile "$d" >/dev/null 2>&1
  read -rp "    Se veia bien? (s/n): " r
  echo "$nombre: $r" >> "$LOG"
}

probar "1 normal" "" A=1
probar "2 ingles" 'user_pref("intl.locale.requested","en-US");\n' LANG=C.UTF-8 LC_ALL=C.UTF-8
probar "3 tema Adwaita" "" GTK_THEME=Adwaita
probar "4 sin modulos GTK" "" -u GTK_MODULES -u GTK_IM_MODULE NO_AT_BRIDGE=1
probar "5 sin GPU" 'user_pref("gfx.webrender.software",true);\nuser_pref("layers.acceleration.disabled",true);\n' A=1
probar "6 ventanas opacas" 'user_pref("widget.transparent-windows",false);\nuser_pref("browser.tabs.inTitlebar",0);\n' A=1
if ! pgrep -x picom >/dev/null; then
  if picom -b >>"$LOG" 2>&1; then PICOM=1; sleep 1; probar "7 con picom" "" A=1
  else echo "7 picom NO ARRANCA" >> "$LOG"; fi
fi

{ echo "--- datos"; echo "picom arrancado ahora: $PICOM"; cat "$HOME/.config/gtk-3.0/settings.ini"
  ls /etc/apparmor.d/ | grep -i firefox
  for f in /etc/apparmor.d/firefox /etc/apparmor.d/firefox-local; do [ -e "$f" ] && { cat "$f"; sudo apparmor_parser -r "$f"; }; done
  sudo aa-status | grep -i firefox; } >> "$LOG" 2>&1
echo; echo "Fin. Pega esto a Claude:"; echo; cat "$LOG"
