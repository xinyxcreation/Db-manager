#!/bin/bash

############################################################
# MariaDB Manager
############################################################

BASE_DIR="$(cd "$(dirname "$0")" && pwd)"

source "$BASE_DIR/config.conf"

source "$BASE_DIR/functions/colors.sh"
source "$BASE_DIR/functions/utils.sh"

source "$BASE_DIR/functions/menu.sh"
source "$BASE_DIR/functions/plugins.sh"

source "$BASE_DIR/functions/database.sh"
source "$BASE_DIR/functions/users.sh"
source "$BASE_DIR/functions/sql.sh"
source "$BASE_DIR/functions/backup.sh"
source "$BASE_DIR/functions/restore.sh"
source "$BASE_DIR/functions/migration.sh"
source "$BASE_DIR/functions/config.sh"
source "$BASE_DIR/functions/server.sh"
source "$BASE_DIR/functions/logs.sh"
source "$BASE_DIR/functions/dashboard.sh"
source "$BASE_DIR/functions/mysql.sh"

############################################################

load_config

check_requirements

logo

main_menu
