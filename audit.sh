#!/bin/bash
#
# ============================================================
# MariaDB Manager
# Audit complet
# ============================================================

set -euo pipefail

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

############################################################
# VARIABLES
############################################################

ERRORS=0
WARNINGS=0
SUCCESS=0

RED="\033[31m"
GREEN="\033[32m"
YELLOW="\033[33m"
BLUE="\033[34m"
RESET="\033[0m"

############################################################
# DOSSIER AUDIT
############################################################

AUDIT_DIR="$BASE_DIR/audit"

mkdir -p "$AUDIT_DIR"

REPORT="$AUDIT_DIR/AUDIT.md"
AUDIT_LOG="$AUDIT_DIR/audit.log"

: > "$REPORT"
: > "$AUDIT_LOG"

exec > >(tee "$AUDIT_LOG") 2>&1

############################################################
# FONCTIONS
############################################################

print_ok() {

    echo -e "${GREEN}[ OK ]${RESET} $1"

    SUCCESS=$((SUCCESS + 1))

}

print_warn() {

    echo -e "${YELLOW}[WARN]${RESET} $1"

    WARNINGS=$((WARNINGS + 1))

}

print_info() {

    echo -e "${BLUE}[INFO]${RESET} $1"

}

print_error() {

    echo -e "${RED}[FAIL]${RESET} $1"

    ERRORS=$((ERRORS + 1))

}

section() {

    echo
    echo "=================================================="
    echo "$1"
    echo "=================================================="

}

report() {

    echo "$1" >> "$REPORT"

}

report "# Audit MariaDB Manager"
report ""
report "Date : $(date)"
report ""

############################################################
# STRUCTURE DU PROJET
############################################################

section "Structure du projet"

DIRECTORIES=(
    "functions"
    "docs"
    "backups"
    "config"
    "data"
    "exports"
    "logs"
    "migrations"
    "plugins"
)

FILES=(
    "mariadb-manager.sh"
    "install.sh"
    "update.sh"
    "uninstall.sh"
    "audit.sh"
    "config.conf"

    "README.md"
    "LICENSE"
    "VERSION"
    "CHANGELOG.md"
    "ROADMAP.md"
    "CONTRIBUTING.md"
    "SECURITY.md"
    "CODE_OF_CONDUCT.md"
    "AUTHORS.md"
    "SUPPORT.md"
    "TROUBLESHOOTING.md"
    "RELEASE.md"
    "UPGRADE.md"
    "DEPENDENCIES.md"
    "TESTING.md"

    ".gitignore"
    ".editorconfig"
    ".gitattributes"
    ".shellcheckrc"

    "functions/app.sh"
    "functions/backup.sh"
    "functions/colors.sh"
    "functions/config.sh"
    "functions/confirm.sh"
    "functions/dashboard.sh"
    "functions/database.sh"
    "functions/env.sh"
    "functions/install.sh"
    "functions/json.sh"
    "functions/logs.sh"
    "functions/menu.sh"
    "functions/migration.sh"
    "functions/mysql.sh"
    "functions/password.sh"
    "functions/plugins.sh"
    "functions/restore.sh"
    "functions/security.sh"
    "functions/server.sh"
    "functions/sql.sh"
    "functions/users.sh"
    "functions/utils.sh"

    "docs/API.md"
    "docs/architecture.md"
    "docs/configuration.md"
    "docs/DEVELOPER.md"
    "docs/faq.md"
    "docs/installation.md"
    "docs/migration.md"
    "docs/plugins.md"
    "docs/security.md"
    "docs/STYLEGUIDE.md"
)

report "## Structure"

echo

for DIR in "${DIRECTORIES[@]}"
do

    if [[ -d "$BASE_DIR/$DIR" ]]
    then

        print_ok "Dossier : $DIR"

        report "- ✅ $DIR"

    else

        print_error "Dossier manquant : $DIR"

        report "- ❌ $DIR"

    fi

done

echo

for FILE in "${FILES[@]}"
do

    if [[ -f "$BASE_DIR/$FILE" ]]
    then

        print_ok "$FILE"

        report "- ✅ $FILE"

    else

        print_error "$FILE"

        report "- ❌ $FILE"

    fi

done

echo

############################################################
# DEPENDANCES
############################################################

section "Dépendances"

