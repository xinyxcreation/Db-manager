#!/bin/bash
#
# ============================================================
# MariaDB Manager
# Configuration
# ============================================================

############################################################
# MENU
############################################################

config_menu() {

    first_configuration

    while true
    do

        CHOICE=$(
        whiptail \
            --title "Configuration" \
            --menu "Choisissez une action" \
            22 80 12 \
            "1" "Assistant de configuration" \
            "2" "Afficher la configuration" \
            "3" "Modifier les répertoires" \
            "4" "Modifier le mot de passe administrateur" \
            "5" "Tester la connexion" \
            "6" "Réinitialiser la configuration" \
            "7" "Sauvegarder la configuration" \
            "8" "Restaurer la configuration" \
            "9" "Mode debug" \
            "0" "Retour" \
            3>&1 1>&2 2>&3
        )

        [[ $? != 0 ]] && return

        case "$CHOICE" in

            1)

                configure_server

            ;;

            2)

                show_config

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

                info "

Configuration sauvegardée.

"

            ;;

            8)

                restore_config

            ;;

            9)

                configure_debug

            ;;

            0)

                return

            ;;

        esac

    done

}

############################################################
# CONFIGURATION LOCALE
############################################################

configure_local_server() {

    HOST="127.0.0.1"

    PORT="3306"

    USER=$(input_box \
        "Utilisateur MariaDB" \
        "Utilisateur :" \
        "${USER:-root}")

    [[ $? != 0 ]] && return

    PASSWORD=$(password_box \
        "Mot de passe MariaDB" \
        "Mot de passe")

    [[ $? != 0 ]] && return

    SSH_ENABLED=false

    save_config

    config_test_connection

}
############################################################
# CONFIGURATION SSH
############################################################

