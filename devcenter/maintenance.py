"""Diagnostics et réparation de l'environnement local DevCenter."""
import importlib.util
import os
import platform
import subprocess
import sys
from pathlib import Path

APP_ROOT = Path(__file__).resolve().parent.parent
VENV = APP_ROOT / ".venv"
REQUIRED_DIRS = [APP_ROOT / "config", APP_ROOT / "data", APP_ROOT / "logs", APP_ROOT / "backups"]

def diagnose():
    print("=== Diagnostic DevCenter ===")
    print(f"Version Python : {platform.python_version()}")
    print(f"Exécutable : {sys.executable}")
    print(f"Dossier application : {APP_ROOT}")
    print(f"Environnement virtuel : {'présent' if VENV.exists() else 'absent'}")
    print(f"Python dans venv : {'oui' if sys.prefix != sys.base_prefix else 'non'}")
    try:
        import PySide6
        print(f"PySide6 : installé ({PySide6.__version__})")
    except Exception as exc:
        print(f"PySide6 : ERREUR ({exc})")
    for folder in REQUIRED_DIRS:
        exists = folder.exists()
        writable = os.access(folder, os.W_OK) if exists else False
        print(f"Dossier {folder.name} : {'présent' if exists else 'absent'} ; {'accessible en écriture' if writable else 'non accessible / absent'}")
    for name in ("install.sh", "update.sh", "uninstall.sh", "Lancer-DevCenter.sh"):
        path = APP_ROOT / name
        print(f"{name} : {'exécutable' if path.exists() and os.access(path, os.X_OK) else 'absent ou non exécutable'}")
    print("Diagnostic terminé.")

def repair():
    if sys.prefix == sys.base_prefix:
        print("ERREUR : réparation refusée hors de l'environnement virtuel .venv.")
        return 2
    req = APP_ROOT / "requirements.txt"
    if not req.exists():
        print("ERREUR : requirements.txt introuvable.")
        return 2
    for folder in REQUIRED_DIRS:
        folder.mkdir(parents=True, exist_ok=True)
    command = [sys.executable, "-m", "pip", "install", "--upgrade", "-r", str(req)]
    print("Commande :", " ".join(command))
    result = subprocess.run(command, check=False)
    if result.returncode == 0:
        print("Réparation terminée.")
    else:
        print(f"Échec pip (code {result.returncode}).")
    return result.returncode

if __name__ == "__main__":
    if "--repair" in sys.argv:
        raise SystemExit(repair())
    diagnose()
