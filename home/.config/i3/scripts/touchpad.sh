#!/usr/bin/env bash
# Touchpad: tocar con 1 dedo = clic, 2 = clic derecho, 3 = boton central; deslizar 2 dedos = desplazar
for id in $(xinput list --id-only); do
  props=$(xinput list-props "$id" 2>/dev/null) || continue
  [[ $props == *"libinput Tapping Enabled ("* ]] || continue
  xinput set-prop "$id" "libinput Tapping Enabled" 1
  xinput set-prop "$id" "libinput Tapping Button Mapping Enabled" 1 0
  xinput set-prop "$id" "libinput Scroll Method Enabled" 1 0 0
done
