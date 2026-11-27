#!/usr/bin/env bash
set -Eeuo pipefail
APP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/devcenter"
DESKTOP_FILE="${XDG_DATA_HOME:-$HOME/.local/share}/applications/devcenter.desktop"
BIN_LINK="$HOME/.local/bin/devcenter"
printf '%s\n' "Désinstaller DevCenter pour l'utilisateur $USER ?"
read -r -p "Confirmer (oui/non) : " ANSWER
[[ "$ANSWER" == "oui" ]] || { echo "Annulé."; exit 0; }
rm -f "$DESKTOP_FILE" "$BIN_LINK"
rm -rf "$APP_DIR"
echo "Application supprimée. Les sauvegardes de maintenance dans ~/.local/state/devcenter sont conservées."
