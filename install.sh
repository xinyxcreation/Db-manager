#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

SOURCE_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
APP_DIR="$DATA_HOME/devcenter"
APP_BIN="$HOME/.local/bin"
DESKTOP_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/applications"
DESKTOP_FILE="$DESKTOP_DIR/devcenter.desktop"

say() { printf '\n[DevCenter] %s\n' "$*"; }
fail() { say "ERREUR : $*" >&2; exit 1; }

[[ -f "$SOURCE_DIR/main.py" && -f "$SOURCE_DIR/requirements.txt" ]] || fail "Lance install.sh depuis le dossier du paquet DevCenter."
command -v python3 >/dev/null 2>&1 || fail "Python 3 est absent. Installe-le avec : sudo dnf install python3"

say "Installation utilisateur dans : $APP_DIR"
mkdir -p "$APP_DIR" "$APP_BIN" "$DESKTOP_DIR"

if [[ "$SOURCE_DIR" != "$APP_DIR" ]]; then
  say "Copie des fichiers de l'application…"
  tar -C "$SOURCE_DIR" --exclude='./.venv' --exclude='./__pycache__' --exclude='./*.pyc' --exclude='./config/settings.json' --exclude='./data' --exclude='./logs' --exclude='./backups' -cf - . | tar -C "$APP_DIR" -xf -
fi

mkdir -p "$APP_DIR/config" "$APP_DIR/data" "$APP_DIR/logs" "$APP_DIR/backups"
chmod 700 "$APP_DIR" "$APP_DIR/config" "$APP_DIR/data" "$APP_DIR/logs" "$APP_DIR/backups" 2>/dev/null || true

if [[ ! -x "$APP_DIR/.venv/bin/python" ]]; then
  say "Création de l'environnement Python…"
  python3 -m venv "$APP_DIR/.venv" || fail "Création de .venv impossible. Sur Fedora, vérifie le paquet python3-pip/python3."
fi

say "Installation / mise à jour des dépendances Python…"
"$APP_DIR/.venv/bin/python" -m pip install --upgrade pip
"$APP_DIR/.venv/bin/python" -m pip install --upgrade -r "$APP_DIR/requirements.txt"

say "Configuration des droits utilisateur…"
chmod 700 "$APP_DIR" "$APP_DIR/.venv" 2>/dev/null || true
chmod 755 "$APP_DIR/Lancer-DevCenter.sh" "$APP_DIR/install.sh" "$APP_DIR/update.sh" "$APP_DIR/uninstall.sh" 2>/dev/null || true
chmod 600 "$APP_DIR/config/settings.json" 2>/dev/null || true
cat > "$APP_BIN/devcenter" <<EOF
#!/usr/bin/env bash
set -euo pipefail
APP_DIR="$APP_DIR"
exec "$APP_DIR/.venv/bin/python" "$APP_DIR/main.py"
EOF
chmod 755 "$APP_BIN/devcenter"

cat > "$DESKTOP_FILE" <<EOF
[Desktop Entry]
Type=Application
Name=DevCenter
Comment=Centre de développement et d'administration
Exec="$APP_BIN/devcenter"
Icon=$APP_DIR/assets/devcenter.png
Terminal=false
Categories=Development;Utility;
StartupNotify=true
EOF
chmod 644 "$DESKTOP_FILE"

say "Installation terminée. DevCenter est disponible dans le menu KDE et via : devcenter"
say "Pour lancer maintenant : $APP_BIN/devcenter"