configure_ssh_server() {

    SSH_ENABLED=true

    local VERSION
    local STATE
    local HEALTH

############################################################
# PARAMETRES SSH
############################################################

    SSH_HOST=$(input_box \
        "VPS" \
        "Adresse IP ou nom DNS :" \
        "$SSH_HOST")

    [[ $? != 0 ]] && return

    SSH_PORT=$(input_box \
        "Port SSH" \
        "Port :" \
        "${SSH_PORT:-22}")

    [[ $? != 0 ]] && return

    SSH_USER=$(input_box \
        "Utilisateur SSH" \
        "Utilisateur :" \
        "${SSH_USER:-ubuntu}")

    [[ $? != 0 ]] && return

############################################################
# DETECTION CLE SSH
############################################################

    SSH_KEY=$(detect_ssh_key)

    [[ $? != 0 ]] && return

############################################################
# COPIE DE LA CLE SUR LE VPS
############################################################

    if ! ssh_test_server
    then

        info "

La clé SSH doit être installée sur le serveur.

"

        ssh-copy-id \
            -i "${SSH_KEY}.pub" \
            -p "$SSH_PORT" \
            "${SSH_USER}@${SSH_HOST}"

        if ! ssh_test_server
        then

            error "

Impossible d'installer la clé SSH.

"

            return

        fi

    fi

    info "

Clé SSH :

$SSH_KEY

"

############################################################
# PARAMETRES MARIADB ROOT
############################################################

    HOST="127.0.0.1"

    PORT="3307"

    SSH_LOCAL_PORT="3307"

    SSH_REMOTE_PORT="3306"

    ROOT_USER=$(input_box \
        "MariaDB ROOT" \
        "Utilisateur administrateur :" \
        "${ROOT_USER:-root}")

    [[ $? != 0 ]] && return

    ROOT_PASSWORD=$(password_box \
        "MariaDB ROOT" \
        "Mot de passe ROOT")

    [[ $? != 0 ]] && return

############################################################
# UTILISATION TEMPORAIRE DU ROOT
############################################################

    USER="$ROOT_USER"

    PASSWORD="$ROOT_PASSWORD"

############################################################
# TEST SSH
############################################################

    if ! ssh_test_server
    then

        error "

Connexion SSH impossible.

"

        return

    fi

############################################################
# DETECTION DOCKER
############################################################

    if ! detect_docker
    then

        error "

Docker non détecté sur le VPS.

"

        return

    fi

############################################################
# DETECTION MARIADB
############################################################

    if ! select_mariadb_container
    then

        error "

Aucun conteneur MariaDB détecté.

"

        return

    fi

############################################################
# INFORMATIONS MARIADB
############################################################

    SSH_REMOTE_PORT=$(detect_mariadb_port)

    [[ -z "$SSH_REMOTE_PORT" ]] && SSH_REMOTE_PORT="3306"

    VERSION=$(detect_mariadb_version)

    HEALTH=$(detect_container_health)

    STATE=$(detect_container_state)

############################################################
# TEST TUNNEL SSH
############################################################

    if ! test_ssh_tunnel
    then

        error "

Impossible d'ouvrir le tunnel SSH.

"

        return

    fi

############################################################
# TEST ROOT
############################################################

    if ! config_test_connection
    then

        error "

Connexion ROOT MariaDB impossible.

"

        return

    fi

############################################################
# COMPTE ADMIN DU MANAGER
############################################################

    info "

Connexion ROOT validée.

Le manager va maintenant vérifier le compte 'admin'.

"
############################################################
# COMPTE ADMIN
############################################################

    if manager_user_exists
    then

        if yes_no "

Le compte 'admin' existe déjà.

Souhaitez-vous modifier son mot de passe ?

"
        then

            choose_password || return

            change_manager_password "$PASSWORD"

        fi

    else

        info "

Création du compte administrateur.

"

        choose_password || return

        create_manager_user "$PASSWORD" || {

            error "

Impossible de créer le compte admin.

"

            return

        }

    fi

############################################################
# DROITS GLOBAUX
############################################################

    if ! grant_manager_permissions
    then

        error "

Impossible d'accorder les droits administrateur.

"

        return

    fi

############################################################
# BASCULE SUR ADMIN
############################################################

    USER="admin"

############################################################
# TEST ADMIN
############################################################

    if ! config_test_connection
    then

        error "

Impossible de se connecter avec le compte admin.

"

        return

    fi

############################################################
# INFORMATIONS
############################################################

    info "

MariaDB détecté

Conteneur : $CONTAINER_NAME

Version :
$VERSION

Etat : $STATE

Santé : $HEALTH

Port : $SSH_REMOTE_PORT

Compte utilisé : admin

"
############################################################
# SAUVEGARDE
############################################################

    ROOT_PASSWORD=""

    save_config

    unset ROOT_PASSWORD

############################################################
# RESUME
############################################################

    server_summary

}
############################################################
# DETECTER OU CREER UNE CLE SSH
############################################################

detect_ssh_key() {

    mkdir -p "$HOME/.ssh"

    if [[ -f "$HOME/.ssh/id_ed25519" ]]
    then
        echo "$HOME/.ssh/id_ed25519"
        return 0
    fi

    if [[ -f "$HOME/.ssh/id_rsa" ]]
    then
        echo "$HOME/.ssh/id_rsa"
        return 0
    fi

    if ! whiptail \
        --yesno \
        "Aucune clé SSH trouvée.\n\nCréer une clé ED25519 ?" \
        12 70
    then
        return 1
    fi

    ssh-keygen \
        -t ed25519 \
        -N "" \
        -f "$HOME/.ssh/id_ed25519" || return 1

    echo "$HOME/.ssh/id_ed25519"

}

############################################################
# TEST SSH
############################################################

ssh_test_server() {

    if [[ "$DEBUG" == "true" ]]
    then

        ssh \
            -v \
            -i "$SSH_KEY" \
            -p "$SSH_PORT" \
            -o BatchMode=yes \
            -o ConnectTimeout=5 \
            "${SSH_USER}@${SSH_HOST}" \
            exit

    else

        ssh \
            -i "$SSH_KEY" \
            -p "$SSH_PORT" \
            -o BatchMode=yes \
            -o ConnectTimeout=5 \
            "${SSH_USER}@${SSH_HOST}" \
            exit \
            >/dev/null 2>&1

    fi

}

############################################################
# DOCKER INSTALLE ?
############################################################

