#!/bin/bash
#
# ============================================================
# MariaDB Manager
# Mise à jour
# ============================================================

set -e

BASE_DIR="$(cd "$(dirname "$0")" && pwd)"

CONFIG_FILE="$BASE_DIR/config.conf"

TMP_DIR="/tmp/mariadb-manager-update"

echo
echo "==============================================="
echo "        MariaDB Manager - Mise à jour"
echo "==============================================="
echo

############################################################
# SAUVEGARDE CONFIGURATION
############################################################

mkdir -p "$TMP_DIR"

if [[ -f "$CONFIG_FILE" ]]
then

    cp "$CONFIG_FILE" "$TMP_DIR/"

    echo "Configuration sauvegardée."

fi

############################################################
# PERMISSIONS
############################################################

chmod +x "$BASE_DIR"/*.sh

chmod +x "$BASE_DIR/functions"/*.sh

echo "Permissions mises à jour."

############################################################
# DOSSIERS
############################################################

mkdir -p "$BASE_DIR/backups"

mkdir -p "$BASE_DIR/config"

mkdir -p "$BASE_DIR/data"

mkdir -p "$BASE_DIR/exports"

mkdir -p "$BASE_DIR/logs"

mkdir -p "$BASE_DIR/migrations"

mkdir -p "$BASE_DIR/plugins"

echo "Structure vérifiée."

############################################################
# RESTAURATION CONFIGURATION
############################################################

if [[ -f "$TMP_DIR/config.conf" ]]
then

    cp "$TMP_DIR/config.conf" "$CONFIG_FILE"

    echo "Configuration restaurée."

fi

############################################################
# INITIALISATION
############################################################

touch "$BASE_DIR/logs/mariadb-manager.log"

touch "$BASE_DIR/data/sql_history.log"

touch "$BASE_DIR/data/sql_favorites.sql"

echo "Fichiers système vérifiés."

############################################################
# VERIFICATION DES MODULES
############################################################

echo
echo "Vérification des modules..."

MODULES=(
    "functions/utils.sh"
    "functions/logs.sh"
    "functions/mysql.sh"
    "functions/security.sh"
    "functions/password.sh"
    "functions/database.sh"
    "functions/users.sh"
    "functions/backup.sh"
    "functions/restore.sh"
    "functions/sql.sh"
    "functions/server.sh"
    "functions/dashboard.sh"
    "functions/config.sh"
    "functions/migration.sh"
    "functions/plugins.sh"
)

ERROR=0

for MODULE in "${MODULES[@]}"
do

    if [[ ! -f "$BASE_DIR/$MODULE" ]]
    then

        echo "Manquant : $MODULE"

        ERROR=1

    fi

done

############################################################
# NETTOYAGE
############################################################

rm -rf "$TMP_DIR"

############################################################
# RESULTAT
############################################################

echo

if [[ "$ERROR" -eq 0 ]]
then

    echo "==============================================="
    echo "Mise à jour terminée avec succès."
    echo "==============================================="

else

    echo "==============================================="
    echo "Mise à jour terminée avec des erreurs."
    echo "==============================================="

fi

echo

############################################################
# LANCEMENT
############################################################

read -rp "Lancer MariaDB Manager maintenant ? (O/n) : " ANSWER

ANSWER=${ANSWER:-O}

if [[ "$ANSWER" =~ ^[OoYy]$ ]]
then

    echo

    exec "$BASE_DIR/main.sh"

fi

echo

echo "Vous pouvez lancer MariaDB Manager avec :"

echo

echo "    ./main.sh"

echo

exit 0
