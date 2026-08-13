#!/bin/bash
#
# ============================================================
# MariaDB Manager
# sql.sh
# Console SQL
# ============================================================

############################################################
# MENU
############################################################

sql_menu() {

    ssh_open_tunnel || return

    while true
    do

        CHOICE=$(
        whiptail \
            --title "Console SQL" \
            --menu "Choisissez une action" \
            22 80 12 \
            "1" "Console SQL interactive" \
            "2" "Exécuter une requête" \
            "3" "Exécuter un fichier SQL" \
            "4" "Historique" \
            "5" "Favoris SQL" \
            "6" "Exporter le résultat (CSV)" \
            "7" "Afficher les tables" \
            "8" "Décrire une table" \
            "9" "Compter les lignes" \
            "0" "Retour" \
            3>&1 1>&2 2>&3
        )

        [[ $? != 0 ]] && return

        case "$CHOICE" in

            1)

                sql_console

            ;;

            2)

                sql_query

            ;;

            3)

                sql_file

            ;;

            4)

                sql_history

            ;;

            5)

                sql_favorites

            ;;

            6)

                sql_export_csv

            ;;

            7)

                sql_show_tables

            ;;

            8)

                sql_describe_table

            ;;

            9)

                sql_count_rows

            ;;

            0)

                return

            ;;

        esac

    done

}

############################################################
# CONSOLE MYSQL
############################################################

sql_console() {

    clear

    db_connect

}

############################################################
# EXECUTER UNE REQUETE
############################################################

sql_query() {

    QUERY=$(input_box \
        "Requête SQL" \
        "Saisissez la requête :" \
        "")

    [[ $? != 0 ]] && return

    RESULT=$(db_query \
        -t \
        -e "$QUERY")

    echo "$QUERY" >> "$DATA_DIR/sql_history.log"

    whiptail \
        --title "Résultat" \
        --scrolltext \
        --msgbox "$RESULT" \
        30 100

}

############################################################
# EXECUTER UN FICHIER SQL
############################################################

sql_file() {

    FILE=$(input_box \
        "Script SQL" \
        "Chemin du fichier :" \
        "")

    [[ $? != 0 ]] && return

    [[ ! -f "$FILE" ]] && {

        error "Fichier introuvable."

        return

    }

    mysql \
        -h "$HOST" \
        -P "$PORT" \
        -u "$USER" \
        -p"$PASSWORD" \
        < "$FILE"

    if [[ $? -eq 0 ]]
    then

        log_info "Script exécuté : $FILE"

        info "Script exécuté."

    else

        error "Erreur pendant l'exécution."

    fi

}
############################################################
# HISTORIQUE SQL
############################################################

sql_history() {

    create_directory "$DATA_DIR"

    touch "$DATA_DIR/sql_history.log"

    whiptail \
        --title "Historique SQL" \
        --scrolltext \
        --textbox "$DATA_DIR/sql_history.log" \
        30 100

}

############################################################
# FAVORIS SQL
############################################################

sql_favorites() {

    create_directory "$DATA_DIR"

    touch "$DATA_DIR/sql_favorites.sql"

    ACTION=$(
    whiptail \
        --title "Favoris SQL" \
        --menu "Choisissez une action" \
        18 70 6 \
        "1" "Afficher" \
        "2" "Ajouter une requête" \
        "3" "Exécuter les favoris" \
        "0" "Retour" \
        3>&1 1>&2 2>&3
    )

    [[ $? != 0 ]] && return

    case "$ACTION" in

        1)

            whiptail \
                --title "Favoris SQL" \
                --scrolltext \
                --textbox "$DATA_DIR/sql_favorites.sql" \
                30 100

        ;;

        2)

            QUERY=$(input_box \
                "Favori SQL" \
                "Requête :" \
                "")

            [[ $? != 0 ]] && return

            echo "$QUERY;" >> "$DATA_DIR/sql_favorites.sql"

            info "Requête ajoutée."

        ;;

        3)

            mysql \
                -h "$HOST" \
                -P "$PORT" \
                -u "$USER" \
                -p"$PASSWORD" \
                < "$DATA_DIR/sql_favorites.sql"

            info "Favoris exécutés."

        ;;

    esac

}

############################################################
# AFFICHER LES TABLES
############################################################

sql_show_tables() {

    DATABASE=$(select_database)

    [[ $? != 0 ]] && return

    RESULT=$(db_query \
        "$DATABASE" \
        -N -B \
        -e "SHOW TABLES;")

    [[ -z "$RESULT" ]] && RESULT="Aucune table."

    whiptail \
        --title "Tables : $DATABASE" \
        --scrolltext \
        --msgbox "$RESULT" \
        30 80

}

############################################################
# DECRIRE UNE TABLE
############################################################

sql_describe_table() {

    DATABASE=$(select_database)

    [[ $? != 0 ]] && return

    TABLE=$(input_box \
        "Description" \
        "Nom de la table :" \
        "")

    [[ $? != 0 ]] && return

    RESULT=$(db_query \
        "$DATABASE" \
        -t \
        -e "DESCRIBE \`$TABLE\`;")

    whiptail \
        --title "$TABLE" \
        --scrolltext \
        --msgbox "$RESULT" \
        30 100

}
############################################################
# COMPTER LES LIGNES
############################################################

