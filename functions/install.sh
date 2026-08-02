#!/bin/bash
#
# ============================================================
# MariaDB Manager
# Installation
# ============================================================

set -e

BASE_DIR="$(cd "$(dirname "$0")" && pwd)"

echo
echo "==============================================="
echo "      MariaDB Manager - Installation"
echo "==============================================="
echo

############################################################
# VERIFICATIONS
############################################################

check_command() {

    if ! command -v "$1" >/dev/null 2>&1
    then

        echo

        echo "Erreur : $1 est introuvable."

        echo

        exit 1

    fi

}

echo "Vérification des dépendances..."

check_command bash
check_command mysql
check_command mysqldump
check_command mysqladmin
check_command gzip
check_command tar
check_command whiptail

if ! command -v uuidgen >/dev/null 2>&1
then

    if [[ ! -f /proc/sys/kernel/random/uuid ]]
    then

        echo

        echo "UUID indisponible."

        exit 1

    fi

fi

echo "OK"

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

echo "Dossiers créés."

############################################################
# DROITS
############################################################

chmod +x "$BASE_DIR"/*.sh

chmod +x "$BASE_DIR/functions"/*.sh

echo "Permissions appliquées."

############################################################
# CONFIGURATION
############################################################

CONFIG="$BASE_DIR/config.conf"

if [[ ! -f "$CONFIG" ]]
then

cat > "$CONFIG" <<EOF
HOST="127.0.0.1"

PORT="3306"

USER="root"

PASSWORD=""

BACKUP_DIR="$BASE_DIR/backups"

LOG_DIR="$BASE_DIR/logs"

EXPORT_DIR="$BASE_DIR/exports"

DATA_DIR="$BASE_DIR/data"

CONFIG_DIR="$BASE_DIR/config"

DEFAULT_PASSWORD=""

BACKUP_KEEP="10"

DEBUG="false"
EOF

echo "Configuration créée."

fi
############################################################
# TEST DE CONNEXION
############################################################

echo
echo "Test de connexion MariaDB..."
echo

read -rp "Tester la connexion maintenant ? (O/n) : " ANSWER

ANSWER=${ANSWER:-O}

if [[ "$ANSWER" =~ ^[OoYy]$ ]]
then

    read -rp "Hôte [$HOST] : " TMP
    [[ -n "$TMP" ]] && HOST="$TMP"

    read -rp "Port [$PORT] : " TMP
    [[ -n "$TMP" ]] && PORT="$TMP"

    read -rp "Utilisateur [$USER] : " TMP
    [[ -n "$TMP" ]] && USER="$TMP"

    read -rsp "Mot de passe : " PASSWORD

    echo

    if mysql \
        -h "$HOST" \
        -P "$PORT" \
        -u "$USER" \
        -p"$PASSWORD" \
        -e "SELECT VERSION();" \
        >/dev/null 2>&1
    then

        echo
        echo "Connexion OK."

        sed -i "s|^HOST=.*|HOST=\"$HOST\"|" "$CONFIG"
        sed -i "s|^PORT=.*|PORT=\"$PORT\"|" "$CONFIG"
        sed -i "s|^USER=.*|USER=\"$USER\"|" "$CONFIG"
        sed -i "s|^PASSWORD=.*|PASSWORD=\"$PASSWORD\"|" "$CONFIG"

    else

        echo
        echo "Connexion impossible."
        echo
        echo "Vous pourrez modifier ces paramètres plus tard."
        echo

    fi

fi

############################################################
# INITIALISATION
############################################################

touch "$BASE_DIR/logs/mariadb-manager.log"

touch "$BASE_DIR/data/sql_history.log"

touch "$BASE_DIR/data/sql_favorites.sql"

mkdir -p "$BASE_DIR/plugins"

mkdir -p "$BASE_DIR/migrations"

echo
echo "Initialisation terminée."
echo
############################################################
# RESUME
############################################################

echo
echo "==============================================="
echo "Installation terminée"
echo "==============================================="
echo

echo "Répertoire :"
echo "  $BASE_DIR"
echo

echo "Configuration :"
echo "  $CONFIG"
echo

echo "Sauvegardes :"
echo "  $BASE_DIR/backups"
echo

echo "Logs :"
echo "  $BASE_DIR/logs"
echo

echo "Exports :"
echo "  $BASE_DIR/exports"
echo

echo "Plugins :"
echo "  $BASE_DIR/plugins"
echo

echo "Migrations :"
echo "  $BASE_DIR/migrations"
echo

echo "Historique SQL :"
echo "  $BASE_DIR/data/sql_history.log"
echo

echo "==============================================="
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

echo "Vous pourrez lancer MariaDB Manager avec :"

echo

echo "    ./main.sh"

echo

exit 0
