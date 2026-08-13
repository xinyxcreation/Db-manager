#!/bin/bash
#
# ============================================================
# MariaDB Manager
# migration.sh
# Gestion des migrations SQL
# ============================================================

############################################################
# MENU
############################################################

migration_menu() {

    ssh_open_tunnel || return

    while true
    do

        CHOICE=$(
        whiptail \
            --title "Migrations" \
            --menu "Choisissez une action" \
            22 80 12 \
            "1" "Exécuter les migrations" \
            "2" "Créer une migration" \
            "3" "Lister les migrations" \
            "4" "Afficher schema_version" \
            "5" "Réinitialiser schema_version" \
            "6" "Créer la table settings" \
            "0" "Retour" \
            3>&1 1>&2 2>&3
        )

        [[ $? != 0 ]] && return

        case "$CHOICE" in

            1)

                run_migrations

            ;;

            2)

                create_migration

            ;;

            3)

                list_migrations

            ;;

            4)

                show_schema_version

            ;;

            5)

                reset_schema_version

            ;;

            6)

                create_settings_table

            ;;

            0)

                return

            ;;

        esac

    done

}

############################################################
# EXECUTER LES MIGRATIONS
############################################################

run_migrations() {

    DATABASE=$(select_database)

    [[ $? != 0 ]] && return

    MIGRATION_DIR="$SCRIPT_DIR/migrations"

    create_directory "$MIGRATION_DIR"

    FILES=$(find "$MIGRATION_DIR" \
        -maxdepth 1 \
        -name "*.sql" \
        | sort)

    while IFS= read -r FILE
    do

        [[ -z "$FILE" ]] && continue

        mysql \
            -h "$HOST" \
            -P "$PORT" \
            -u "$USER" \
            -p"$PASSWORD" \
            "$DATABASE" \
            < "$FILE"

        if [[ $? -ne 0 ]]
        then

            error "

Erreur :

$FILE

"

            return

        fi

        log_info "Migration exécutée : $FILE"

    done <<< "$FILES"

    info "

Toutes les migrations ont été exécutées.

"

}

############################################################
# CREER UNE MIGRATION
############################################################

create_migration() {

    NAME=$(input_box \
        "Nouvelle migration" \
        "Nom :" \
        "")

    [[ $? != 0 ]] && return

    NAME=$(echo "$NAME" \
        | tr ' ' '_' \
        | tr '[:upper:]' '[:lower:]')

    create_directory "$SCRIPT_DIR/migrations"

    NUMBER=$(printf "%03d" \
        $(( $(find "$SCRIPT_DIR/migrations" \
        -name "*.sql" \
        | wc -l) + 1 )))

    FILE="$SCRIPT_DIR/migrations/${NUMBER}_${NAME}.sql"

    cat > "$FILE" <<EOF
-- ==========================================================
-- Migration $NUMBER
-- $NAME
-- ==========================================================

START TRANSACTION;



COMMIT;
EOF

    info "

Migration créée :

$FILE

"

    log_info "Migration créée : $FILE"

}
############################################################
# LISTER LES MIGRATIONS
############################################################

list_migrations() {

    create_directory "$SCRIPT_DIR/migrations"

    RESULT=$(find "$SCRIPT_DIR/migrations" \
        -maxdepth 1 \
        -name "*.sql" \
        | sort)

    [[ -z "$RESULT" ]] && RESULT="Aucune migration."

    whiptail \
        --title "Migrations disponibles" \
        --scrolltext \
        --msgbox "$RESULT" \
        30 90

}

############################################################
# AFFICHER SCHEMA_VERSION
############################################################

show_schema_version() {

    DATABASE=$(select_database)

    [[ $? != 0 ]] && return

    VERSION=$(db_scalar "

        SELECT value

        FROM settings

        WHERE \`key\`='schema_version'

        LIMIT 1;

    ")

    [[ -z "$VERSION" ]] && VERSION="Inconnue"

    info "

Version du schéma :

$VERSION

"

}

############################################################
# REINITIALISER SCHEMA_VERSION
############################################################

reset_schema_version() {

    DATABASE=$(select_database)

    [[ $? != 0 ]] && return

    confirm "

Réinitialiser schema_version à 1 ?

"

    [[ $? != 0 ]] && return

    db_query \
        "$DATABASE" \
        -e "

        UPDATE settings

        SET value='1'

        WHERE \`key\`='schema_version';

        "

    log_info "schema_version réinitialisé."

    info "

schema_version = 1

"

}

############################################################
# CREER LA TABLE SETTINGS
############################################################

create_settings_table() {

    DATABASE=$(select_database)

    [[ $? != 0 ]] && return

    db_query \
        "$DATABASE" \
        -e "

        CREATE TABLE IF NOT EXISTS settings (

            \`key\` VARCHAR(100) PRIMARY KEY,

            value TEXT NOT NULL

        );

        "

    db_query \
        "$DATABASE" \
        -e "

        INSERT IGNORE INTO settings

        (\`key\`, value)

        VALUES

        ('schema_version','1');

        "

    log_info "Table settings créée."

    info "

Table settings créée.

"

}

############################################################
# FIN
############################################################
