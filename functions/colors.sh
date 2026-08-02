#!/bin/bash
#
# ============================================================
# MariaDB Manager
# colors.sh
# Couleurs ANSI
# ============================================================

RESET="\e[0m"

BLACK="\e[30m"
RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
BLUE="\e[34m"
MAGENTA="\e[35m"
CYAN="\e[36m"
WHITE="\e[37m"

BOLD="\e[1m"

SUCCESS="${GREEN}${BOLD}"
WARNING="${YELLOW}${BOLD}"
ERROR="${RED}${BOLD}"
INFO="${CYAN}${BOLD}"
TITLE="${BLUE}${BOLD}"

###########################################
# Affichage
###########################################

title() {

    echo -e
    echo -e "${TITLE}$1${RESET}"
    echo

}

success() {

    echo -e "${SUCCESS}✔ $1${RESET}"

}

warning() {

    echo -e "${WARNING}⚠ $1${RESET}"

}

failure() {

    echo -e "${ERROR}✘ $1${RESET}"

}

information() {

    echo -e "${INFO}➜ $1${RESET}"

}

separator() {

    printf '%*s\n' "${COLUMNS:-80}" '' | tr ' ' '-'

}

###########################################
# Logo
###########################################

logo() {

clear

echo -e "${CYAN}"
cat << "EOF"

 __  __           _       ____  ____
|  \/  | __ _ ___(_) __ _|  _ \| __ )
| |\/| |/ _` / __| |/ _` | | | |  _ \
| |  | | (_| \__ \ | (_| | |_| | |_) |
|_|  |_|\__,_|___/_|\__,_|____/|____/

           MariaDB Manager

EOF

echo -e "${RESET}"

}

###########################################
# Footer
###########################################

footer() {

echo
separator
echo "MariaDB Manager v1.0"
echo

}
