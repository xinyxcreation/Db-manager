#!/bin/bash
#
# ============================================================
# MariaDB Manager
# security.sh
# Gestion des utilisateurs MariaDB
# ============================================================
echo "security.sh chargé"
############################################################
# HOTE UTILISATEUR
############################################################

db_user_host() {

    if [[ "$SSH_ENABLED" == "true" ]]
    then
        echo "%"
    else
        echo "localhost"
    fi

}

############################################################
# CREER UN UTILISATEUR
############################################################

create_db_user() {
set -x
    echo "create_db_user appelée"
    local username="$1"
    local password="$2"
    local host

    host=$(db_user_host)

    info "

USER=$USER

HOST=$host

USERNAME=$username

PASSWORD=$password

"

    db_execute "

        CREATE USER

        '$username'@'$host'

        IDENTIFIED BY '$password';

    "
set +x
}

############################################################
# SUPPRIMER UN UTILISATEUR
############################################################

delete_db_user() {

    local username="$1"
    local host

    host=$(db_user_host)

    if ! user_exists "$username"
    then
        error "Utilisateur introuvable."
        return 1
    fi

    db_execute "

        DROP USER

        '$username'@'$host';

    " || return 1

    log_warning "Utilisateur supprimé : $username"

}

############################################################
# EXISTE ?
############################################################

user_exists() {

    local username="$1"
    local total
    local host

    host=$(db_user_host)

    total=$(db_scalar "

        SELECT COUNT(*)

        FROM mysql.user

        WHERE User='$username'
        AND Host='$host';
    ")

    [[ "$total" -gt 0 ]]

}

############################################################
# CHANGER MOT DE PASSE
############################################################

change_db_password() {

    local username="$1"
    local password="$2"
    local host

    host=$(db_user_host)

    db_execute "

        ALTER USER

        '$username'@'$host'

        IDENTIFIED BY '$password';

    " || return 1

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
    local host

    host=$(db_user_host)

    db_query \
        -e "

        SHOW GRANTS

        FOR '$username'@'$host';

        "

}
############################################################
# DROITS STANDARD APPLICATION
############################################################

grant_database_permissions() {

    local database="$1"
    local username="$2"
    local host

    host=$(db_user_host)

    db_execute "

        GRANT

        SELECT,
        INSERT,
        UPDATE,
        DELETE,

        ON \`$database\`.*

        TO '$username'@'$host';

    "

        db_execute "FLUSH PRIVILEGES;" || return 1

        log_info "Permissions accordées à $username sur $database"

        return 0

}

############################################################
# REVOQUER TOUS LES DROITS
############################################################

revoke_database_permissions() {

    local database="$1"
    local username="$2"
    local host

    host=$(db_user_host)

    db_execute "

    REVOKE ALL PRIVILEGES

    ON \`$database\`.*

    FROM '$username'@'$host';

    " || return 1

    db_execute "FLUSH PRIVILEGES;" || return 1

    log_warning "Permissions révoquées pour $username"

    return 0

}

############################################################
# DROITS ADMINISTRATEUR
############################################################

grant_admin_permissions() {

    local username="$1"
    local host

    host=$(db_user_host)

    db_execute "

        GRANT ALL PRIVILEGES

        ON *.*

        TO '$username'@'$host'

        WITH GRANT OPTION;

    " || return 1

    db_execute "FLUSH PRIVILEGES;" || return 1

    log_info "Droits administrateur accordés à $username"

    return 0

}

############################################################
# RENOMMER UN UTILISATEUR
############################################################

rename_db_user() {

    local old_username="$1"
    local new_username="$2"
    local host

    host=$(db_user_host)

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

    '$old_username'@'$host'

    TO

    '$new_username'@'$host';

    " || return 1

    log_info "Utilisateur renommé : $old_username -> $new_username"

    return 0

}
############################################################
# ADMIN EXISTE ?
############################################################

manager_user_exists() {

    user_exists "admin"

}
############################################################
# CREER LE COMPTE MANAGER
############################################################

create_manager_user() {

    local password="$1"
    local host

    host=$(db_user_host)

    db_execute "

        CREATE USER

        'admin'@'$host'

        IDENTIFIED BY '$password';

    " || return 1
    log_info "Compte manager créé : admin@$host"

    return 0
}
############################################################
# DROITS COMPLETS DU MANAGER
############################################################

grant_manager_permissions() {

    local host

    host=$(db_user_host)

    db_execute "

        GRANT ALL PRIVILEGES

        ON *.*

        TO 'admin'@'$host'

        WITH GRANT OPTION;

    " || return 1

    db_execute "

        FLUSH PRIVILEGES;

    " || return 1

    log_info "Permissions manager accordées."

    return 0
}
############################################################
# CHANGER LE MOT DE PASSE MANAGER
############################################################

change_manager_password() {

    local password="$1"
    local host
#
    host=$(db_user_host)

    db_execute "

        ALTER USER

        'admin'@'$host'

        IDENTIFIED BY '$password';

    " || return 1

    log_info "Mot de passe du manager modifié."

    return 0
}

############################################################
# FIN
############################################################
