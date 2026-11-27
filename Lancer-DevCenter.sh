#!/usr/bin/env bash
set -euo pipefail
APP_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PYTHON="$APP_DIR/.venv/bin/python"
if [[ ! -x "$PYTHON" ]]; then
  if command -v kdialog >/dev/null 2>&1; then
    kdialog --error "L'environnement Python de DevCenter est absent. Lance install.sh pour réparer l'installation."
  else
    printf '%s\n' "Environnement Python absent. Lancez install.sh." >&2
  fi
  exit 1
fi
cd "$APP_DIR"
exec "$PYTHON" "$APP_DIR/main.py"
