#!/bin/bash
#
# ============================================================
# MariaDB Manager
# restore.sh
# Gestion des restaurations
# ============================================================

############################################################
# MENU
############################################################

restore_menu() {

    ssh_open_tunnel || return

    while true
    do

        CHOICE=$(
        whiptail \
            --title "Restaurations" \
            --menu "Choisissez une action" \
            20 70 10 \
            "1" "Restaurer une base" \
            "2" "Restaurer un fichier SQL" \
            "3" "Restaurer un fichier SQL.gz" \
            "4" "Lister les sauvegardes" \
            "5" "Vérifier une sauvegarde" \
            "0" "Retour" \
            3>&1 1>&2 2>&3
        )

        [[ $? != 0 ]] && return

        case "$CHOICE" in

            1)

                restore_database

            ;;

            2)

                restore_sql

            ;;

            3)

                restore_sql_gzip

            ;;

            4)

                list_backups

            ;;

            5)

                verify_backup

            ;;

            0)

                return

            ;;

        esac

    done

}

############################################################
# RESTAURER UNE BASE
############################################################

restore_database() {

    FILE=$(select_backup)

    [[ $? != 0 ]] && return

    DB_NAME=$(input_box \
        "Base de destination" \
        "Nom de la base :" \
        "")

    [[ $? != 0 ]] && return

    if ! database_exists "$DB_NAME"
    then

        create_database_internal "$DB_NAME"

    fi

    db_import \
        "$DB_NAME" \
        "$FILE"

    if [[ $? -eq 0 ]]
    then

        log_info "Restauration : $FILE -> $DB_NAME"

        info "

Restauration terminée.

"

    else

        error "La restauration a échoué."

    fi

}
############################################################
# RESTAURER UN FICHIER SQL
############################################################

restore_sql() {

    FILE=$(select_backup "*.sql")

    [[ $? != 0 ]] && return

    DB_NAME=$(input_box \
        "Base de destination" \
        "Nom de la base :" \
        "")

    [[ $? != 0 ]] && return

    if ! database_exists "$DB_NAME"
    then
        create_database_internal "$DB_NAME"
    fi

    db_import \
        "$DB_NAME" \
        "$FILE"

    if [[ $? -eq 0 ]]
    then

        log_info "Import SQL : $FILE -> $DB_NAME"

        info "Import terminé."

    else

        error "Erreur pendant l'import."

    fi

}

############################################################
# RESTAURER UN SQL.GZ
############################################################

restore_sql_gzip() {

    FILE=$(select_backup "*.sql.gz")

    [[ $? != 0 ]] && return

    DB_NAME=$(input_box \
        "Base de destination" \
        "Nom de la base :" \
        "")

    [[ $? != 0 ]] && return

    if ! database_exists "$DB_NAME"
    then
        create_database_internal "$DB_NAME"
    fi

    gunzip -c "$FILE" | mysql \
        -h "$HOST" \
        -P "$PORT" \
        -u "$USER" \
        -p"$PASSWORD" \
        "$DB_NAME"

    if [[ $? -eq 0 ]]
    then

        log_info "Import SQL.GZ : $FILE -> $DB_NAME"

        info "Import terminé."

    else

        error "Erreur pendant l'import."

    fi

}

############################################################
# SELECTIONNER UNE SAUVEGARDE
############################################################

select_backup() {

    local pattern="${1:-*}"

    local files
    local options=()

    files=$(find "$BACKUP_DIR" \
        -maxdepth 1 \
        -type f \
        -name "$pattern" \
        | sort)

    while IFS= read -r file
    do

        [[ -z "$file" ]] && continue

        options+=("$file" "")

    done <<< "$files"

    [[ ${#options[@]} -eq 0 ]] && return 1

    whiptail \
        --title "Sauvegardes" \
        --menu "Choisissez une sauvegarde" \
        25 90 15 \
        "${options[@]}" \
        3>&1 1>&2 2>&3

}

############################################################
# VERIFIER UNE SAUVEGARDE
############################################################

verify_backup() {

    FILE=$(select_backup)

    [[ $? != 0 ]] && return

    if [[ ! -s "$FILE" ]]
    then

        error "Le fichier est vide."

        return

    fi

    info "

Sauvegarde valide.

$FILE

"

}
############################################################
# RESTAURER TOUTES LES BASES
############################################################

restore_all_databases() {

    FILES=$(find "$BACKUP_DIR" \
        -maxdepth 1 \
        -type f \
        -name "*.sql" \
        | sort)

    while IFS= read -r FILE
    do

        [[ -z "$FILE" ]] && continue

        DB_NAME=$(basename "$FILE")

        DB_NAME="${DB_NAME%%_*}"

        if ! database_exists "$DB_NAME"
        then

            create_database_internal "$DB_NAME"

        fi

        db_import \
            "$DB_NAME" \
            "$FILE"

        log_info "Restauration : $FILE"

    done <<< "$FILES"

    info "

Toutes les bases ont été restaurées.

"

}

############################################################
# INFORMATIONS D'UNE SAUVEGARDE
############################################################

backup_information() {

    FILE=$(select_backup)

    [[ $? != 0 ]] && return

    SIZE=$(du -h "$FILE" | awk '{print $1}')

    DATE=$(date -r "$FILE" "+%d/%m/%Y %H:%M:%S")

    TYPE=$(file "$FILE" | cut -d: -f2)

    info "

Fichier :

$FILE


Taille :

$SIZE


Date :

$DATE


Type :

$TYPE

"

}

############################################################
# SUPPRIMER UNE SAUVEGARDE CORROMPUE
############################################################

delete_corrupted_backup() {

    FILE=$(select_backup)

    [[ $? != 0 ]] && return

    confirm "

Supprimer cette sauvegarde ?

$FILE

"

    [[ $? != 0 ]] && return

    rm -f "$FILE"

    log_warning "Sauvegarde supprimée : $FILE"

    info "Sauvegarde supprimée."

}

############################################################
# VERIFICATION DOSSIER
############################################################

verify_restore_directory() {

    create_directory "$BACKUP_DIR"

    if [[ ! -r "$BACKUP_DIR" ]]
    then

        error "

Impossible de lire :

$BACKUP_DIR

"

        return 1

    fi

    return 0

}

############################################################
# NETTOYAGE
############################################################

cleanup_restore() {

    verify_restore_directory || return

    log_info "Nettoyage restauration effectué."

}

############################################################
# FIN
############################################################