DEPENDENCIES=(
    bash
    mysql
    mysqldump
    mysqladmin
    gzip
    tar
    whiptail
    find
    grep
    awk
    sed
    sort
    uniq
    cut
    tr
    wc
    date
)

report ""
report "## Dépendances"

for CMD in "${DEPENDENCIES[@]}"
do

    if command -v "$CMD" >/dev/null 2>&1
    then

        VERSION=$(command -v "$CMD")

        print_ok "$CMD"

        report "- ✅ $CMD ($VERSION)"

    else

        print_error "$CMD"

        report "- ❌ $CMD"

    fi

done

############################################################
# SHELLCHECK
############################################################

echo

if command -v shellcheck >/dev/null 2>&1
then

    print_ok "ShellCheck installé"

    report ""
    report "## ShellCheck"

else

    print_warn "ShellCheck absent"

    report ""
    report "## ShellCheck"

    report "- ⚠ Non installé"

fi

############################################################
# UUID
############################################################

echo

if command -v uuidgen >/dev/null 2>&1
then

    print_ok "uuidgen"

elif [[ -f /proc/sys/kernel/random/uuid ]]
then

    print_ok "/proc/sys/kernel/random/uuid"

else

    print_error "Aucune génération UUID"

fi

############################################################
# PERMISSIONS
############################################################

section "Permissions"

report ""
report "## Permissions"

PERMISSION_WARNINGS=0

EXECUTABLES=(
    "$BASE_DIR/mariadb-manager.sh"
    "$BASE_DIR/install.sh"
    "$BASE_DIR/update.sh"
    "$BASE_DIR/uninstall.sh"
    "$BASE_DIR/audit.sh"
)

for FILE in "${EXECUTABLES[@]}"
do

    if [[ -x "$FILE" ]]
    then

        print_ok "$FILE"

        report "- ✅ ${FILE#$BASE_DIR/}"

    else

        print_warn "$FILE"

        PERMISSION_WARNINGS=$((PERMISSION_WARNINGS + 1))

        report "- ⚠ ${FILE#$BASE_DIR/} non exécutable"

    fi

done

echo
if (( PERMISSION_WARNINGS > 0 ))
then

    echo
    echo "Commande pour corriger les permissions :"
    echo
    echo "chmod +x mariadb-manager.sh install.sh update.sh uninstall.sh"

    report ""
    report "Commande :"
    report '```bash'
    report 'chmod +x mariadb-manager.sh install.sh update.sh uninstall.sh'
    report '```'

fi

############################################################
# CONFIGURATION
############################################################

section "Configuration"

if [[ -f "$BASE_DIR/config.conf" ]]
then

    print_ok "config.conf"

    report ""
    report "## Configuration"

    report "- ✅ config.conf"

else

    print_error "config.conf"

    report "- ❌ config.conf"

fi

############################################################
# SYNTAXE BASH
############################################################

section "Syntaxe Bash"

report ""
report "## Syntaxe Bash"

while IFS= read -r FILE
do

    if bash -n "$FILE" >/dev/null 2>&1
    then

        print_ok "$FILE"

        report "- ✅ $FILE"

    else

        print_error "$FILE"

        report "- ❌ $FILE"

        echo
        echo "----------------------------------------"
        echo "$FILE"
        bash -n "$FILE"
        echo "----------------------------------------"
        echo

    fi

done < <(

    find "$BASE_DIR" \
        -type f \
        -name "*.sh" \
        | sort

)

############################################################
# SHELLCHECK
############################################################

if command -v shellcheck >/dev/null 2>&1
then

    section "ShellCheck"

    report ""
    report "## ShellCheck"

    while IFS= read -r FILE
    do

        OUTPUT=$(shellcheck "$FILE" 2>&1)

        if [[ -z "$OUTPUT" ]]
        then

            print_ok "$FILE"

            report "- ✅ $FILE"

        else

            print_warn "$FILE"

            report "- ⚠ $FILE"

            echo
            echo "$OUTPUT"
            echo

        fi

    done < <(

        find "$BASE_DIR" \
            -type f \
            -name "*.sh" \
            | sort

    )

fi

############################################################
# LIGNES TROP LONGUES
############################################################

section "Style"

report ""
report "## Longueur des lignes"

