#!/bin/bash
#
# ============================================================
# MariaDB Manager
# database.sh
# Gestion des bases de données
# ============================================================

############################################################
# MENU
############################################################

database_menu() {

    while true
    do

        CHOICE=$(
        whiptail \
        --title "Gestion des bases de données" \
        --menu "Choisissez une action" \
        26 80 16 \
        "1" "Créer une application" \
        "2" "Créer une base" \
        "3" "Supprimer une base" \
        "4" "Renommer une base" \
        "5" "Lister les bases" \
        "6" "Optimiser une base" \
        "7" "Vérifier une base" \
        "8" "Statistiques" \
        "9"  "Réparer une base" \
        "10" "Dupliquer une base" \
        "11" "Export SQL" \
        "12" "Export SQL compressé" \
        "13" "Import SQL" \
        "14" "Vider une base" \
        "0" "Retour" \
        3>&1 1>&2 2>&3
        )

        RET=$?

        [[ $RET != 0 ]] && return

        case "$CHOICE" in

            1) create_application ;;

            2) create_database ;;

            3) delete_database ;;

            4) rename_database ;;

            5) list_databases ;;

            6) optimize_database ;;

            7) check_database ;;

            8) database_statistics ;;

            9) repair_database ;;

            10) duplicate_database ;;

            11) export_database ;;

            12) export_database_gzip ;;

            13) import_database ;;

            14) truncate_database ;;

            0) return ;;

        esac

    done

}

############################################################
# CREATION D'UNE APPLICATION
############################################################

create_application() {

    APP_NAME=$(input_box \
        "Nouvelle application" \
        "Nom de l'application :" \
        "")

    [[ $? != 0 ]] && return

    APP_NAME=$(echo "$APP_NAME" \
        | tr '[:upper:]' '[:lower:]' \
        | tr ' ' '_')

    if ! validate_database_name "$APP_NAME"
    then

        error "Nom invalide."

        return

    fi

    DB_NAME="$APP_NAME"

    DB_USER="${APP_NAME}_user"

    choose_password || return

    [[ -z "$PASSWORD" ]] && return

    if database_exists "$DB_NAME"
    then

        error "La base existe déjà."

        return

    fi

    if user_exists "$DB_USER"
    then

        error "L'utilisateur existe déjà."

        return

    fi

    create_database_internal "$DB_NAME"

    create_db_user \
        "$DB_USER" \
        "$PASSWORD"

    grant_database_permissions \
        "$DB_NAME" \
        "$DB_USER"

    save_application_files

    password_summary

}

############################################################
# CREATION INTERNE D'UNE BASE
############################################################