sql_count_rows() {

    DATABASE=$(select_database)

    [[ $? != 0 ]] && return

    TABLE=$(input_box \
        "Compter les lignes" \
        "Nom de la table :" \
        "")

    [[ $? != 0 ]] && return

    RESULT=$(db_scalar "

        SELECT COUNT(*)

        FROM \`$DATABASE\`.\`$TABLE\`;

    ")

    info "

Table :

$TABLE

Nombre de lignes :

$RESULT

"

}

############################################################
# EXPORT CSV
############################################################

sql_export_csv() {

    DATABASE=$(select_database)

    [[ $? != 0 ]] && return

    QUERY=$(input_box \
        "Export CSV" \
        "Requête SQL :" \
        "SELECT * FROM ")

    [[ $? != 0 ]] && return

    create_directory "$EXPORT_DIR"

    FILE="$EXPORT_DIR/export_$(timestamp).csv"

    mysql \
        -h "$HOST" \
        -P "$PORT" \
        -u "$USER" \
        -p"$PASSWORD" \
        "$DATABASE" \
        --batch \
        --raw \
        -e "$QUERY" \
        | sed 's/\t/;/g' \
        > "$FILE"

    if [[ $? -eq 0 ]]
    then

        log_info "Export CSV : $FILE"

        info "

Export terminé.

$FILE

"

    else

        error "Erreur pendant l'export."

    fi

}

############################################################
# IMPORT CSV
############################################################

sql_import_csv() {

    FILE=$(input_box \
        "Import CSV" \
        "Chemin du fichier :" \
        "")

    [[ $? != 0 ]] && return

    [[ ! -f "$FILE" ]] && {

        error "Fichier introuvable."

        return

    }

    DATABASE=$(select_database)

    [[ $? != 0 ]] && return

    TABLE=$(input_box \
        "Table" \
        "Nom de la table :" \
        "")

    [[ $? != 0 ]] && return

    mysql \
        -h "$HOST" \
        -P "$PORT" \
        -u "$USER" \
        -p"$PASSWORD" \
        "$DATABASE" \
        -e "

        LOAD DATA LOCAL INFILE '$FILE'

        INTO TABLE \`$TABLE\`

        FIELDS TERMINATED BY ';'

        OPTIONALLY ENCLOSED BY '\"'

        LINES TERMINATED BY '\n'

        IGNORE 1 ROWS;

        "

    if [[ $? -eq 0 ]]
    then

        log_info "Import CSV : $FILE"

        info "Import terminé."

    else

        error "Erreur pendant l'import."

    fi

}

############################################################
# VIDER L'HISTORIQUE SQL
############################################################

sql_clear_history() {

    confirm "Vider l'historique SQL ?"

    [[ $? != 0 ]] && return

    > "$DATA_DIR/sql_history.log"

    log_info "Historique SQL vidé."

    info "Historique vidé."

}
############################################################
# STATISTIQUES SQL
############################################################

sql_statistics() {

    create_directory "$DATA_DIR"

    HISTORY="$DATA_DIR/sql_history.log"

    TOTAL=0

    if [[ -f "$HISTORY" ]]
    then

        TOTAL=$(wc -l < "$HISTORY")

    fi

    FAVORITES=0

    if [[ -f "$DATA_DIR/sql_favorites.sql" ]]
    then

        FAVORITES=$(grep -c ";" "$DATA_DIR/sql_favorites.sql")
    fi

    info "

Historique :

$TOTAL requêtes


Favoris :

$FAVORITES requêtes

"

}

############################################################
# DERNIERES REQUETES
############################################################

sql_last_queries() {

    create_directory "$DATA_DIR"

    HISTORY="$DATA_DIR/sql_history.log"

    touch "$HISTORY"

    RESULT=$(tail -20 "$HISTORY")

    [[ -z "$RESULT" ]] && RESULT="Aucune requête."

    whiptail \
        --title "20 dernières requêtes" \
        --scrolltext \
        --msgbox "$RESULT" \
        30 100

}

############################################################
# SAUVEGARDER LES FAVORIS
############################################################

backup_sql_favorites() {

    create_directory "$BACKUP_DIR"

    FILE="$BACKUP_DIR/sql_favorites_$(timestamp).sql"

    cp \
        "$DATA_DIR/sql_favorites.sql" \
        "$FILE"

    log_info "Favoris SQL sauvegardés."

    info "

Favoris sauvegardés.

$FILE

"

}

############################################################
# RESTAURER LES FAVORIS
############################################################

restore_sql_favorites() {

    FILE=$(input_box \
        "Favoris SQL" \
        "Chemin du fichier :" \
        "")

    [[ $? != 0 ]] && return

    [[ ! -f "$FILE" ]] && {

        error "Fichier introuvable."

        return

    }

    cp \
        "$FILE" \
        "$DATA_DIR/sql_favorites.sql"

    log_info "Favoris SQL restaurés."

    info "Favoris restaurés."

}

############################################################
# INITIALISATION
############################################################

init_sql() {

    create_directory "$DATA_DIR"

    touch "$DATA_DIR/sql_history.log"

    touch "$DATA_DIR/sql_favorites.sql"

}

############################################################
# FIN
############################################################
