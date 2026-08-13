#!/bin/bash
#
# ============================================================
# MariaDB Manager
# menu.sh
# Menu principal
# ============================================================

main_menu() {

while true
do

CHOICE=$(
whiptail \
--title "MariaDB Manager" \
--menu "Choisissez une action" \
22 80 14 \
"1"  "Dashboard" \
"2"  "Gestion des bases" \
"3"  "Gestion des utilisateurs" \
"4"  "Console SQL" \
"5"  "Sauvegardes" \
"6"  "Restaurations" \
"7"  "Migrations" \
"8"  "Configuration" \
"9"  "Serveur MariaDB" \
"10" "Logs" \
"11" "Plugins" \
"0"  "Quitter" \
3>&1 1>&2 2>&3
)

RET=$?

if [ "$RET" -ne 0 ]
then
    quit_program
fi

case "$CHOICE" in

1)  dashboard_menu ;;
2)  database_menu ;;
3)  users_menu ;;
4)  sql_menu ;;
5)  backup_menu ;;
6)  restore_menu ;;
7)  migration_menu ;;
8)  config_menu ;;
9)  server_menu ;;
10) logs_menu ;;
11) plugins_menu ;;

0)
    quit_program

;;

esac

done

}
