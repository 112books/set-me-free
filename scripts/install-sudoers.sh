#!/bin/bash
# OPTIONAL: allow running /usr/sbin/purge without a password (only that command).
# Run it yourself; the app never runs it.
set -euo pipefail
USER_NAME="$(id -un)"
TMP="$(mktemp)"
trap 'rm -f "$TMP"' EXIT
echo "$USER_NAME ALL=(root) NOPASSWD: /usr/sbin/purge" > "$TMP"
if ! visudo -cf "$TMP" >/dev/null; then
  echo "Error: la regla no és vàlida. No s'ha instal·lat res." >&2
  exit 1
fi
echo "Instal·lant /etc/sudoers.d/setmefree (només permet: /usr/sbin/purge)..."
sudo install -m 0440 -o root -g wheel "$TMP" /etc/sudoers.d/setmefree
sudo -n /usr/sbin/purge --help >/dev/null 2>&1 || true
echo "Fet. Per desfer-ho: sudo rm /etc/sudoers.d/setmefree"
