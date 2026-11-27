#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

SOURCE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/devcenter"
BACKUP_DIR="$HOME/.local/state/devcenter/backups"
STAMP="$(date +%Y%m%d-%H%M%S)"

say() { printf '\n[DevCenter Update] %s\n' "$*"; }
[[ -f "$SOURCE_DIR/main.py" && -f "$SOURCE_DIR/requirements.txt" ]] || { say "Paquet source invalide."; exit 1; }
[[ -d "$APP_DIR" ]] || { say "DevCenter n'est pas installé. Utilise install.sh."; exit 1; }
[[ "$SOURCE_DIR" != "$APP_DIR" ]] || { say "Décompresse d'abord la nouvelle version dans un autre dossier, puis lance update.sh depuis ce dossier."; exit 1; }

mkdir -p "$BACKUP_DIR"
chmod 700 "$BACKUP_DIR"
say "Sauvegarde des fichiers installés…"
tar -C "$APP_DIR" --exclude='./.venv' -czf "$BACKUP_DIR/devcenter-$STAMP.tar.gz" .

say "Mise à jour des fichiers (configuration et données locales préservées)…"
tar -C "$SOURCE_DIR" --exclude='./.venv' --exclude='./__pycache__' --exclude='./*.pyc' --exclude='./config/settings.json' --exclude='./data' --exclude='./logs' --exclude='./backups' -cf - . | tar -C "$APP_DIR" -xf -

say "Mise à jour des dépendances Python…"
"$APP_DIR/.venv/bin/python" -m pip install --upgrade -r "$APP_DIR/requirements.txt"
chmod 755 "$APP_DIR/Lancer-DevCenter.sh" "$APP_DIR/install.sh" "$APP_DIR/update.sh" "$APP_DIR/uninstall.sh" 2>/dev/null || true
say "Mise à jour terminée. Sauvegarde : $BACKUP_DIR/devcenter-$STAMP.tar.gz"