while IFS= read -r FILE
do

    LONG=$(awk 'length > 120 {print FNR}' "$FILE")

    if [[ -z "$LONG" ]]
    then

        print_ok "$FILE"

    else

        print_warn "$FILE"

        report "- ⚠ $FILE"

        echo

        echo "Lignes >120 caractères :"

        echo "$LONG"

        echo

    fi

done < <(

    find "$BASE_DIR" \
        -type f \
        -name "*.sh" \
        | sort

)

echo

############################################################
# FONCTIONS
############################################################

section "Analyse des fonctions"

report ""
report "## Fonctions"

TMP_DIR=$(mktemp -d)

DEFINED="$TMP_DIR/defined.txt"
CALLED="$TMP_DIR/called.txt"

############################################################
# FONCTIONS DEFINIES
############################################################

find "$BASE_DIR/functions" \
    -type f \
    -name "*.sh" \
    -print0 \
| xargs -0 grep -hE '^[[:space:]]*[a-zA-Z_][a-zA-Z0-9_]*[[:space:]]*\(\)[[:space:]]*\{' \
| sed -E 's/^[[:space:]]*([a-zA-Z_][a-zA-Z0-9_]*)[[:space:]]*\(\).*/\1/' \
| sort \
> "$DEFINED"

TOTAL_DEFINED=$(wc -l < "$DEFINED")

print_ok "$TOTAL_DEFINED fonctions définies"

report "- Fonctions définies : $TOTAL_DEFINED"

############################################################
# DOUBLONS
############################################################

DUPLICATES=$(sort "$DEFINED" | uniq -d)

if [[ -z "$DUPLICATES" ]]
then

    print_ok "Aucun doublon"

    report "- Aucun doublon"

else

    print_error "Fonctions dupliquées"

    echo "$DUPLICATES"

    report ""
    report "### Doublons"

    while read -r FUNC
    do
        [[ -z "$FUNC" ]] && continue
        report "- $FUNC"
    done <<< "$DUPLICATES"

fi

############################################################
# FONCTIONS APPELEES
############################################################

find "$BASE_DIR/functions" \
    -type f \
    -name "*.sh" \
    -print0 |
while IFS= read -r -d '' FILE
do
    awk '
        BEGIN { skip=0 }

        /<<[[:space:]]*"?([A-Za-z0-9_]+)"?/ {
            skip=1
            next
        }

        skip && /^[A-Za-z0-9_]+$/ {
            skip=0
            next
        }

        !skip
    ' "$FILE"

done |
grep -hoE '\<[a-zA-Z_][a-zA-Z0-9_]*\(' |
sed 's/(//' |
grep -Ev '^(COUNT|SUM|AVG|MIN|MAX|ROUND|VARCHAR|VERSION|utc_date|uuid)$' |
sort -u > "$CALLED"

TOTAL_CALLED=$(wc -l < "$CALLED")

print_ok "$TOTAL_CALLED appels détectés"

report "- Fonctions appelées : $TOTAL_CALLED"

############################################################
# FONCTIONS MANQUANTES
############################################################

MISSING=0

while read -r FUNC
do

    [[ -z "$FUNC" ]] && continue

    case "$FUNC" in
        COUNT|SUM|ROUND|AVG|MIN|MAX|VARCHAR|VERSION)
            continue
        ;;
    esac

    case "$FUNC" in

        if|then|else|elif|fi|for|while|case|do|done|echo|printf|read|test|local|return|exit)

            continue

        ;;

    esac

    if ! grep -qx "$FUNC" "$DEFINED"
    then
        ...
    fi

done < "$CALLED"

if [[ "$MISSING" -eq 0 ]]
then

    print_ok "Toutes les fonctions existent"

fi

############################################################
# MODULES
############################################################

section "Modules"

report ""
report "## Modules"

############################################################
# MODULES SOURCES
############################################################

print_ok "Analyse des modules chargés"

find "$BASE_DIR" \
    -type f \
    -name "*.sh" \
    -print0 |
while IFS= read -r -d '' FILE
do

    while read -r MODULE
    do

        [[ -z "$MODULE" ]] && continue
        [[ "$MODULE" == *'$'* ]] && continue

        if [[ -f "$BASE_DIR/$MODULE" ]]
        then

            print_ok "$MODULE"
            report "- ✅ $MODULE"

        else

            print_error "$MODULE"
            report "- ❌ Module introuvable : $MODULE"

        fi

    done < <(

        grep -oE 'source[[:space:]]+"[^"]+"' "$FILE" |
        cut -d'"' -f2 |
        sed 's|\$BASE_DIR/||'

    )

