#!/bin/bash
#
# ============================================================
# MariaDB Manager
# ssh.sh
# Gestion du tunnel SSH
# ============================================================

############################################################
# TUNNEL DEJA OUVERT ?
############################################################

ssh_is_open() {

    ss -tln | grep -q ":$SSH_LOCAL_PORT "

}

############################################################
# OUVRIR LE TUNNEL
############################################################

ssh_open_tunnel() {

    [[ "$SSH_ENABLED" != "true" ]] && return 0

    if ssh_is_open
    then
        return 0
    fi

    ssh \
        -f \
        -N \
        -L "${SSH_LOCAL_PORT}:127.0.0.1:${SSH_REMOTE_PORT}" \
        -p "$SSH_PORT" \
        -i "$SSH_KEY" \
        "${SSH_USER}@${SSH_HOST}"

    sleep 1

    if ssh_is_open
    then

        log_info "Tunnel SSH ouvert."

        return 0

    fi

    error "Impossible d'ouvrir le tunnel SSH."

    return 1

}

############################################################
# FERMER LE TUNNEL
############################################################

ssh_close_tunnel() {

    [[ "$SSH_ENABLED" != "true" ]] && return 0

    PID=$(
        ps -ef |
        grep "127.0.0.1:${SSH_REMOTE_PORT}" |
        grep "$SSH_LOCAL_PORT" |
        grep ssh |
        grep -v grep |
        awk '{print $2}'
    )

    [[ -n "$PID" ]] && kill "$PID"

}

############################################################
# TEST
############################################################

ssh_test() {

    ssh_open_tunnel || return 1

    if mysqladmin \
        -h127.0.0.1 \
        -P"$SSH_LOCAL_PORT" \
        -u"$USER" \
        -p"$PASSWORD" \
        ping >/dev/null 2>&1
    then

        success "Connexion SSH OK"

    else

        error "Connexion SSH impossible"

    fi

}
