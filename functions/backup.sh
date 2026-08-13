#!/bin/bash
#
# ============================================================
# MariaDB Manager
# backup.sh
# Gestion des sauvegardes
# ============================================================

############################################################
# MENU
############################################################

backup_menu() {

    ssh_open_tunnel || return

    while true
    do

        CHOICE=$(
        whiptail \
            --title "Sauvegardes" \
            --menu "Choisissez une action" \
            20 70 10 \
            "1" "Sauvegarder une base" \
            "2" "Sauvegarder toutes les bases" \
            "3" "Lister les sauvegardes" \
            "4" "Supprimer une sauvegarde" \
            "5" "Compresser les sauvegardes" \
            "0" "Retour" \
            3>&1 1>&2 2>&3
        )

        [[ $? != 0 ]] && return

        case "$CHOICE" in

            1)

                backup_database

            ;;

            2)

                backup_all_databases

            ;;

            3)

                list_backups

            ;;

            4)

                delete_backup

            ;;

            5)

                compress_backups

            ;;

            0)

                return

            ;;

        esac

    done

}

############################################################
# SAUVEGARDE D'UNE BASE
############################################################

backup_database() {

    DB_NAME=$(select_database)

    [[ $? != 0 ]] && return

    create_directory "$BACKUP_DIR"

    FILE="$BACKUP_DIR/${DB_NAME}_$(timestamp).sql"

    db_export \
        "$DB_NAME" \
        "$FILE"

    if [[ $? -eq 0 ]]
    then

        log_info "Sauvegarde : $FILE"

        info "

Sauvegarde terminée.

$FILE

"

    else

        error "La sauvegarde a échoué."

    fi

}
############################################################
# SAUVEGARDE DE TOUTES LES BASES
############################################################

backup_all_databases() {

    create_directory "$BACKUP_DIR"

    DATABASES=$(db_query \
        -N -B \
        -e "
        SELECT schema_name
        FROM information_schema.schemata
        WHERE schema_name NOT IN
        (
            'information_schema',
            'mysql',
            'performance_schema',
            'sys'
        )
        ORDER BY schema_name;
        ")

    while IFS= read -r DATABASE
    do

        [[ -z "$DATABASE" ]] && continue

        FILE="$BACKUP_DIR/${DATABASE}_$(timestamp).sql"

        db_export \
            "$DATABASE" \
            "$FILE"

        log_info "Sauvegarde : $DATABASE"

    done <<< "$DATABASES"

    info "Toutes les bases ont été sauvegardées."

}

############################################################
# LISTER LES SAUVEGARDES
############################################################

list_backups() {

    create_directory "$BACKUP_DIR"

    RESULT=$(find "$BACKUP_DIR" \
        -maxdepth 1 \
        -type f \
        \( -name "*.sql" -o -name "*.sql.gz" \) \
        | sort)

    [[ -z "$RESULT" ]] && RESULT="Aucune sauvegarde."

    whiptail \
        --title "Sauvegardes disponibles" \
        --scrolltext \
        --msgbox "$RESULT" \
        25 90

}

############################################################
# SUPPRIMER UNE SAUVEGARDE
############################################################

delete_backup() {

    FILE=$(find "$BACKUP_DIR" \
        -maxdepth 1 \
        -type f \
        | sort \
        | whiptail \
            --title "Supprimer une sauvegarde" \
            --menu "Choisissez un fichier" \
            25 90 15 \
            $(while read -r f; do
                echo "$f" ""
              done) \
            3>&1 1>&2 2>&3)

    [[ $? != 0 ]] && return

    confirm "Supprimer :

$FILE"

    [[ $? != 0 ]] && return

    rm -f "$FILE"

    log_warning "Sauvegarde supprimée : $FILE"

    info "Sauvegarde supprimée."

}

############################################################
# COMPRESSER LES SAUVEGARDES
############################################################

compress_backups() {

    FILES=$(find "$BACKUP_DIR" \
        -maxdepth 1 \
        -type f \
        -name "*.sql")

    while IFS= read -r FILE
    do

        [[ -z "$FILE" ]] && continue

        gzip -f "$FILE"

        log_info "Compression : $FILE"

    done <<< "$FILES"

    info "Compression terminée."

}
############################################################
# ROTATION DES SAUVEGARDES
############################################################

rotate_backups() {

    create_directory "$BACKUP_DIR"

    local keep="${BACKUP_KEEP:-10}"

    find "$BACKUP_DIR" \
        -type f \
        \( -name "*.sql" -o -name "*.sql.gz" \) \
        -printf "%T@ %p\n" \
        | sort -nr \
        | tail -n +$((keep + 1)) \
        | cut -d' ' -f2- \
        | while IFS= read -r FILE
        do

            [[ -z "$FILE" ]] && continue

            rm -f "$FILE"

            log_info "Ancienne sauvegarde supprimée : $FILE"

        done

}

############################################################
# ESPACE DISQUE
############################################################

backup_disk_usage() {

    local usage

    usage=$(df -h "$BACKUP_DIR" \
        | awk 'NR==2 {print $5}')

    info "

Utilisation du disque :

$usage

"

}

############################################################
# EXPORT CONFIGURATION
############################################################

export_configuration() {

    create_directory "$BACKUP_DIR"

    cp \
        "$CONFIG_FILE" \
        "$BACKUP_DIR/config_$(timestamp).conf"

    log_info "Configuration exportée."

    info "

Configuration exportée.

"

}

############################################################
# TAILLE DES SAUVEGARDES
############################################################

backup_size() {

    local size

    size=$(du -sh "$BACKUP_DIR" \
        | awk '{print $1}')

    info "

Taille totale :

$size

"

}

############################################################
# NETTOYAGE
############################################################

cleanup_backups() {

    rotate_backups

    compress_backups

    info "

Nettoyage terminé.

"

}

############################################################
# VERIFICATION
############################################################

verify_backup_directory() {

    create_directory "$BACKUP_DIR"

    if [[ ! -w "$BACKUP_DIR" ]]
    then

        error "Impossible d'écrire dans :

$BACKUP_DIR"

        return 1

    fi

    return 0

}

############################################################
# FIN
############################################################
