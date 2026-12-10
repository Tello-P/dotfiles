#!/usr/bin/env bash
# Arregla el Firefox .deb en Ubuntu: permiso de AppArmor y paquete de idioma. No toca tus datos.
set -uo pipefail
REPO="$(builtin cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
A="${APPARMOR:-/etc/apparmor.d}"
if pgrep -x firefox >/dev/null; then echo "Cierra Firefox y vuelve a ejecutarme."; exit 1; fi

echo "== Deshacer la prueba de la grafica"
"$REPO/firefox-sin-gpu.sh" --deshacer

echo "== Permiso de AppArmor (solo para Firefox)"
if [ -e "$A/firefox" ]; then
  sudo apparmor_parser -r "$A/firefox"
else
  sudo tee "$A/firefox-local" >/dev/null <<'PERFIL'
abi <abi/4.0>,
include <tunables/global>
profile firefox-local /usr/lib/firefox/firefox flags=(unconfined) {
  userns,
}
PERFIL
  sudo apparmor_parser -r "$A/firefox-local"
fi || echo "AVISO: fallo el permiso de AppArmor"

echo "== Quitar el paquete de idioma (Firefox saldra en ingles)"
if dpkg-query -W -f='${Status}' firefox-l10n-es-es 2>/dev/null | grep -q 'ok installed'; then
  sudo apt-get remove -y firefox-l10n-es-es
else
  echo "No estaba instalado."
fi

LOG="$HOME/firefox-diagnostico.txt"
{
  readlink -f /usr/bin/firefox
  /usr/bin/firefox --version 2>&1
  dpkg -l | grep -i firefox
  sudo aa-status 2>/dev/null | grep -i firefox
  ls "$HOME"/.mozilla/firefox/*/extensions/ 2>/dev/null | grep -i langpack
  lspci -k 2>/dev/null | grep -EA3 'VGA|3D'
  systemd-detect-virt
  pgrep -a picom
  env | grep -E '^(MOZ|GTK|GDK|LANG|XDG_SESSION_TYPE)'
} > "$LOG" 2>&1
echo "== Listo, abro Firefox. Si sigue mal, pega esto a Claude:  cat $LOG"
setsid -f /usr/bin/firefox --purgecaches >>"$LOG" 2>&1
