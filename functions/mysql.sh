#!/bin/bash
#
# ============================================================
# MariaDB Manager
# mysql.sh
# Fonctions MariaDB
# ============================================================

############################################################
# CONNEXION
############################################################

db_connect() {

    mysql \
        -h "$HOST" \
        -P "$PORT" \
        -u "$USER" \
        -p"$PASSWORD"

}

############################################################
# EXECUTER UNE REQUETE
############################################################

db_execute() {

    local sql="$1"

    mysql \
        -h "$HOST" \
        -P "$PORT" \
        -u "$USER" \
        -p"$PASSWORD" \
        -e "$sql"

}

############################################################
# REQUETE
############################################################

db_query() {

    mysql \
        -h "$HOST" \
        -P "$PORT" \
        -u "$USER" \
        -p"$PASSWORD" \
        "$@"

}

############################################################
# UNE VALEUR
############################################################

db_scalar() {

    local sql="$1"

    mysql \
        -N \
        -B \
        -h "$HOST" \
        -P "$PORT" \
        -u "$USER" \
        -p"$PASSWORD" \
        -e "$sql"

}

############################################################
# EXPORT SQL
############################################################

db_export() {

    local database="$1"
    local file="$2"

    mysqldump \
        -h "$HOST" \
        -P "$PORT" \
        -u "$USER" \
        -p"$PASSWORD" \
        "$database" \
        > "$file"

}

############################################################
# EXPORT GZIP
############################################################

db_export_gzip() {

    local database="$1"
    local file="$2"

    mysqldump \
        -h "$HOST" \
        -P "$PORT" \
        -u "$USER" \
        -p"$PASSWORD" \
        "$database" \
        | gzip \
        > "$file"

}

############################################################
# IMPORT SQL
############################################################

db_import() {

    local database="$1"
    local file="$2"

    mysql \
        -h "$HOST" \
        -P "$PORT" \
        -u "$USER" \
        -p"$PASSWORD" \
        "$database" \
        < "$file"

}

############################################################
# TEST CONNEXION
############################################################

test_connection() {

    mysql \
        -h "$HOST" \
        -P "$PORT" \
        -u "$USER" \
        -p"$PASSWORD" \
        -e "SELECT VERSION();" \
        >/dev/null 2>&1

}
############################################################
# VERIFIER SI UNE BASE EXISTE
############################################################

database_exists() {

    local database="$1"

    local total

    total=$(db_scalar "

        SELECT COUNT(*)

        FROM information_schema.schemata

        WHERE schema_name='$database';

    ")

    [[ "$total" -gt 0 ]]

}

############################################################
# VERSION MARIADB
############################################################

database_version() {

    db_scalar "

        SELECT VERSION();

    "

}

############################################################
# LISTE DES BASES
############################################################

list_databases_mysql() {

    db_query \
        -N -B \
        -e "

        SHOW DATABASES;

        "

}

############################################################
# NOMBRE DE CONNEXIONS
############################################################

database_connections() {

    db_scalar "

        SHOW STATUS
        LIKE 'Threads_connected';

    " | awk '{print $2}'

}

############################################################
# SERVEUR EN LECTURE SEULE
############################################################

is_read_only() {

    local value

    value=$(db_scalar "

        SELECT @@global.read_only;

    ")

    [[ "$value" == "1" ]]

}

############################################################
# PING
############################################################

database_ping() {

    mysqladmin \
        -h "$HOST" \
        -P "$PORT" \
        -u "$USER" \
        -p"$PASSWORD" \
        ping \
        >/dev/null 2>&1

}

############################################################
# RECHARGER LES PRIVILEGES
############################################################

reload_privileges() {

    db_execute "

        FLUSH PRIVILEGES;

    "

}

############################################################
# FERMER LES CONNEXIONS
############################################################

kill_sleeping_connections() {

    CONNECTIONS=$(db_query \
        -N -B \
        -e "

        SELECT ID

        FROM information_schema.processlist

        WHERE COMMAND='Sleep';

        ")

    while IFS= read -r ID
    do

        [[ -z "$ID" ]] && continue

        db_execute "

            KILL $ID;

        "

    done <<< "$CONNECTIONS"

}

############################################################
# TAILLE D'UNE BASE
############################################################

database_size_mysql() {

    local database="$1"

    db_scalar "

    SELECT

        ROUND(
            SUM(data_length+index_length)/1024/1024,
            2
        )

    FROM

        information_schema.tables

    WHERE

        table_schema='$database';

    "

}

############################################################
# TEST SERVEUR
############################################################

check_server() {

    if database_ping
    then

        return 0

    fi

    return 1

}

############################################################
# FIN
############################################################
