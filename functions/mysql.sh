#!/bin/bash
#
# ============================================================
# DB Manager
# mysql.sh
# Fonctions Base de données
# ============================================================
############################################################
# CLIENT SQL
############################################################

MYSQL_BIN="mysql"
MYSQLDUMP_BIN="mysqldump"
############################################################
# CONNEXION
############################################################

db_connect() {

    "$MYSQL_BIN" \
        -h127.0.0.1 \
        -P"$SSH_LOCAL_PORT" \
        -u"$USER" \
        -p"$PASSWORD"

}

############################################################
# EXECUTER UNE REQUETE
############################################################

db_execute() {

    local sql="$1"
    local output

    output=$(
        "$MYSQL_BIN" \
            -h127.0.0.1 \
            -P"$SSH_LOCAL_PORT" \
            -u"$USER" \
            -p"$PASSWORD" \
            -e "$sql" 2>&1
    )

    local ret=$?

    if [[ $ret -ne 0 ]]
    then

        info "

    Erreur SQL :

    $output

    "

        return 1

    fi

    return 0

}

############################################################
# REQUETE
############################################################

db_query() {

    local output

    output=$(
        "$MYSQL_BIN" \
            -h127.0.0.1 \
            -P"$SSH_LOCAL_PORT" \
            -u"$USER" \
            -p"$PASSWORD" \
            "$@" \
            2>&1
    )

    local ret=$?

    if [[ $ret -ne 0 ]]
    then

        debug "$output"

        return 1

    fi

    printf "%s" "$output"

    return 0

}

############################################################
# UNE VALEUR
############################################################

db_scalar() {

    local sql="$1"
    local output

    output=$(
        "$MYSQL_BIN" \
            -N \
            -B \
            -h127.0.0.1 \
            -P"$SSH_LOCAL_PORT" \
            -u"$USER" \
            -p"$PASSWORD" \
            -e "$sql" \
            2>&1
    )

    local ret=$?

    if [[ $ret -ne 0 ]]
    then

        debug "$output"
        return 1

    fi

    printf "%s" "$output"

    return 0

}

############################################################
# EXPORT SQL
############################################################

db_export() {

    local database="$1"
    local file="$2"

    "$MYSQLDUMP_BIN" \
        -h127.0.0.1 \
        -P"$SSH_LOCAL_PORT" \
        -u"$USER" \
        -p"$PASSWORD" \
        "$database" \
        > "$file" \
        2> /tmp/mariadb_manager_error.log

    local ret=$?

    if [[ $ret -ne 0 ]]
    then

        debug "$(cat /tmp/mariadb_manager_error.log)"

        rm -f /tmp/mariadb_manager_error.log

        return 1

    fi

    rm -f /tmp/mariadb_manager_error.log

    return 0

}

############################################################
# EXPORT GZIP
############################################################

db_export_gzip() {

    local database="$1"
    local file="$2"

    "$MYSQLDUMP_BIN" \
        -h127.0.0.1 \
        -P"$SSH_LOCAL_PORT" \
        -u"$USER" \
        -p"$PASSWORD" \
        "$database" \
        2> /tmp/mariadb_manager_error.log \
        | gzip \
        > "$file"

    local ret=$?

    if [[ $ret -ne 0 ]]
    then

        debug "$(cat /tmp/mariadb_manager_error.log)"

        rm -f /tmp/mariadb_manager_error.log

        return 1

    fi

    rm -f /tmp/mariadb_manager_error.log

    return 0

}

############################################################
# IMPORT SQL
############################################################

db_import() {

    local database="$1"
    local file="$2"
    local output

    output=$(
        "$MYSQL_BIN" \
            -h127.0.0.1 \
            -P"$SSH_LOCAL_PORT" \
            -u"$USER" \
            -p"$PASSWORD" \
            "$database" \
            < "$file" 2>&1
    )

    local ret=$?

    if [[ $ret -ne 0 ]]
    then

        debug "$output"

        return 1

    fi

    return 0

}
############################################################
# TEST CONNEXION
############################################################

test_connection() {

    local output

    output=$(
        "$MYSQL_BIN" \
            -h127.0.0.1 \
            -P"$SSH_LOCAL_PORT" \
            -u"$USER" \
            -p"$PASSWORD" \
            -e "SELECT VERSION();" \
            2>&1
    )

    local ret=$?

    if [[ $ret -ne 0 ]]
    then

        debug "$output"

        return 1

    fi

    return 0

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
# VERSION SERVEUR SQL
############################################################

server_version() {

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

        " || return 1

    return 0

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

    local output

    output=$(
        mysqladmin \
            -h127.0.0.1 \
            -P"$SSH_LOCAL_PORT" \
            -u"$USER" \
            -p"$PASSWORD" \
            ping \
            2>&1
    )

    local ret=$?

    if [[ $ret -ne 0 ]]
    then

        debug "$output"

        return 1

    fi

    return 0

}

############################################################
# RECHARGER LES PRIVILEGES
############################################################

reload_privileges() {

    db_execute "

        FLUSH PRIVILEGES;

    " || return 1

    return 0

}

############################################################
# FERMER LES CONNEXIONS
############################################################

kill_sleeping_connections() {

    local CONNECTIONS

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

        " || continue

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

    " || return 1

    return 0

}

############################################################
# TEST SERVEUR
############################################################

check_server() {

    database_ping

}
############################################################
# DETECTION DU CLIENT SQL
############################################################

detect_mysql_client() {

    if command -v mariadb >/dev/null 2>&1
    then
        MYSQL_BIN="mariadb"
    else
        MYSQL_BIN="mysql"
    fi

    if command -v mariadb-dump >/dev/null 2>&1
    then
        MYSQLDUMP_BIN="mariadb-dump"
    else
        MYSQLDUMP_BIN="mysqldump"
    fi

}
############################################################
# FIN
############################################################