detect_docker() {

    ssh \
        -i "$SSH_KEY" \
        -p "$SSH_PORT" \
        "${SSH_USER}@${SSH_HOST}" \
        "command -v docker" \
        >/dev/null 2>&1

}

############################################################
# DETECTER LES CONTENEURS
############################################################

detect_mariadb_containers() {

    ssh \
        -i "$SSH_KEY" \
        -p "$SSH_PORT" \
        "${SSH_USER}@${SSH_HOST}" \
        "docker ps --format '{{.Names}} {{.Image}}' | grep -Ei 'mariadb|mysql'"

}

############################################################
# SELECTIONNER LE CONTENEUR
############################################################

select_mariadb_container() {

    local LIST
    local COUNT

    LIST=$(detect_mariadb_containers)

    [[ -z "$LIST" ]] && return 1

    COUNT=$(echo "$LIST" | wc -l)

    if [[ "$COUNT" -eq 1 ]]
    then

        CONTAINER_NAME=$(echo "$LIST" | awk '{print $1}')

        return 0

    fi

    local MENU=()

    while read -r NAME IMAGE
    do

        [[ -z "$NAME" ]] && continue

        MENU+=("$NAME" "$IMAGE")

    done <<< "$LIST"

    CONTAINER_NAME=$(
        whiptail \
            --title "MariaDB" \
            --menu "Choisissez le conteneur" \
            20 70 10 \
            "${MENU[@]}" \
            3>&1 1>&2 2>&3
    )

    [[ $? != 0 ]] && return 1

    return 0

}

############################################################
# ASSISTANT
############################################################

configure_server() {

    MODE=$(
        whiptail \
            --title "Assistant de configuration" \
            --radiolist \
            "Mode de connexion" \
            15 70 2 \
            "SSH"   "Connexion SSH (recommandé)" ON \
            "LOCAL" "MariaDB local" OFF \
            3>&1 1>&2 2>&3
    )

    [[ $? != 0 ]] && return

    case "$MODE" in

        SSH)

            configure_ssh_server

        ;;

        LOCAL)

            configure_local_server

        ;;

    esac

}
############################################################
# CONFIGURER LES DOSSIERS
############################################################

configure_directories() {

    BACKUP_DIR=$(input_box \
        "Sauvegardes" \
        "Répertoire :" \
        "${BACKUP_DIR:-./backups}")

    [[ $? != 0 ]] && return

    LOG_DIR=$(input_box \
        "Logs" \
        "Répertoire :" \
        "${LOG_DIR:-./logs}")

    [[ $? != 0 ]] && return

    EXPORT_DIR=$(input_box \
        "Exports" \
        "Répertoire :" \
        "${EXPORT_DIR:-./exports}")

    [[ $? != 0 ]] && return

    DATA_DIR=$(input_box \
        "Données" \
        "Répertoire :" \
        "${DATA_DIR:-./data}")

    [[ $? != 0 ]] && return

    CONFIG_DIR=$(input_box \
        "Configuration" \
        "Répertoire :" \
        "${CONFIG_DIR:-./config}")

    [[ $? != 0 ]] && return

    save_config

    info "

Répertoires enregistrés.

"

}

############################################################
# MOT DE PASSE ADMINISTRATEUR
############################################################

configure_password() {

    choose_password || return

    if ! change_manager_password "$PASSWORD"
    then

        error "

Impossible de modifier le mot de passe.

"

        return

    fi

    save_config

    info "

Mot de passe administrateur modifié.

"

}

############################################################
# TEST CONNEXION
############################################################

config_test_connection() {

    if test_connection
    then

        log_info "Connexion MariaDB validée."

        return 0

    fi

    log_error "Connexion MariaDB impossible."

    return 1

}

############################################################
# RESTAURER CONFIGURATION
############################################################

