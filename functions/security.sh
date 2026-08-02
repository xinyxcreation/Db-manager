#!/bin/bash
#
# ============================================================
# MariaDB Manager
# security.sh
# Gestion des utilisateurs MariaDB
# ============================================================

############################################################
# CREER UN UTILISATEUR
############################################################

create_db_user() {

    local username="$1"
    local password="$2"

    if user_exists "$username"
    then
        error "L'utilisateur existe déjà."
        return 1
    fi

    db_execute "
        CREATE USER '$username'@'localhost'
        IDENTIFIED BY '$password';
    "

    if [[ $? -ne 0 ]]
    then
        log_error "Impossible de créer $username"
        return 1
    fi

    log_info "Utilisateur créé : $username"

}

############################################################
# SUPPRIMER UN UTILISATEUR
############################################################

delete_db_user() {

    local username="$1"

    if ! user_exists "$username"
    then
        error "Utilisateur introuvable."
        return 1
    fi

    db_execute "
        DROP USER '$username'@'localhost';
    "

    log_warning "Utilisateur supprimé : $username"

}

############################################################
# EXISTE ?
############################################################

user_exists() {

    local username="$1"

    local total

    total=$(db_scalar "

        SELECT COUNT(*)

        FROM mysql.user

        WHERE User='$username';

    ")

    [[ "$total" -gt 0 ]]

}

############################################################
# CHANGER MOT DE PASSE
############################################################

change_db_password() {

    local username="$1"
    local password="$2"

    db_execute "

        ALTER USER

        '$username'@'localhost'

        IDENTIFIED BY '$password';

    "

    log_info "Mot de passe modifié : $username"

}

############################################################
# AFFICHER LES UTILISATEURS
############################################################

list_users() {

    db_query \
        -N -B \
        -e "

        SELECT

            User

        FROM

            mysql.user

        ORDER BY

            User;

        "

}

############################################################
# AFFICHER LES PRIVILEGES
############################################################

show_user_grants() {

    local username="$1"

    db_query \
        -e "

        SHOW GRANTS

        FOR '$username'@'localhost';

        "

}
############################################################
# DROITS STANDARD APPLICATION
############################################################

grant_database_permissions() {

    local database="$1"
    local username="$2"

    db_execute "

        GRANT

            SELECT,
            INSERT,
            UPDATE,
            DELETE

        ON \`$database\`.*

        TO '$username'@'localhost';

    "

    db_execute "FLUSH PRIVILEGES;"

    log_info "Permissions accordées à $username sur $database"

}

############################################################
# REVOQUER TOUS LES DROITS
############################################################

revoke_database_permissions() {

    local database="$1"
    local username="$2"

    db_execute "

        REVOKE ALL PRIVILEGES

        ON \`$database\`.*

        FROM '$username'@'localhost';

    "

    db_execute "FLUSH PRIVILEGES;"

    log_warning "Permissions révoquées pour $username"

}

############################################################
# DROITS ADMINISTRATEUR
############################################################

grant_admin_permissions() {

    local username="$1"

    db_execute "

        GRANT ALL PRIVILEGES

        ON *.*

        TO '$username'@'localhost'

        WITH GRANT OPTION;

    "

    db_execute "FLUSH PRIVILEGES;"

    log_info "Droits administrateur accordés à $username"

}

############################################################
# RENOMMER UN UTILISATEUR
############################################################

rename_db_user() {

    local old_username="$1"
    local new_username="$2"

    if ! user_exists "$old_username"
    then
        error "Utilisateur introuvable."
        return 1
    fi

    if user_exists "$new_username"
    then
        error "Le nouvel utilisateur existe déjà."
        return 1
    fi

    db_execute "

        RENAME USER

        '$old_username'@'localhost'

        TO

        '$new_username'@'localhost';

    "

    log_info "Utilisateur renommé : $old_username -> $new_username"

}

############################################################
# FIN
############################################################
