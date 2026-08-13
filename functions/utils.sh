#!/bin/bash
#
# ============================================================
# MariaDB Manager
# utils.sh
# Fonctions utilitaires
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

CONFIG_FILE="$SCRIPT_DIR/config.conf"

############################################################
# CHARGER LA CONFIGURATION
############################################################

load_config() {

    if [[ ! -f "$CONFIG_FILE" ]]
    then
        echo "Configuration introuvable : $CONFIG_FILE"
        exit 1
    fi

    source "$CONFIG_FILE"

}

############################################################
# CREER UN DOSSIER
############################################################

create_directory() {

    local directory="$1"

    [[ -d "$directory" ]] || mkdir -p "$directory"

}

############################################################
# INPUT BOX
############################################################

input_box() {

    local title="$1"
    local text="$2"
    local default="$3"

    whiptail \
        --title "$title" \
        --inputbox "$text" \
        10 70 \
        "$default" \
        3>&1 1>&2 2>&3

}

############################################################
# PASSWORD BOX
############################################################

password_box() {

    local title="$1"
    local text="$2"

    whiptail \
        --title "$title" \
        --passwordbox "$text" \
        10 70 \
        3>&1 1>&2 2>&3

}

############################################################
# CONFIRMATION
############################################################

confirm() {

    whiptail \
        --title "$APP_NAME - Confirmation" \
        --yesno "$1" \
        10 60

}

############################################################
# MESSAGE INFORMATION
############################################################

info() {

    whiptail \
        --title "$APP_NAME - Information" \
        --msgbox "$1" \
        12 70

}

############################################################
# MESSAGE ERREUR
############################################################

error() {

    whiptail \
        --title "$APP_NAME - Erreur" \
        --scrolltext \
        --msgbox "$1" \
        25 100

}
############################################################
# VALIDER NOM BASE DE DONNEES
############################################################

validate_database_name() {

    local database="$1"

    [[ "$database" =~ ^[a-z][a-z0-9_]{2,63}$ ]]

}

############################################################
# VALIDER NOM UTILISATEUR
############################################################

validate_username() {

    local username="$1"

    [[ "$username" =~ ^[a-z][a-z0-9_]{2,63}$ ]]

}

############################################################
# VALIDER UUID
############################################################

validate_uuid() {

    local uuid="$1"

    [[ "$uuid" =~ ^[0-9a-fA-F]{8}-\
[0-9a-fA-F]{4}-\
[0-9a-fA-F]{4}-\
[0-9a-fA-F]{4}-\
[0-9a-fA-F]{12}$ ]]

}

############################################################
# DATE UTC
############################################################

utc_date() {

    date -u +"%Y-%m-%d %H:%M:%S"

}

############################################################
# TIMESTAMP
############################################################

timestamp() {

    date +"%Y%m%d_%H%M%S"

}

############################################################
# GENERER UUID
############################################################

uuid() {

    if command -v uuidgen >/dev/null 2>&1
    then
        uuidgen
    else
        cat /proc/sys/kernel/random/uuid
    fi

}

############################################################
# GENERER MOT DE PASSE
############################################################

generate_password() {

    local length="${1:-32}"

    tr -dc \
'A-Za-z0-9!@#$%^&*()-_=+' \
    < /dev/urandom \
    | head -c "$length"

}

############################################################
# OUI / NON
############################################################

yes_no() {

    confirm "$1"

}

############################################################
# PAUSE
############################################################

pause() {

    read -rp "Appuyez sur Entrée..."

}
############################################################
# VERIFIER WHIPTAIL
############################################################

check_whiptail() {

    if ! command -v whiptail >/dev/null 2>&1
    then

        echo

        echo "Erreur : whiptail n'est pas installé."

        echo

        echo "Debian / Ubuntu :"

        echo "sudo apt install whiptail"

        echo

        exit 1

    fi

}

############################################################
# VERIFIER MYSQL
############################################################

check_mysql() {

    if ! command -v mysql >/dev/null 2>&1
    then

        echo

        echo "Erreur : client MariaDB absent."

        echo

        exit 1

    fi

}

############################################################
# VERIFIER MYSQLDUMP
############################################################

check_mysqldump() {

    if ! command -v mysqldump >/dev/null 2>&1
    then

        echo

        echo "Erreur : mysqldump absent."

        echo

        exit 1

    fi

}

############################################################
# VERIFIER GZIP
############################################################

check_gzip() {

    if ! command -v gzip >/dev/null 2>&1
    then

        echo

        echo "Erreur : gzip absent."

        echo

        exit 1

    fi

}

############################################################
# VERIFIER UUIDGEN
############################################################

check_uuidgen() {

    if ! command -v uuidgen >/dev/null 2>&1
    then

        log_warning "uuidgen absent, utilisation de /proc."

    fi

}

############################################################
# VERIFIER LES PREREQUIS
############################################################

check_requirements() {

    check_whiptail

    check_mysql

    check_mysqldump

    check_gzip

    check_uuidgen

}

############################################################
# NETTOYER L'ECRAN
############################################################

clear_screen() {

    clear

}

############################################################
# QUITTER LE PROGRAMME
############################################################

quit_program() {

    ssh_close_tunnel

    clear

    exit 0

}
############################################################
# DEBUG
############################################################

debug() {

    local message="$1"

    log_error "$message"

    [[ "$DEBUG" != "true" ]] && return

    error "$message"

}

############################################################
# VERSION
############################################################

show_version() {

    info "

DB Manager

Version :

1.0

"

}
############################################################
# FIN
############################################################
