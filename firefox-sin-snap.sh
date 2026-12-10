#!/usr/bin/env bash
# Cambia el Firefox snap por el .deb de Mozilla conservando el perfil.
#   ./firefox-sin-snap.sh                copia el perfil, instala el .deb y lo abre
#   ./firefox-sin-snap.sh --quitar-snap  borra el snap (solo tras comprobar tus datos)
set -euo pipefail
SNAP="$HOME/snap/firefox/common/.mozilla/firefox"
NUEVO="$HOME/.mozilla/firefox"
MARCA="$HOME/.mozilla/.copiado-del-snap"

if pgrep -x firefox >/dev/null; then echo "Cierra Firefox y vuelve a ejecutarme."; exit 1; fi

if [ "${1:-}" = "--quitar-snap" ]; then
  v=$(dpkg-query -W -f='${Version}' firefox 2>/dev/null || true)
  if [ -z "$v" ] || [[ $v == *snap* ]]; then echo "El Firefox de Mozilla no esta instalado; no borro nada."; exit 1; fi
  read -rp "Tienes ya tus marcadores y contrasenas en el nuevo Firefox? Escribe SI para borrar el snap: " r
  [ "$r" = "SI" ] || { echo "No borro nada."; exit 1; }
  sudo snap remove firefox
  echo "Listo."
  exit 0
fi

# 1. Perfil
if [ -e "$MARCA" ]; then
  echo "Perfil ya copiado."
elif [ -e "$NUEVO" ] || [ -e "$HOME/.config/mozilla/firefox" ]; then
  echo "Ya existe un perfil fuera del snap; no lo toco. Avisa a Claude."; exit 1
elif [ ! -d "$SNAP" ]; then
  echo "No encuentro el perfil del snap en $SNAP. Avisa a Claude."; exit 1
else
  mkdir -p "$HOME/.mozilla"
  rm -rf "$NUEVO.tmp"
  cp -a "$SNAP" "$NUEVO.tmp"
  mv "$NUEVO.tmp" "$NUEVO"
  touch "$MARCA"
  echo "Perfil copiado."
fi

# 2. Firefox de Mozilla
sudo apt-get install -y curl
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://packages.mozilla.org/apt/repo-signing-key.gpg | sudo tee /etc/apt/keyrings/packages.mozilla.org.asc >/dev/null
echo "deb [signed-by=/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main" | sudo tee /etc/apt/sources.list.d/mozilla.list >/dev/null
printf 'Package: *\nPin: origin packages.mozilla.org\nPin-Priority: 1000\n' | sudo tee /etc/apt/preferences.d/mozilla >/dev/null
sudo apt-get update
sudo apt-get install -y --allow-downgrades firefox firefox-l10n-es-es

# 3. Elegir perfil
echo "Elige tu perfil (suele acabar en default o default-release) y comprueba tus datos."
echo "Si esta todo bien: ./firefox-sin-snap.sh --quitar-snap"
setsid -f /usr/bin/firefox -P >/dev/null 2>&1
