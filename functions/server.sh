#!/bin/bash
#
# ============================================================
# MariaDB Manager
# server.sh
# Administration du serveur MariaDB
# ============================================================

############################################################
# MENU
############################################################

server_menu() {

    ssh_open_tunnel || return

    while true
    do

        CHOICE=$(
        whiptail \
            --title "Serveur MariaDB" \
            --menu "Choisissez une action" \
            22 80 12 \
            "1" "Etat du serveur" \
            "2" "Version MariaDB" \
            "3" "Connexions actives" \
            "4" "Variables serveur" \
            "5" "Processus MariaDB" \
            "6" "Recharger les privilèges" \
            "7" "Fermer les connexions inactives" \
            "8" "Mode lecture seule" \
            "9" "Ping serveur" \
            "0" "Retour" \
            3>&1 1>&2 2>&3
        )

        [[ $? != 0 ]] && return

        case "$CHOICE" in

            1)

                server_status

            ;;

            2)

                server_version

            ;;

            3)

                server_connections

            ;;

            4)

                server_variables

            ;;

            5)

                server_processlist

            ;;

            6)

                server_reload_privileges

            ;;

            7)

                server_kill_sleep

            ;;

            8)

                server_read_only

            ;;

            9)

                server_ping

            ;;

            0)

                return

            ;;

        esac

    done

}

############################################################
# ETAT
############################################################

server_status() {

    if check_server
    then

        info "

Le serveur MariaDB est accessible.

"

    else

        error "

Le serveur MariaDB est inaccessible.

"

    fi

}

############################################################
# VERSION
############################################################

server_version() {

    VERSION=$(database_version)

    info "

Version :

$VERSION

"

}
############################################################
# CONNEXIONS ACTIVES
############################################################

server_connections() {

    CONNECTIONS=$(database_connections)

    info "

Connexions actives :

$CONNECTIONS

"

}

############################################################
# VARIABLES SERVEUR
############################################################

server_variables() {

    RESULT=$(db_query \
        -e "

        SHOW VARIABLES;

        ")

    whiptail \
        --title "Variables MariaDB" \
        --scrolltext \
        --msgbox "$RESULT" \
        30 100

}

############################################################
# PROCESSLIST
############################################################

server_processlist() {

    RESULT=$(db_query \
        -e "

        SHOW FULL PROCESSLIST;

        ")

    whiptail \
        --title "Processus MariaDB" \
        --scrolltext \
        --msgbox "$RESULT" \
        30 100

}

############################################################
# RECHARGER LES PRIVILEGES
############################################################

server_reload_privileges() {

    reload_privileges

    info "

Les privilèges ont été rechargés.

"

    log_info "Privilèges MariaDB rechargés."

}

############################################################
# FERMER LES CONNEXIONS INACTIVES
############################################################

server_kill_sleep() {

    confirm "

Fermer toutes les connexions inactives ?

"

    [[ $? != 0 ]] && return

    kill_sleeping_connections

    info "

Connexions inactives fermées.

"

    log_info "Connexions Sleep supprimées."

}
############################################################
# MODE LECTURE SEULE
############################################################

server_read_only() {

    if is_read_only
    then

        info "

Le serveur est actuellement en

MODE LECTURE SEULE.

"

    else

        info "

Le serveur est actuellement en

MODE LECTURE / ÉCRITURE.

"

    fi

}

############################################################
# PING SERVEUR
############################################################

server_ping() {

    if database_ping
    then

        info "

Le serveur répond correctement.

"

    else

        error "

Le serveur ne répond pas.

"

    fi

}

############################################################
# TEMPS DE FONCTIONNEMENT
############################################################

server_uptime() {

    RESULT=$(db_scalar "

        SHOW STATUS

        LIKE 'Uptime';

    " | awk '{print $2}')

    info "

Temps de fonctionnement :

$RESULT secondes

"

}

############################################################
# STATISTIQUES
############################################################

server_statistics() {

    RESULT=$(db_query \
        -e "

        SHOW GLOBAL STATUS;

        ")

    whiptail \
        --title "Statistiques MariaDB" \
        --scrolltext \
        --msgbox "$RESULT" \
        30 100

}

############################################################
# JEU DE CARACTERES
############################################################

server_charset() {

    RESULT=$(db_query \
        -e "

        SHOW CHARACTER SET;

        ")

    whiptail \
        --title "Jeux de caractères" \
        --scrolltext \
        --msgbox "$RESULT" \
        30 100

}

############################################################
# MOTEURS DE STOCKAGE
############################################################

server_engines() {

    RESULT=$(db_query \
        -e "

        SHOW ENGINES;

        ")

    whiptail \
        --title "Moteurs MariaDB" \
        --scrolltext \
        --msgbox "$RESULT" \
        30 100

}

############################################################
# PLUGINS MARIADB
############################################################

server_plugins() {

    RESULT=$(db_query \
        -e "

        SHOW PLUGINS;

        ")

    whiptail \
        --title "Plugins MariaDB" \
        --scrolltext \
        --msgbox "$RESULT" \
        30 100

}

############################################################
# INFORMATIONS SERVEUR
############################################################

server_information() {

    RESULT=$(db_query \
        -e "

        SELECT
            @@hostname AS Hostname,
            @@version AS Version,
            @@version_comment AS Distribution,
            @@port AS Port,
            @@socket AS Socket;

        ")

    whiptail \
        --title "Informations serveur" \
        --scrolltext \
        --msgbox "$RESULT" \
        20 100

}

############################################################
# FIN
############################################################