done

############################################################
# MODULES ORPHELINS
############################################################

section "Modules orphelins"

report ""
report "## Modules orphelins"

find "$BASE_DIR/functions" \
    -type f \
    -name "*.sh" \
    | sort \
    > "$TMP_DIR/modules.txt"

ORPHAN=0

while read -r MODULE
do

    NAME=$(basename "$MODULE")

    if grep -R "$NAME" "$BASE_DIR" \
        --exclude="$(basename "$MODULE")" \
        >/dev/null
    then

        :

    else

        print_warn "$NAME"

        report "- Module orphelin : $NAME"

        ((ORPHAN++))

    fi

done < "$TMP_DIR/modules.txt"

if [[ "$ORPHAN" -eq 0 ]]
then

    print_ok "Aucun module orphelin"

fi

############################################################
# TODO / FIXME
############################################################

section "TODO"

report ""
report "## TODO"
TODO=$(
grep -RniE '#[[:space:]]*(TODO|FIXME|XXX)(:|[[:space:]])' \
"$BASE_DIR/functions" \
|| true
)

if [[ -z "$TODO" ]]
then

    print_ok "Aucun TODO"

else

    print_warn "Des TODO existent"

    while IFS= read -r LINE
    do
        echo "$LINE"
        report "- $LINE"
    done <<< "$TODO"

fi

############################################################
# FICHIERS VIDES
############################################################

section "Fichiers vides"

report ""
report "## Fichiers vides"

EMPTY=0

while read -r FILE
do

    print_warn "$FILE"

    report "- Vide : ${FILE#$BASE_DIR/}"

    ((EMPTY++))

done < <(

    find "$BASE_DIR" \
        -type f \
        -empty

)

if [[ "$EMPTY" -eq 0 ]]
then

    print_ok "Aucun fichier vide"

fi

echo

############################################################
# SECURITE
############################################################

section "Sécurité"

report ""
report "## Sécurité"

############################################################
# EVAL
############################################################

if grep -Rnw "$BASE_DIR/functions" \
    -e "eval " >/dev/null
then

    print_error "Utilisation de eval"

    report "- ❌ eval détecté"

else

    print_ok "Aucun eval"

fi

############################################################
# SUDO
############################################################

if grep -Rnw "$BASE_DIR/functions" \
    -e "sudo " >/dev/null
then

    print_warn "sudo utilisé"

    report "- ⚠ sudo détecté"

else

    print_ok "Aucun sudo"

fi

############################################################
# PERMISSIONS 777
############################################################

PERM777=$(find "$BASE_DIR" -perm 777)

if [[ -z "$PERM777" ]]
then

    print_ok "Aucun chmod 777"

else

    print_error "Permissions 777"

    echo "$PERM777"

    report "- ❌ Permissions 777"

fi

############################################################
# MOTS DE PASSE EN DUR
############################################################

PASSWORDS=$(
    grep -RniE '(^|[[:space:]])(PASSWORD|DEFAULT_PASSWORD|DB_PASSWORD|MYSQL_PWD)="[^$"][^"]+"' \
    "$BASE_DIR/functions" \
    || true
)

if [[ -z "$PASSWORDS" ]]
then

    print_ok "Aucun mot de passe en dur"

else

    print_warn "Mots de passe potentiels"

    echo "$PASSWORDS"

    while IFS= read -r LINE
    do
        report "$LINE"
    done <<< "$PASSWORDS"

fi

############################################################
# RM -RF
############################################################

RM=$(grep -Rni "rm -rf" "$BASE_DIR/functions" || true)

if [[ -z "$RM" ]]
then

    print_ok "Aucun rm -rf"

