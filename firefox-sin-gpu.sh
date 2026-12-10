#!/usr/bin/env bash
# Desactiva la aceleracion grafica de Firefox (menus invisibles). Deshacer: ./firefox-sin-gpu.sh --deshacer
set -euo pipefail
F="${POLICIES:-/etc/firefox/policies/policies.json}"
JSON='{"policies":{"HardwareAcceleration":false}}'

if [ "${1:-}" = "--deshacer" ]; then
  if [ "$(cat "$F" 2>/dev/null)" = "$JSON" ]; then sudo rm "$F"; echo "Deshecho. Reinicia Firefox."
  else echo "No hay nada mio que deshacer en $F"; fi
  exit 0
fi
if [ -e "$F" ] && [ "$(cat "$F")" != "$JSON" ]; then
  echo "Ya existe $F con otro contenido; no lo toco. Avisa a Claude:"; cat "$F"; exit 1
fi
sudo mkdir -p "$(dirname "$F")"
echo "$JSON" | sudo tee "$F" >/dev/null
sudo chmod 644 "$F"
echo "Listo. Cierra Firefox del todo y abrelo normal."
