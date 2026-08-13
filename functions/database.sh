#!/bin/bash
#
# ============================================================
# DB Manager
# database.sh
# Gestion des bases de données
# ============================================================

############################################################
# MENU
############################################################

database_menu() {

    ssh_open_tunnel || return

    while true
    do

        CHOICE=$(
        whiptail \
        --title "$APP_NAME - Bases de données" \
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
# CREATION D'UNE APP
############################################################

create_application() {

    APP_NAME=$(input_box \
        "Créer une application" \
        "Nom de l'application :" \
        "")

    [[ $? != 0 ]] && return

    APP_NAME=$(echo "$APP_NAME" \
        | tr '[:upper:]' '[:lower:]' \
        | sed 's/[^a-z0-9]/_/g')

    if ! validate_database_name "$APP_NAME"
    then

        error "Nom invalide."

        return

    fi

    if database_exists "$APP_NAME"
    then

        error "Cette application existe déjà."

        return

    fi

    DB_NAME="$APP_NAME"

    DB_USER="${APP_NAME}_user"

    choose_password || return
debug "USER=$USER"
debug "SSH_LOCAL_PORT=$SSH_LOCAL_PORT"
debug "DB_NAME=$DB_NAME"
info "Étape 3"

    if ! create_database_internal "$DB_NAME"
    then

        error "

Impossible de créer la base.

"

        return

    fi

    info "Étape 4"

    RET=0

    type create_db_user

    create_db_user "$DB_USER" "$PASSWORD"

    RET=$?

    info "Retour create_db_user = $RET"

    info "Retour create_db_user = $RET"

    if [[ $RET -ne 0 ]]
    then

        delete_database_internal "$DB_NAME"

        error "

    Impossible de créer l'utilisateur.

    "

        return

    fi

    info "Étape 5"

    ############################################################
    # DROITS APPLICATION
    ############################################################

    if ! grant_database_permissions \
        "$DB_NAME" \
        "$DB_USER"
    then

        delete_db_user "$DB_USER"

        delete_database_internal "$DB_NAME"

        error "

Impossible d'accorder les permissions.

"

        return

    fi

    ############################################################
    # RECAPITULATIF
    ############################################################

    log_info "Application créée : $APP_NAME"

    info "

Application créée.

"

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

}
############################################################
# SUPPRESSION INTERNE D'UNE BASE
############################################################

delete_database_internal() {

    local database="$1"

    db_execute "

    DROP DATABASE IF EXISTS \`$database\`;

    " || return 1

    return 0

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
        | sed 's/[^a-z0-9]/_/g')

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


    if ! create_database_internal "$DB_NAME"
    then

        error "

    Impossible de créer la base.

    "

        return

    fi

    info " Base créée. "
    log_info "Base créée : $DB_NAME"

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
        --title "$APP_NAME - Bases disponibles" \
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
        --title "$APP_NAME - Bases de données" \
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

    if ! db_execute "

    DROP DATABASE \`$DB_NAME\`;

    "
    then

        error "

    Impossible de supprimer la base.

    "

        return

    fi

    if database_exists "$DB_NAME"
    then

        error "

    La base existe toujours.

    "

        return

    fi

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
        | sed 's/[^a-z0-9]/_/g')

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

        if ! db_execute "

            OPTIMIZE TABLE

            \`$DB_NAME\`.\`$table\`;

        "
        then

            error "

        Impossible d'optimiser la table :

        $table

        "
            log_error "Erreur sur la table $table"
            return

        fi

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
        if echo "$STATUS" | grep -Eqi "error|warning|corrupt|crashed"
        then

            log_warning "Problème détecté sur la table $table"

        fi
    done <<< "$TABLES"

    whiptail \
        --title "$APP_NAME - Vérification" \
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
        --title "$APP_NAME - Statistiques" \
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

        if ! db_execute "

            REPAIR TABLE

            \`$DB_NAME\`.\`$TABLE\`;

        "
        then

            error "

        Impossible de réparer la table :

        $TABLE

        "
            log_error "Erreur sur la table $TABLE"
            return

        fi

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
        | sed 's/[^a-z0-9]/_/g')
    if ! validate_database_name "$DESTINATION"
    then

        error "Nom invalide."

        return

    fi
    if database_exists "$DESTINATION"
    then

        error "La base existe déjà."

        return

    fi

    if ! create_database_internal "$DESTINATION"
    then

        error "

    Impossible de créer la base de destination.

    "

        return

    fi

    TABLES=$(db_query \
        "$SOURCE" \
        -N -B \
        -e "SHOW TABLES;")

    while IFS= read -r TABLE
    do

        [[ -z "$TABLE" ]] && continue

        if ! db_execute "

        CREATE TABLE

        \`$DESTINATION\`.\`$TABLE\`

        LIKE

        \`$SOURCE\`.\`$TABLE\`;

        "
        then

            error "

        Impossible de copier la table :

        $TABLE

        "
            delete_database_internal "$DESTINATION"
            log_error "Duplication annulée : suppression de $DESTINATION"
            return

        fi

        if ! db_execute "

        INSERT INTO

        \`$DESTINATION\`.\`$TABLE\`

        SELECT *

        FROM

        \`$SOURCE\`.\`$TABLE\`;

        "
        then

            error "

        Impossible de copier les données de :

        $TABLE

        "
            delete_database_internal "$DESTINATION"
            log_error "Duplication annulée : suppression de $DESTINATION"
            return

        fi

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

    if ! db_execute "

    SET FOREIGN_KEY_CHECKS=0;

    "
    then

        error "

    Impossible de désactiver les contraintes de clés étrangères.

    "

        return

    fi

    while IFS= read -r TABLE
    do

        [[ -z "$TABLE" ]] && continue

        if ! db_execute "

        TRUNCATE TABLE

        \`$DB_NAME\`.\`$TABLE\`;

        "
        then

            db_execute "

        SET FOREIGN_KEY_CHECKS=1;

        "

            error "

        Impossible de vider la table :

        $TABLE

        "
            log_warning "TRUNCATE interrompu sur $TABLE"
            return

        fi

    done <<< "$TABLES"

    if ! db_execute "

        SET FOREIGN_KEY_CHECKS=1;

    "
    then

        log_warning "Impossible de réactiver FOREIGN_KEY_CHECKS."
    fi

    log_warning "Base vidée : $DB_NAME"

    info "Toutes les données ont été supprimées."

}
