# Audit MariaDB Manager

Date : sam. 01 août 2026 11:49:51 CEST

## Structure
- ✅ functions
- ✅ docs
- ✅ backups
- ✅ config
- ❌ data
- ✅ exports
- ✅ logs
- ✅ migrations
- ✅ plugins
- ✅ mariadb-manager.sh
- ✅ install.sh
- ✅ update.sh
- ✅ uninstall.sh
- ✅ audit.sh
- ✅ config.conf
- ✅ README.md
- ✅ LICENSE
- ✅ VERSION
- ✅ CHANGELOG.md
- ✅ ROADMAP.md
- ✅ CONTRIBUTING.md
- ✅ SECURITY.md
- ✅ CODE_OF_CONDUCT.md
- ✅ AUTHORS.md
- ✅ SUPPORT.md
- ✅ TROUBLESHOOTING.md
- ✅ RELEASE.md
- ✅ UPGRADE.md
- ✅ DEPENDENCIES.md
- ✅ TESTING.md
- ✅ .gitignore
- ✅ .editorconfig
- ✅ .gitattributes
- ✅ .shellcheckrc
- ✅ functions/app.sh
- ✅ functions/backup.sh
- ✅ functions/colors.sh
- ✅ functions/config.sh
- ✅ functions/confirm.sh
- ✅ functions/dashboard.sh
- ✅ functions/database.sh
- ✅ functions/env.sh
- ✅ functions/install.sh
- ✅ functions/json.sh
- ✅ functions/logs.sh
- ✅ functions/menu.sh
- ✅ functions/migration.sh
- ✅ functions/mysql.sh
- ✅ functions/password.sh
- ✅ functions/plugins.sh
- ✅ functions/restore.sh
- ✅ functions/security.sh
- ✅ functions/server.sh
- ✅ functions/sql.sh
- ✅ functions/users.sh
- ✅ functions/utils.sh
- ✅ docs/API.md
- ✅ docs/architecture.md
- ✅ docs/configuration.md
- ✅ docs/DEVELOPER.md
- ✅ docs/faq.md
- ✅ docs/installation.md
- ❌ docs/migration.md
- ✅ docs/plugins.md
- ✅ docs/security.md
- ✅ docs/STYLEGUIDE.md

## Dépendances
- ✅ bash (/usr/bin/bash)
- ✅ mysql (/usr/bin/mysql)
- ✅ mysqldump (/usr/bin/mysqldump)
- ✅ mysqladmin (/usr/bin/mysqladmin)
- ✅ gzip (/usr/bin/gzip)
- ✅ tar (/usr/bin/tar)
- ❌ whiptail
- ✅ find (/usr/bin/find)
- ✅ grep (/usr/bin/grep)
- ✅ awk (/usr/bin/awk)
- ✅ sed (/usr/bin/sed)
- ✅ sort (/usr/bin/sort)
- ✅ uniq (/usr/bin/uniq)
- ✅ cut (/usr/bin/cut)
- ✅ tr (/usr/bin/tr)
- ✅ wc (/usr/bin/wc)
- ✅ date (/usr/bin/date)

## ShellCheck
- ⚠ Non installé

## Permissions
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/update.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/users.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/app.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/password.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/server.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/install.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/logs.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/database.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/migration.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/confirm.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/dashboard.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/json.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/restore.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/menu.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/backup.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/utils.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/env.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/sql.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/colors.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/config.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/plugins.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/mysql.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/security.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/mariadb-manager.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/install.sh non exécutable
- ⚠ /home/romain/Téléchargements/MariaDB-Manager-V1/uninstall.sh non exécutable
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/audit.sh

## Configuration
- ✅ config.conf

## Syntaxe Bash
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/audit.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/app.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/backup.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/colors.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/config.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/confirm.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/dashboard.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/database.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/env.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/install.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/json.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/logs.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/menu.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/migration.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/mysql.sh
- ❌ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/password.sh
