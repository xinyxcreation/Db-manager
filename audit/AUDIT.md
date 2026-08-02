# Audit MariaDB Manager

Date : dim. 02 août 2026 18:06:31 CEST

## Structure
- ✅ functions
- ✅ docs
- ✅ backups
- ✅ config
- ✅ data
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
- ✅ docs/migration.md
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
- ✅ whiptail (/usr/bin/whiptail)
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
- ✅ mariadb-manager.sh
- ✅ install.sh
- ✅ update.sh
- ✅ uninstall.sh
- ✅ audit.sh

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
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/password.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/plugins.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/restore.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/security.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/server.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/sql.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/users.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/functions/utils.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/install.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/mariadb-manager.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/uninstall.sh
- ✅ /home/romain/Téléchargements/MariaDB-Manager-V1/update.sh

## Longueur des lignes

## Fonctions
- Fonctions définies : 195
- Aucun doublon
- Fonctions appelées : 193

## Modules
- ✅ config.conf
- ✅ functions/colors.sh
- ✅ functions/utils.sh
- ✅ functions/menu.sh
- ✅ functions/plugins.sh
- ✅ functions/database.sh
- ✅ functions/users.sh
- ✅ functions/sql.sh
- ✅ functions/backup.sh
- ✅ functions/restore.sh
- ✅ functions/migration.sh
- ✅ functions/config.sh
- ✅ functions/server.sh
- ✅ functions/logs.sh
- ✅ functions/dashboard.sh
- ✅ functions/mysql.sh

## Modules orphelins

## TODO

## Fichiers vides

## Sécurité
- /home/romain/Téléchargements/MariaDB-Manager-V1/functions/plugins.sh:178:    rm -rf "$PLUGIN_DIR/$PLUGIN"

## Variables
- BACKUP_DIR
- BACKUP_KEEP
- BLACK
- BLUE
- BOLD
- CONFIG_DIR
- CYAN
- DATA_DIR
- DEBUG
- DEFAULT_PASSWORD
- EXPORT_DIR
- GREEN
- HOST
- LOG_DIR
- MAGENTA
- PASSWORD
- PORT
- RED
- RESET
- USER
- WHITE
- YELLOW

## SQL

# Résumé

| Élément | Valeur |
|---------|-------:|
| Succès | 160 |
| Avertissements | 1 |
| Erreurs | 0 |
| Score | 99 % |

## Verdict

✅ Projet validé.