create_database_internal() {

    local database="$1"

    db_execute "

        CREATE DATABASE \`$database\`

        CHARACTER SET utf8mb4

        COLLATE utf8mb4_unicode_ci;

    "

    log_info "Base créée : $database"

}

############################################################
# CREER UNE BASE
############################################################

create_database() {

    DB_NAME=$(input_box \
        "Créer une base" \
        "Nom de la base :" \
        "")

    [[ $? != 0 ]] && return

    DB_NAME=$(echo "$DB_NAME" \
        | tr '[:upper:]' '[:lower:]' \
        | tr ' ' '_')

    if ! validate_database_name "$DB_NAME"
    then

        error "Nom invalide."

        return

    fi

    if database_exists "$DB_NAME"
    then

        error "Cette base existe déjà."

        return

    fi


    create_database_internal "$DB_NAME"

info "Base créée."

}

############################################################
# LISTER LES BASES
############################################################

list_databases() {

    local result

    result=$(db_query \
        -N -B \
        -e "

        SELECT

            schema_name

        FROM

            information_schema.schemata

        WHERE

            schema_name NOT IN
            (
                'mysql',
                'performance_schema',
                'information_schema',
                'sys'
            )

        ORDER BY

            schema_name;

        ")

    if [[ -z "$result" ]]
    then

        result="Aucune base."

    fi

    whiptail \
        --title "Bases disponibles" \
        --msgbox "$result" \
        25 70

}
############################################################
# SELECTIONNER UNE BASE
############################################################

select_database() {

    local databases
    local options=()

    databases=$(db_query \
        -N -B \
        -e "
        SELECT
            schema_name
        FROM
            information_schema.schemata
        WHERE
            schema_name NOT IN
            (
                'mysql',
                'performance_schema',
                'information_schema',
                'sys'
            )
        ORDER BY
            schema_name;
        ")

    while IFS= read -r database
    do

        [[ -z "$database" ]] && continue

        options+=("$database" "")

    done <<< "$databases"

    if [[ ${#options[@]} -eq 0 ]]
    then
        error "Aucune base disponible."
        return 1
    fi

    whiptail \
        --title "Bases de données" \
        --menu "Choisissez une base" \
        26 80 16 \
        "${options[@]}" \
        3>&1 1>&2 2>&3

}

############################################################
# SUPPRIMER UNE BASE
############################################################

delete_database() {

    DB_NAME=$(select_database)

    [[ $? != 0 ]] && return

    confirm "Supprimer définitivement la base '$DB_NAME' ?"

    [[ $? != 0 ]] && return

    db_execute "
        DROP DATABASE \`$DB_NAME\`;
    "

    log_warning "Base supprimée : $DB_NAME"

    info "Base supprimée avec succès."

}

############################################################
# RENOMMER UNE BASE
############################################################

rename_database() {

    OLD_NAME=$(select_database)

    [[ $? != 0 ]] && return

    NEW_NAME=$(input_box \
        "Renommer une base" \
        "Nouveau nom :" \
        "$OLD_NAME")

    [[ $? != 0 ]] && return

    NEW_NAME=$(echo "$NEW_NAME" \
        | tr '[:upper:]' '[:lower:]' \
        | tr ' ' '_')

    if ! validate_database_name "$NEW_NAME"
    then
        error "Nom invalide."
        return
    fi

    if database_exists "$NEW_NAME"
    then
        error "Cette base existe déjà."
        return
    fi

    error "
MariaDB ne permet pas de renommer une base directement.

Cette fonction sera disponible dans une prochaine version
(copie automatique des tables).
"

}

############################################################
# OPTIMISER UNE BASE
############################################################

optimize_database() {

    DB_NAME=$(select_database)

    [[ $? != 0 ]] && return

    TABLES=$(db_query \
        -N -B \
        "$DB_NAME" \
        -e "SHOW TABLES;")

    while IFS= read -r table
    do

        [[ -z "$table" ]] && continue

        db_execute "
            OPTIMIZE TABLE \`$DB_NAME\`.\`$table\`;
        "

    done <<< "$TABLES"

    log_info "Optimisation : $DB_NAME"

    info "Optimisation terminée."

}

############################################################
# VERIFIER UNE BASE
############################################################

check_database() {

    DB_NAME=$(select_database)

    [[ $? != 0 ]] && return

    TABLES=$(db_query \
        -N -B \
        "$DB_NAME" \
        -e "SHOW TABLES;")

    RESULT=""

    while IFS= read -r table
    do

        [[ -z "$table" ]] && continue

        STATUS=$(db_query \
            "$DB_NAME" \
            -N -B \
            -e "CHECK TABLE \`$table\`;")

        RESULT+="$STATUS\n"

    done <<< "$TABLES"

    whiptail \
        --title "Vérification" \
        --msgbox "$RESULT" \
        25 90

    log_info "Vérification : $DB_NAME"

}
############################################################
# STATISTIQUES
############################################################

database_statistics() {

    local DATABASES
    local TABLES
    local SIZE

    DATABASES=$(db_scalar "
        SELECT COUNT(*)
        FROM information_schema.schemata
        WHERE schema_name NOT IN
        (
            'information_schema',
            'mysql',
            'performance_schema',
            'sys'
        );
    ")

    TABLES=$(db_scalar "
        SELECT COUNT(*)
        FROM information_schema.tables
        WHERE table_schema NOT IN
        (
            'information_schema',
            'mysql',
            'performance_schema',
            'sys'
        );
    ")

    SIZE=$(db_scalar "
        SELECT
            ROUND(
                SUM(data_length+index_length)/1024/1024,
                2
            )
        FROM information_schema.tables;
    ")

    whiptail \
        --title "Statistiques MariaDB" \
        --msgbox "

Nombre de bases :

$DATABASES


Nombre de tables :

$TABLES


Taille totale :

${SIZE} Mo

" \
        18 60

}

############################################################
# REPARER UNE BASE
############################################################

repair_database() {

    DB_NAME=$(select_database)

    [[ $? != 0 ]] && return

    TABLES=$(db_query \
        "$DB_NAME" \
        -N -B \
        -e "SHOW TABLES;")

    while IFS= read -r TABLE
    do

        [[ -z "$TABLE" ]] && continue

        db_execute "

            REPAIR TABLE

            \`$DB_NAME\`.\`$TABLE\`;

        "

    done <<< "$TABLES"

    log_info "Réparation : $DB_NAME"

    info "Réparation terminée."

}

############################################################
# DUPLIQUER UNE BASE
############################################################

duplicate_database() {

    SOURCE=$(select_database)

    [[ $? != 0 ]] && return

    DESTINATION=$(input_box \
        "Dupliquer une base" \
        "Nouvelle base :" \
        "${SOURCE}_copy")

    [[ $? != 0 ]] && return

    DESTINATION=$(echo "$DESTINATION" \
        | tr '[:upper:]' '[:lower:]' \
        | tr ' ' '_')

    if database_exists "$DESTINATION"
    then

        error "La base existe déjà."

        return

    fi

    create_database_internal "$DESTINATION"

    TABLES=$(db_query \
        "$SOURCE" \
        -N -B \
        -e "SHOW TABLES;")

    while IFS= read -r TABLE
    do

        [[ -z "$TABLE" ]] && continue

        db_execute "

        CREATE TABLE

        \`$DESTINATION\`.\`$TABLE\`

        LIKE

        \`$SOURCE\`.\`$TABLE\`;

        "

        db_execute "

        INSERT INTO

        \`$DESTINATION\`.\`$TABLE\`

        SELECT *

        FROM

        \`$SOURCE\`.\`$TABLE\`;

        "

    done <<< "$TABLES"

    log_info "Base dupliquée : $SOURCE -> $DESTINATION"

    info "Duplication terminée."

}

############################################################
# VIDER UNE BASE
############################################################

truncate_database() {

    DB_NAME=$(select_database)

    [[ $? != 0 ]] && return

    confirm "

Supprimer toutes les données ?

Les tables seront conservées.

"

    [[ $? != 0 ]] && return

    TABLES=$(db_query \
        "$DB_NAME" \
        -N -B \
        -e "SHOW TABLES;")

    db_execute "

        SET FOREIGN_KEY_CHECKS=0;

    "

    while IFS= read -r TABLE
    do

        [[ -z "$TABLE" ]] && continue

        db_execute "

        TRUNCATE TABLE

        \`$DB_NAME\`.\`$TABLE\`;

        "

    done <<< "$TABLES"

    db_execute "

        SET FOREIGN_KEY_CHECKS=1;

    "

    log_warning "Base vidée : $DB_NAME"

    info "Toutes les données ont été supprimées."

}
