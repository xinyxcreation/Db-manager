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
# MENU DASHBOARD
############################################################

dashboard_menu() {

    ssh_open_tunnel || return

    while true
    do

        CHOICE=$(
            whiptail \
                --title "Dashboard" \
                --menu "Choisissez une action" \
                20 80 10 \
                "1" "Santé du serveur" \
                "2" "Espace disque" \
                "3" "Mémoire" \
                "4" "Sauvegardes" \
                "5" "Dernières erreurs" \
                "6" "Derniers logs" \
                "0" "Retour" \
                3>&1 1>&2 2>&3
        )

        [[ $? != 0 ]] && return

        case "$CHOICE" in

            1) dashboard_health ;;
            2) dashboard_disk ;;
            3) dashboard_memory ;;
            4) dashboard_backups ;;
            5) dashboard_errors ;;
            6) dashboard_logs ;;
            0) return ;;

        esac

    done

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
