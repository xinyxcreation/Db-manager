#!/bin/bash
#
# ============================================================
# MariaDB Manager
# password.sh
# Gestion des mots de passe
# ============================================================

############################################################
# AFFICHER LE MOT DE PASSE
############################################################

show_password() {

    info "

Mot de passe

$PASSWORD

"

}

############################################################
# MASQUER
############################################################

masked_password() {

    local password="$1"

    local len=${#password}

    printf "%${len}s" "" | tr ' ' '*'

}

############################################################
# ENREGISTRER .ENV
############################################################

save_env_password() {

    local file="$1"

    echo "DB_PASSWORD=$PASSWORD" >> "$file"

}

############################################################
# ENREGISTRER JSON
############################################################

save_json_password() {

    local file="$1"

    sed -i \
        "s/\"password\":\"\"/\"password\":\"$PASSWORD\"/" \
        "$file"

}

############################################################
# DEMANDER SI AFFICHER
############################################################

ask_show_password() {

    CHOICE=$(
        whiptail \
            --title "Application créée" \
            --menu "Que souhaitez-vous faire ?" \
            18 70 6 \
            "1" "Afficher le mot de passe" \
            "2" "Retour" \
            3>&1 1>&2 2>&3
    )

    [[ $? != 0 ]] && return

    [[ "$CHOICE" == "1" ]] && show_password

}
############################################################
# CONFIRMER LE MOT DE PASSE
############################################################

confirm_password() {

    local confirm

    confirm=$(password_box \
        "Confirmation" \
        "Confirmez le mot de passe")

    [[ $? != 0 ]] && return 1

    if [[ "$PASSWORD" != "$confirm" ]]
    then

        error "Les mots de passe sont différents."

        return 1

    fi

    return 0

}

############################################################
# CHANGER LE MOT DE PASSE
############################################################

choose_password() {

    OPTION=$(
        whiptail \
            --title "Mot de passe" \
            --menu "Choisissez une option" \
            18 70 5 \
            "1" "Utiliser le mot de passe par défaut (************)" \
            "2" "Générer un mot de passe sécurisé" \
            "3" "Saisir un mot de passe personnalisé" \
            3>&1 1>&2 2>&3
    )

    [[ $? != 0 ]] && return 1

    case "$OPTION" in

        1)
            PASSWORD="$DEFAULT_PASSWORD"
        ;;

        2)
            PASSWORD=$(generate_password 32)
        ;;

        3)
            PASSWORD=$(password_box \
                "Mot de passe" \
                "Saisissez le mot de passe")

            [[ $? != 0 ]] && return 1
        ;;

    esac

    export PASSWORD

    return 0

}

############################################################
# ENREGISTRER LES INFORMATIONS
############################################################

save_application_files() {

    create_directory "$CONFIG_DIR"

    ########################################################
    # .env
    ########################################################

    cat > "$CONFIG_DIR/${APP_NAME}.env" <<EOF
APP_NAME=$APP_NAME

DB_HOST=$HOST
DB_PORT=$PORT

DB_NAME=$DB_NAME
DB_USER=$DB_USER
DB_PASSWORD=$PASSWORD
EOF

    ########################################################
    # json
    ########################################################

    cat > "$CONFIG_DIR/${APP_NAME}.json" <<EOF
{
    "application":"$APP_NAME",
    "database":{
        "host":"$HOST",
        "port":$PORT,
        "name":"$DB_NAME",
        "user":"$DB_USER",
        "password":"$PASSWORD"
    }
}
EOF

    log_info "Configuration enregistrée."

}

############################################################
# RECAPITULATIF
############################################################

password_summary() {

    ACTION=$(
        whiptail \
            --title "Application créée" \
            --menu "Que souhaitez-vous faire ?" \
            18 70 6 \
            "1" "Afficher le mot de passe" \
            "2" "Enregistrer les informations" \
            "3" "Afficher + Enregistrer" \
            "4" "Retour" \
            3>&1 1>&2 2>&3
    )

    [[ $? != 0 ]] && return

    case "$ACTION" in

        1)

            show_password

        ;;

        2)

            save_application_files

            info "Configuration enregistrée."

        ;;

        3)

            save_application_files

            show_password

        ;;

    esac

}

############################################################
# TEST DE COMPLEXITE
############################################################

password_strength() {

    local password="$1"

    local score=0

    [[ ${#password} -ge 12 ]] && ((score++))
    [[ "$password" =~ [A-Z] ]] && ((score++))
    [[ "$password" =~ [a-z] ]] && ((score++))
    [[ "$password" =~ [0-9] ]] && ((score++))
    [[ "$password" =~ [[:punct:]] ]] && ((score++))

    echo "$score"

}

############################################################
# VERIFICATION
############################################################

password_is_valid() {

    local score

    score=$(password_strength "$1")

    [[ "$score" -ge 4 ]]

}

############################################################
# FIN
############################################################