restore_config() {

    FILE=$(input_box \
        "Restaurer" \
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

}

############################################################
# VERSION MARIADB
############################################################

detect_mariadb_version() {

    ssh \
        -i "$SSH_KEY" \
        -p "$SSH_PORT" \
        "${SSH_USER}@${SSH_HOST}" \
        "docker exec $CONTAINER_NAME mariadb --version 2>/dev/null || docker exec $CONTAINER_NAME mysql --version"

}

############################################################
# ETAT DU CONTENEUR
############################################################

detect_container_state() {

    ssh \
        -i "$SSH_KEY" \
        -p "$SSH_PORT" \
        "${SSH_USER}@${SSH_HOST}" \
        "docker inspect -f '{{.State.Status}}' $CONTAINER_NAME"

}

############################################################
# HEALTHCHECK
############################################################

detect_container_health() {

    ssh \
        -i "$SSH_KEY" \
        -p "$SSH_PORT" \
        "${SSH_USER}@${SSH_HOST}" \
        "docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' $CONTAINER_NAME"

}

############################################################
# PORT MARIADB
############################################################

detect_mariadb_port() {

    local PORT

    PORT=$(ssh \
        -i "$SSH_KEY" \
        -p "$SSH_PORT" \
        "${SSH_USER}@${SSH_HOST}" \
        "docker exec $CONTAINER_NAME sh -c \"printenv MARIADB_PORT || printenv MYSQL_PORT\"")

    [[ -z "$PORT" ]] && PORT="3306"

    echo "$PORT"

}

############################################################
# TUNNEL DEJA OUVERT ?
############################################################

is_tunnel_running() {

    nc -z 127.0.0.1 "$SSH_LOCAL_PORT" >/dev/null 2>&1

}

############################################################
# TEST DU TUNNEL
############################################################

test_ssh_tunnel() {

    ssh_open_tunnel || return 1

    mariadb \
        -h127.0.0.1 \
        -P"$SSH_LOCAL_PORT" \
        -u"$USER" \
        -p"$PASSWORD" \
        -e "SELECT 1;" \
        >/dev/null 2>&1

}

############################################################
# AFFICHER LA CONFIGURATION
############################################################

show_config() {

    TEXT=""

    ########################################################
    # MARIA DB
    ########################################################

    TEXT+="Connexion MariaDB\n"
    TEXT+="===========================\n\n"

    if [[ "$SSH_ENABLED" == "true" ]]
    then
        TEXT+="Mode : SSH\n"
    else
        TEXT+="Mode : Local\n"
    fi

    TEXT+="\n"

    TEXT+="Host : $HOST\n"
    TEXT+="Port : $PORT\n"
    TEXT+="Utilisateur : $USER\n"

    ########################################################
    # ROOT
    ########################################################

    if [[ "$SSH_ENABLED" == "true" ]]
    then

        TEXT+="\n"

        TEXT+="Compte ROOT\n"
        TEXT+="===========================\n\n"

        TEXT+="Utilisateur : ${ROOT_USER:-root}\n"

    fi

    ########################################################
    # SSH
    ########################################################

    TEXT+="\n"

    TEXT+="SSH\n"
    TEXT+="===========================\n\n"

    TEXT+="Activé : $SSH_ENABLED\n"
    TEXT+="Serveur : $SSH_HOST\n"
    TEXT+="Port : $SSH_PORT\n"
    TEXT+="Utilisateur : $SSH_USER\n"
    TEXT+="Clé : $SSH_KEY\n"

    ########################################################
    # TUNNEL
    ########################################################

    TEXT+="\n"

    TEXT+="Tunnel SSH\n"
    TEXT+="===========================\n\n"

    TEXT+="Port local : $SSH_LOCAL_PORT\n"
    TEXT+="Port distant : $SSH_REMOTE_PORT\n"

    ########################################################
    # DOCKER
    ########################################################

    TEXT+="\n"

    TEXT+="Docker\n"
    TEXT+="===========================\n\n"

    TEXT+="Conteneur : $CONTAINER_NAME\n"

    whiptail \
        --title "Configuration actuelle" \
        --scrolltext \
        --msgbox "$TEXT" \
        28 90

}
############################################################
# CHARGER LA CONFIGURATION
############################################################

load_config() {

    [[ ! -f "$CONFIG_FILE" ]] && return 1

    source "$CONFIG_FILE"

    return 0

}
############################################################
# SAUVEGARDER LA CONFIGURATION
############################################################

save_config() {

cat > "$CONFIG_FILE" <<EOF
############################################################
# MariaDB Manager
# Configuration
############################################################

HOST="$HOST"

PORT="$PORT"

############################################################
# COMPTE MANAGER
############################################################

USER="$USER"

PASSWORD="$PASSWORD"

############################################################
# ROOT MARIADB
############################################################

ROOT_USER="${ROOT_USER:-root}"

############################################################
# SSH
############################################################

SSH_ENABLED="$SSH_ENABLED"

SSH_HOST="$SSH_HOST"

SSH_PORT="$SSH_PORT"

SSH_USER="$SSH_USER"

SSH_KEY="$SSH_KEY"

SSH_LOCAL_PORT="$SSH_LOCAL_PORT"

SSH_REMOTE_PORT="$SSH_REMOTE_PORT"

############################################################
# DOCKER
############################################################

CONTAINER_NAME="$CONTAINER_NAME"

############################################################
# DOSSIERS
############################################################

BACKUP_DIR="$BACKUP_DIR"

LOG_DIR="$LOG_DIR"

EXPORT_DIR="$EXPORT_DIR"

DATA_DIR="$DATA_DIR"

CONFIG_DIR="$CONFIG_DIR"

############################################################
# DIVERS
############################################################

DEFAULT_PASSWORD="$DEFAULT_PASSWORD"

BACKUP_KEEP="$BACKUP_KEEP"

############################################################
# DEBUG
############################################################

DEBUG="$DEBUG"

EOF

}
############################################################
# REINITIALISER
############################################################

reset_config() {

    confirm "

Réinitialiser la configuration ?

"

    [[ $? != 0 ]] && return

    ########################################################
    # MARIA DB
    ########################################################

    HOST="127.0.0.1"

    PORT="3306"

    USER="admin"

    PASSWORD=""

    ROOT_USER="root"

    ########################################################
    # SSH
    ########################################################

    SSH_ENABLED="false"

    SSH_HOST=""

    SSH_PORT="22"

    SSH_USER="ubuntu"

    SSH_KEY=""

    SSH_LOCAL_PORT="3307"

    SSH_REMOTE_PORT="3306"

    ########################################################
    # DOCKER
    ########################################################

    CONTAINER_NAME=""

    ########################################################
    # DOSSIERS
    ########################################################

    BACKUP_DIR="./backups"

    LOG_DIR="./logs"

    EXPORT_DIR="./exports"

    DATA_DIR="./data"

    CONFIG_DIR="./config"

    ########################################################
    # DIVERS
    ########################################################

    DEFAULT_PASSWORD=""

    BACKUP_KEEP="10"

    ########################################################
    # DEBUG
    ########################################################

    DEBUG="false"

    save_config

    load_config

    info "

Configuration réinitialisée.

"

}
############################################################
# PREMIERE CONFIGURATION
############################################################

first_configuration() {

    ########################################################
    # FICHIER ABSENT
    ########################################################

    if [[ ! -f "$CONFIG_FILE" ]]
    then

        configure_server

        return

    fi

    ########################################################
    # CHARGEMENT
    ########################################################

    load_config

    ########################################################
    # COMPATIBILITE
    ########################################################

    [[ -z "$ROOT_USER" ]] && ROOT_USER="root"

}
############################################################
# INFORMATIONS SERVEUR
############################################################

server_summary() {

    local VERSION
    local HEALTH
    local STATE

    VERSION=$(detect_mariadb_version)

    HEALTH=$(detect_container_health)

    STATE=$(detect_container_state)

    info "

==================================================

Configuration terminée

==================================================

Serveur SSH :

$SSH_HOST

Conteneur :

$CONTAINER_NAME

Etat :

$STATE

Santé :

$HEALTH

Version :

$VERSION

Compte Manager :

$USER

Tunnel SSH :

OK

"

}
############################################################
# MODE DEBUG
############################################################

configure_debug() {

    if whiptail \
        --yesno \
        "Activer le mode debug SSH ?" \
        10 60
    then

        DEBUG="true"

    else

        DEBUG="false"

    fi

    save_config

    info "

Mode debug :

$DEBUG

"

}
