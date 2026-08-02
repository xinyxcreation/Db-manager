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

if [ $RET -ne 0 ]
then
    clear
    exit 0
fi

case "$CHOICE" in

1)  run_module dashboard_menu ;;
2)  run_module database_menu ;;
3)  run_module users_menu ;;
4)  run_module sql_menu ;;
5)  run_module backup_menu ;;
6)  run_module restore_menu ;;
7)  run_module migration_menu ;;
8)  run_module config_menu ;;
9)  run_module server_menu ;;
10) run_module logs_menu ;;
11) run_module plugins_menu ;;

0)
    clear
    exit 0
;;

esac

done

}
