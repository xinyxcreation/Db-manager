############################################################
# ESPACE DISQUE
############################################################

dashboard_disk() {

    RESULT=$(df -h "$BACKUP_DIR" | awk 'NR==2')

    whiptail \
        --title "Espace disque" \
        --msgbox "$RESULT" \
        12 80

}

############################################################
# MEMOIRE
############################################################

dashboard_memory() {

    RESULT=$(free -h)

    whiptail \
        --title "Mémoire" \
        --scrolltext \
        --msgbox "$RESULT" \
        20 80

}

############################################################
# ETAT DES SAUVEGARDES
############################################################

dashboard_backups() {

    RESULT=$(find "$BACKUP_DIR" \
        -maxdepth 1 \
        -type f \
        | sort)

    [[ -z "$RESULT" ]] && RESULT="Aucune sauvegarde."

    whiptail \
        --title "Sauvegardes" \
        --scrolltext \
        --msgbox "$RESULT" \
        30 90

}

############################################################
# DERNIERES ERREURS
############################################################

dashboard_errors() {

    LOG="$LOG_DIR/mariadb-manager.log"

    if [[ ! -f "$LOG" ]]
    then

        info "Aucun journal disponible."

        return

    fi

    RESULT=$(grep "ERROR" "$LOG" | tail -20)

    [[ -z "$RESULT" ]] && RESULT="Aucune erreur."

    whiptail \
        --title "Dernières erreurs" \
        --scrolltext \
        --msgbox "$RESULT" \
        30 100

}

############################################################
# DERNIERS LOGS
############################################################

dashboard_logs() {

    LOG="$LOG_DIR/mariadb-manager.log"

    if [[ ! -f "$LOG" ]]
    then

        info "Aucun journal disponible."

        return

    fi

    whiptail \
        --title "Derniers logs" \
        --scrolltext \
        --textbox "$LOG" \
        30 100

}

############################################################
# SANTE DU SERVEUR
############################################################

dashboard_health() {

    if check_server
    then

        STATUS="Serveur MariaDB : OK"

    else

        STATUS="Serveur MariaDB : ERREUR"

    fi

    info "

Etat :

$STATUS

"

}

############################################################
# INITIALISATION
############################################################

dashboard_init() {

    dashboard_refresh

}

############################################################
# FIN
############################################################
