#!/bin/bash
#
# ============================================================
# MariaDB Manager
# users.sh
# Interface de gestion des utilisateurs
# ============================================================

############################################################
# MENU
############################################################

users_menu() {

    ssh_open_tunnel || return

    while true
    do

        CHOICE=$(
        whiptail \
            --title "Gestion des utilisateurs MariaDB" \
            --menu "Choisissez une action" \
            22 80 12 \
            "1" "Créer un utilisateur" \
            "2" "Supprimer un utilisateur" \
            "3" "Changer le mot de passe" \
            "4" "Afficher les privilèges" \
            "5" "Lister les utilisateurs" \
            "6" "Accorder les droits sur une base" \
            "7" "Révoquer les droits d'une base" \
            "8" "Renommer un utilisateur" \
            "9" "Accorder les droits administrateur" \
            "0" "Retour" \
            3>&1 1>&2 2>&3
        )

        [[ $? != 0 ]] && return

        case "$CHOICE" in

            1)

                users_create_menu

            ;;

            2)

                users_delete_menu

            ;;

            3)

                users_change_password_menu

            ;;

            4)

                users_show_grants_menu

            ;;

            5)

                users_list_menu

            ;;

            6)

                users_grant_menu

            ;;

            7)

                users_revoke_menu

            ;;

            8)

                users_rename_menu

            ;;

            9)

                users_admin_menu

            ;;

            0)

                return

            ;;

        esac

    done

}

############################################################
# CREER
############################################################

users_create_menu() {

    USERNAME=$(input_box \
        "Nouvel utilisateur" \
        "Nom :" \
        "")

    [[ $? != 0 ]] && return

    if ! validate_username "$USERNAME"
    then
        error "Nom invalide."
        return
    fi

    choose_password || return

    create_db_user \
        "$USERNAME" \
        "$PASSWORD"

    info "Utilisateur créé."

}

############################################################
# SUPPRIMER
############################################################

users_delete_menu() {

    USERNAME=$(input_box \
        "Supprimer" \
        "Utilisateur :" \
        "")

    [[ $? != 0 ]] && return

    confirm "Supprimer '$USERNAME' ?"

    [[ $? != 0 ]] && return

    delete_db_user "$USERNAME"

    info "Utilisateur supprimé."

}

############################################################
# CHANGER MOT DE PASSE
############################################################

users_change_password_menu() {

    USERNAME=$(input_box \
        "Mot de passe" \
        "Utilisateur :" \
        "")

    [[ $? != 0 ]] && return

    choose_password || return

    change_db_password \
        "$USERNAME" \
        "$PASSWORD"

    info "Mot de passe modifié."

}
############################################################
# AFFICHER LES PRIVILEGES
############################################################

users_show_grants_menu() {

    USERNAME=$(input_box \
        "Privilèges" \
        "Utilisateur :" \
        "")

    [[ $? != 0 ]] && return

    GRANTS=$(show_user_grants "$USERNAME")

    whiptail \
        --title "Privilèges de $USERNAME" \
        --scrolltext \
        --msgbox "$GRANTS" \
        25 90

}

############################################################
# LISTER LES UTILISATEURS
############################################################

users_list_menu() {

    USERS=$(list_users)

    if [[ -z "$USERS" ]]
    then
        USERS="Aucun utilisateur."
    fi

    whiptail \
        --title "Utilisateurs MariaDB" \
        --scrolltext \
        --msgbox "$USERS" \
        25 70

}

############################################################
# ACCORDER LES DROITS
############################################################

users_grant_menu() {

    USERNAME=$(input_box \
        "Utilisateur" \
        "Nom :" \
        "")

    [[ $? != 0 ]] && return

    DATABASE=$(input_box \
        "Base" \
        "Nom de la base :" \
        "")

    [[ $? != 0 ]] && return

    grant_database_permissions \
        "$DATABASE" \
        "$USERNAME"

    info "Permissions accordées."

}

############################################################
# REVOQUER LES DROITS
############################################################

users_revoke_menu() {

    USERNAME=$(input_box \
        "Utilisateur" \
        "Nom :" \
        "")

    [[ $? != 0 ]] && return

    DATABASE=$(input_box \
        "Base" \
        "Nom de la base :" \
        "")

    [[ $? != 0 ]] && return

    confirm "Révoquer les droits de '$USERNAME' sur '$DATABASE' ?"

    [[ $? != 0 ]] && return

    revoke_database_permissions \
        "$DATABASE" \
        "$USERNAME"

    info "Permissions révoquées."

}

############################################################
# RENOMMER UN UTILISATEUR
############################################################

users_rename_menu() {

    OLD_USERNAME=$(input_box \
        "Utilisateur" \
        "Nom actuel :" \
        "")

    [[ $? != 0 ]] && return

    NEW_USERNAME=$(input_box \
        "Utilisateur" \
        "Nouveau nom :" \
        "")

    [[ $? != 0 ]] && return

    if ! validate_username "$NEW_USERNAME"
    then
        error "Nom invalide."
        return
    fi

    rename_db_user \
        "$OLD_USERNAME" \
        "$NEW_USERNAME"

    info "Utilisateur renommé."

}

############################################################
# ACCORDER LES DROITS ADMINISTRATEUR
############################################################

users_admin_menu() {

    USERNAME=$(input_box \
        "Administrateur" \
        "Utilisateur :" \
        "")

    [[ $? != 0 ]] && return

    confirm "Accorder tous les privilèges à '$USERNAME' ?"

    [[ $? != 0 ]] && return

    grant_admin_permissions "$USERNAME"

    info "Privilèges administrateur accordés."

}

############################################################
# FIN
############################################################
