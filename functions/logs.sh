#!/bin/bash
#
# ============================================================
# MariaDB Manager
# logs.sh
# Gestion des journaux
# ============================================================

############################################################
# INITIALISATION
############################################################

init_logs() {

    mkdir -p "$LOG_DIR"

    touch "$LOG_DIR/mariadb-manager.log"

}

############################################################
# DATE UTC
############################################################

log_date() {

    date -u +"%Y-%m-%d %H:%M:%S"

}

############################################################
# ECRITURE
############################################################

write_log() {

    local level="$1"

    shift

    local message="$*"

    echo "[$(log_date)] [$level] $message" \
        >> "$LOG_DIR/mariadb-manager.log"

}

############################################################
# INFO
############################################################

log_info() {

    write_log "INFO" "$@"

}

############################################################
# WARNING
############################################################

log_warning() {

    write_log "WARNING" "$@"

}

############################################################
# ERROR
############################################################

log_error() {

    write_log "ERROR" "$@"

}

############################################################
# DEBUG
############################################################

log_debug() {

    if [[ "$DEBUG" == "true" ]]
    then

        write_log "DEBUG" "$@"

    fi

}

############################################################
# AFFICHER
############################################################

show_logs() {

    whiptail \
        --scrolltext \
        --title "Journal MariaDB Manager" \
        --textbox \
        "$LOG_DIR/mariadb-manager.log" \
        30 100

}

############################################################
# VIDER
############################################################

clear_logs() {

    confirm "Vider le journal ?"

    [[ $? != 0 ]] && return

    > "$LOG_DIR/mariadb-manager.log"

    log_info "Journal vidé."

    info "Journal vidé."

}

############################################################
# EXPORTER
############################################################

export_logs() {

    create_directory "$BACKUP_DIR"

    FILE="$BACKUP_DIR/logs_$(timestamp).log"

    cp \
        "$LOG_DIR/mariadb-manager.log" \
        "$FILE"

    info "

Journal exporté.

$FILE

"

}

############################################################
# MENU
############################################################

logs_menu() {

    while true
    do

        CHOICE=$(
        whiptail \
            --title "Logs" \
            --menu "Choisissez une action" \
            18 70 8 \
            "1" "Afficher" \
            "2" "Exporter" \
            "3" "Vider" \
            "0" "Retour" \
            3>&1 1>&2 2>&3
        )

        [[ $? != 0 ]] && return

        case "$CHOICE" in

            1)

                show_logs

            ;;

            2)

                export_logs

            ;;

            3)

                clear_logs

            ;;

            0)

                return

            ;;

        esac

    done

}
