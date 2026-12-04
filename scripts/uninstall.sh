#!/bin/bash
# Uninstall Set Me Free. Quits the app politely (never kills it), removes it,
# and optionally removes the passwordless-purge sudoers rule.
set -uo pipefail

APP="/Applications/SetMeFree.app"

echo "Tancant Set Me Free..."
osascript -e 'tell application id "local.setmefree" to quit' 2>/dev/null || true
sleep 1

# Unregister the login item if the app registered one (removing the app also disables it).
if [ -d "$APP" ]; then
  rm -rf "$APP" && echo "Eliminat $APP"
else
  echo "No s'ha trobat $APP (potser ja estava desinstal·lada)"
fi

if [ -f /etc/sudoers.d/setmefree ]; then
  read -r -p "Vols eliminar també la regla de sudoers per purgar sense contrasenya? [s/N] " ans
  if [[ "$ans" =~ ^[sS]$ ]]; then
    sudo rm -f /etc/sudoers.d/setmefree && echo "Regla de sudoers eliminada"
  fi
fi

echo "Fet. Set Me Free no deixa cap altre fitxer al sistema."
