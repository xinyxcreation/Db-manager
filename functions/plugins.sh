#!/bin/bash
#
# ============================================================
# MariaDB Manager
# plugins.sh
# Gestion des plugins
# ============================================================

PLUGIN_DIR="$SCRIPT_DIR/plugins"

############################################################
# MENU
############################################################

plugins_menu() {

    while true
    do

        CHOICE=$(
        whiptail \
            --title "Plugins" \
            --menu "Choisissez une action" \
            22 80 12 \
            "1" "Lister les plugins" \
            "2" "Installer un plugin" \
            "3" "Désinstaller un plugin" \
            "4" "Activer un plugin" \
            "5" "Désactiver un plugin" \
            "6" "Informations" \
            "0" "Retour" \
            3>&1 1>&2 2>&3
        )

        [[ $? != 0 ]] && return

        case "$CHOICE" in

            1)

                plugins_list

            ;;

            2)

                plugins_install

            ;;

            3)

                plugins_remove

            ;;

            4)

                plugins_enable

            ;;

            5)

                plugins_disable

            ;;

            6)

                plugins_info

            ;;

            0)

                return

            ;;

        esac

    done

}

############################################################
# LISTER
############################################################

plugins_list() {

    create_directory "$PLUGIN_DIR"

    RESULT=$(find "$PLUGIN_DIR" \
        -maxdepth 1 \
        -mindepth 1 \
        -type d \
        -printf "%f\n" \
        | sort)

    [[ -z "$RESULT" ]] && RESULT="Aucun plugin."

    whiptail \
        --title "Plugins installés" \
        --scrolltext \
        --msgbox "$RESULT" \
        25 80

}

############################################################
# INSTALLER
############################################################

plugins_install() {

    FILE=$(input_box \
        "Installer un plugin" \
        "Chemin du fichier (.tar.gz) :" \
        "")

    [[ $? != 0 ]] && return

    [[ ! -f "$FILE" ]] && {

        error "Fichier introuvable."

        return

    }

    create_directory "$PLUGIN_DIR"

    tar -xzf "$FILE" -C "$PLUGIN_DIR"

    log_info "Plugin installé : $FILE"

    info "

Plugin installé.

"

}
############################################################
# DESINSTALLER
############################################################

plugins_remove() {

    PLUGIN=$(input_box \
        "Désinstaller un plugin" \
        "Nom du plugin :" \
        "")

    [[ $? != 0 ]] && return

    if [[ ! -d "$PLUGIN_DIR/$PLUGIN" ]]
    then

        error "Plugin introuvable."

        return

    fi

    confirm "

Supprimer le plugin :

$PLUGIN ?

"

    [[ $? != 0 ]] && return

    rm -rf "$PLUGIN_DIR/$PLUGIN"

    log_warning "Plugin supprimé : $PLUGIN"

    info "

Plugin supprimé.

"

}

############################################################
# ACTIVER
############################################################

plugins_enable() {

    PLUGIN=$(input_box \
        "Activer un plugin" \
        "Nom du plugin :" \
        "")

    [[ $? != 0 ]] && return

    if [[ ! -d "$PLUGIN_DIR/$PLUGIN" ]]
    then

        error "Plugin introuvable."

        return

    fi

    touch "$PLUGIN_DIR/$PLUGIN/.enabled"

    log_info "Plugin activé : $PLUGIN"

    info "

Plugin activé.

"

}

############################################################
# DESACTIVER
############################################################

plugins_disable() {

    PLUGIN=$(input_box \
        "Désactiver un plugin" \
        "Nom du plugin :" \
        "")

    [[ $? != 0 ]] && return

    if [[ ! -d "$PLUGIN_DIR/$PLUGIN" ]]
    then

        error "Plugin introuvable."

        return

    fi

    rm -f "$PLUGIN_DIR/$PLUGIN/.enabled"

    log_info "Plugin désactivé : $PLUGIN"

    info "

Plugin désactivé.

"

}

############################################################
# INFORMATIONS
############################################################

plugins_info() {

    PLUGIN=$(input_box \
        "Informations" \
        "Nom du plugin :" \
        "")

    [[ $? != 0 ]] && return

    if [[ ! -d "$PLUGIN_DIR/$PLUGIN" ]]
    then

        error "Plugin introuvable."

        return

    fi

    INFO_FILE="$PLUGIN_DIR/$PLUGIN/plugin.conf"

    if [[ -f "$INFO_FILE" ]]
    then

        whiptail \
            --title "Plugin : $PLUGIN" \
            --scrolltext \
            --textbox "$INFO_FILE" \
            30 100
    else

        info "

Aucune information disponible.

"

    fi

}

############################################################
# INITIALISATION
############################################################

plugins_init() {

    create_directory "$PLUGIN_DIR"

}

############################################################
# FIN
############################################################
