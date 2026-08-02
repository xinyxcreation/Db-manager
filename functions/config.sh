#!/bin/bash
#
# ============================================================
# MariaDB Manager
# config.sh
# Configuration
# ============================================================

############################################################
# MENU
############################################################

config_menu() {

    while true
    do

        CHOICE=$(
        whiptail \
            --title "Configuration" \
            --menu "Choisissez une action" \
            22 80 12 \
            "1" "Afficher la configuration" \
            "2" "Modifier le serveur MariaDB" \
            "3" "Modifier les répertoires" \
            "4" "Modifier le mot de passe administrateur" \
            "5" "Tester la connexion" \
            "6" "Réinitialiser la configuration" \
            "7" "Sauvegarder la configuration" \
            "8" "Restaurer la configuration" \
            "0" "Retour" \
            3>&1 1>&2 2>&3
        )

        [[ $? != 0 ]] && return

        case "$CHOICE" in

            1)

                show_config

            ;;

            2)

                configure_server

            ;;

            3)

                configure_directories

            ;;

            4)

                configure_password

            ;;

            5)

                config_test_connection

            ;;

            6)

                reset_config

            ;;

            7)

                save_config

            ;;

            8)

                restore_config

            ;;

            0)

                return

            ;;

        esac

    done

}

############################################################
# AFFICHER
############################################################

show_config() {

    whiptail \
        --title "Configuration actuelle" \
        --scrolltext \
        --textbox "$CONFIG_FILE" \
        30 100

}

############################################################
# CONFIGURER LE SERVEUR
############################################################

configure_server() {

    HOST=$(input_box \
        "Serveur" \
        "Adresse IP / Nom DNS :" \
        "$HOST")

    [[ $? != 0 ]] && return

    PORT=$(input_box \
        "Port" \
        "Port MariaDB :" \
        "$PORT")

    [[ $? != 0 ]] && return

    USER=$(input_box \
        "Utilisateur" \
        "Utilisateur administrateur :" \
        "$USER")

    [[ $? != 0 ]] && return

    PASSWORD=$(password_box \
        "Mot de passe" \
        "Mot de passe administrateur")

    [[ $? != 0 ]] && return

    save_config

    info "Configuration enregistrée."

}

############################################################
# CONFIGURER LES DOSSIERS
############################################################

configure_directories() {

    BACKUP_DIR=$(input_box \
        "Sauvegardes" \
        "Répertoire :" \
        "$BACKUP_DIR")

    [[ $? != 0 ]] && return

    LOG_DIR=$(input_box \
        "Logs" \
        "Répertoire :" \
        "$LOG_DIR")

    [[ $? != 0 ]] && return

    EXPORT_DIR=$(input_box \
        "Exports" \
        "Répertoire :" \
        "$EXPORT_DIR")

    [[ $? != 0 ]] && return

    DATA_DIR=$(input_box \
        "Données" \
        "Répertoire :" \
        "$DATA_DIR")

    [[ $? != 0 ]] && return

    save_config

    info "Répertoires enregistrés."

}
############################################################
# MOT DE PASSE ADMINISTRATEUR
############################################################

configure_password() {

    PASSWORD=$(password_box \
        "Mot de passe" \
        "Nouveau mot de passe administrateur")

    [[ $? != 0 ]] && return

    save_config

    info "

Mot de passe enregistré.

"

}

############################################################
# TEST CONNEXION
############################################################

config_test_connection() {

    if test_connection
    then

        info "

Connexion MariaDB réussie.

"

        log_info "Connexion MariaDB validée."

    else

        error "

Impossible de se connecter au serveur MariaDB.

"

        log_error "Connexion MariaDB impossible."

    fi

}

############################################################
# SAUVEGARDER
############################################################

save_config() {

cat > "$CONFIG_FILE" <<EOF
############################################################
# MariaDB Manager
# Configuration
############################################################

HOST="$HOST"

PORT="$PORT"

USER="$USER"

PASSWORD="$PASSWORD"

BACKUP_DIR="$BACKUP_DIR"

LOG_DIR="$LOG_DIR"

EXPORT_DIR="$EXPORT_DIR"

DATA_DIR="$DATA_DIR"

CONFIG_DIR="$CONFIG_DIR"

DEFAULT_PASSWORD="$DEFAULT_PASSWORD"

BACKUP_KEEP="$BACKUP_KEEP"

DEBUG="$DEBUG"
EOF

}

############################################################
# RESTAURER
############################################################

restore_config() {

    FILE=$(input_box \
        "Configuration" \
        "Chemin du fichier :" \
        "")

    [[ $? != 0 ]] && return

    [[ ! -f "$FILE" ]] && {

        error "Fichier introuvable."

        return

    }

    cp "$FILE" "$CONFIG_FILE"

    load_config

    info "

Configuration restaurée.

"

    log_info "Configuration restaurée."

}

############################################################
# REINITIALISER
############################################################

reset_config() {

    confirm "

Réinitialiser la configuration ?

"

    [[ $? != 0 ]] && return

    cat > "$CONFIG_FILE" <<EOF
HOST="127.0.0.1"
PORT="3306"
USER="root"
PASSWORD=""

BACKUP_DIR="./backups"
LOG_DIR="./logs"
EXPORT_DIR="./exports"
DATA_DIR="./data"
CONFIG_DIR="./config"

DEFAULT_PASSWORD=""

BACKUP_KEEP="10"

DEBUG="false"
EOF

    load_config

    info "

Configuration réinitialisée.

"

    log_info "Configuration réinitialisée."

}

############################################################
# FIN
############################################################