else

    print_info "Utilisation de rm -rf"

    while IFS= read -r LINE
    do

        echo "$LINE"
        report "- $LINE"

        if [[ "$LINE" =~ rm[[:space:]]+-rf[[:space:]]+\"/\" ]]
        then
            print_error "Suppression de / détectée !"
            report "- ❌ Suppression de / détectée"
        fi

    done <<< "$RM"

fi

############################################################
# VARIABLES GLOBALES
############################################################

section "Variables globales"

report ""
report "## Variables"

GLOBALS=$(grep -RhE '^[A-Za-z_][A-Za-z0-9_]*=' "$BASE_DIR/functions" |
grep -v '^local ' |
grep -v '=$' |
grep -v '\$' |
sort -u
)

if [[ -n "$GLOBALS" ]]
then

    print_info "Variables globales déclarées"

    while IFS='=' read -r NAME VALUE
    do

        [[ -z "$NAME" ]] && continue

        echo "$NAME"

        report "- $NAME"

    done <<< "$GLOBALS"

else

    print_ok "Aucune variable globale"

fi

############################################################
# LOCAL
############################################################

LOCAL_COUNT=$(grep -Rhc "local " \
"$BASE_DIR/functions" \
| awk '{s+=$1} END {print s}')

print_ok "$LOCAL_COUNT variables locales"

############################################################
# INJECTIONS SQL
############################################################

section "SQL"

report ""
report "## SQL"

SQL=$(grep -RniE \
'SELECT |UPDATE |DELETE |INSERT |DROP |ALTER |CREATE ' \
"$BASE_DIR/functions" || true)

SQL_COUNT=$(echo "$SQL" | grep -c ":" || true)

print_ok "$SQL_COUNT requêtes SQL détectées"

############################################################
# MYSQL DIRECT
############################################################

MYSQL=$(grep -Rni "mysql " \
"$BASE_DIR/functions" || true)

MYSQL_COUNT=$(echo "$MYSQL" | grep -c ":" || true)

print_ok "$MYSQL_COUNT appels mysql"

############################################################
# MYSQLDUMP
############################################################

DUMP=$(grep -Rni "mysqldump" \
"$BASE_DIR/functions" || true)

DUMP_COUNT=$(echo "$DUMP" | grep -c ":" || true)

print_ok "$DUMP_COUNT appels mysqldump"

echo

############################################################
# RESUME
############################################################

section "Résumé"

report ""
report "# Résumé"

TOTAL=$((SUCCESS + WARNINGS + ERRORS))

if [[ "$TOTAL" -eq 0 ]]
then
    SCORE=0
else
    SCORE=$(( SUCCESS * 100 / TOTAL ))
fi

echo
echo "==============================================="
echo "             AUDIT TERMINÉ"
echo "==============================================="
echo

printf "Succès      : %d\n" "$SUCCESS"
printf "Avertissements : %d\n" "$WARNINGS"
printf "Erreurs     : %d\n" "$ERRORS"
printf "Score       : %d %%\n" "$SCORE"

report ""
report "| Élément | Valeur |"
report "|---------|-------:|"
report "| Succès | $SUCCESS |"
report "| Avertissements | $WARNINGS |"
report "| Erreurs | $ERRORS |"
report "| Score | $SCORE % |"

############################################################
# RESULTAT
############################################################

echo

if [[ "$ERRORS" -eq 0 ]]
then

    echo -e "${GREEN}"
    echo "Projet VALIDE"
    echo -e "${RESET}"

    report ""
    report "## Verdict"
    report ""
    report "✅ Projet validé."

else

    echo -e "${RED}"
    echo "Projet NON valide"
    echo -e "${RESET}"

    report ""
    report "## Verdict"
    report ""
    report "❌ Des erreurs doivent être corrigées."

fi

echo
echo "Rapport :"
echo "$REPORT"
echo

############################################################
# INFORMATIONS
############################################################

echo "Conseils :"

if [[ "$WARNINGS" -gt 0 ]]
then
    echo "- Corriger les avertissements."
fi

if [[ "$ERRORS" -gt 0 ]]
then
    echo "- Corriger les erreurs avant utilisation."
fi

if command -v shellcheck >/dev/null 2>&1
then
    echo "- Relancer ShellCheck après corrections."
fi
echo "- Installer ShellCheck pour une analyse plus complète.."
echo "- Relancer ./audit.sh après chaque modification importante."
echo "- Relancer l'audit avant chaque publication."

############################################################
# NETTOYAGE
############################################################

rm -rf "$TMP_DIR"

############################################################
# CODE RETOUR
############################################################

if [[ "$ERRORS" -gt 0 ]]
then
    exit 1
fi

exit 0
