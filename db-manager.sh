#!/bin/bash

if [[ -z "$KONSOLE_VERSION" && -n "$DISPLAY" ]]
then
    exec konsole --hold -e "$0" "$@"
fi

############################################################
# MariaDB Manager
############################################################

BASE_DIR="$(cd "$(dirname "$0")" && pwd)"

CONFIG_FILE="$BASE_DIR/config.conf"

source "$BASE_DIR/config.conf"
source "$BASE_DIR/functions/ssh.sh"

source "$BASE_DIR/functions/colors.sh"
source "$BASE_DIR/functions/utils.sh"
source "$BASE_DIR/functions/password.sh"

source "$BASE_DIR/functions/menu.sh"
source "$BASE_DIR/functions/plugins.sh"

source "$BASE_DIR/functions/database.sh"
source "$BASE_DIR/functions/security.sh"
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

detect_mysql_client
type create_db_user
load_config
echo "SSH_LOCAL_PORT=$SSH_LOCAL_PORT"

check_requirements

logo

main_menu
