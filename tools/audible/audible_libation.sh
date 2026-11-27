#!/usr/bin/env bash

# ============================================================
# Audible → M4B avec Libation
# ============================================================

set -o pipefail

# ------------------------------------------------------------
# COULEURS
# ------------------------------------------------------------

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

# ------------------------------------------------------------
# DOSSIERS
# ------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BOOKS_JSON="$SCRIPT_DIR/books_raw.json"
LOG_DIR="$SCRIPT_DIR/logs"

mkdir -p "$LOG_DIR"

# ------------------------------------------------------------
# DEPENDANCES
# ------------------------------------------------------------

check_dependencies() {

    echo
    echo "=============================================="
    echo "          AUDIBLE → M4B / LIBATION"
    echo "=============================================="
    echo

    if ! command -v libationcli >/dev/null 2>&1; then
        echo -e "${RED}❌ libationcli est introuvable.${RESET}"
        echo
        exit 1
    fi

    if ! command -v jq >/dev/null 2>&1; then
        echo -e "${RED}❌ jq est introuvable.${RESET}"
        echo
        echo "Installation : sudo dnf install jq"
        echo
        exit 1
    fi

    if ! command -v ffprobe >/dev/null 2>&1; then
        echo -e "${RED}❌ ffprobe est introuvable.${RESET}"
        echo
        echo "Installation : sudo dnf install ffmpeg"
        echo
        exit 1
    fi

    echo -e "${GREEN}✅ Libation installé${RESET}"
    echo -e "${GREEN}✅ jq disponible${RESET}"
    echo -e "${GREEN}✅ ffprobe disponible${RESET}"
    echo
}

# ------------------------------------------------------------
# CHEMIN ACCOUNTSSETTINGS
# ------------------------------------------------------------

get_accounts_file() {

    local candidates=(
        "$HOME/.local/share/Libation/AccountsSettings.json"
        "$HOME/.config/Libation/AccountsSettings.json"
    )

    for file in "${candidates[@]}"; do

        if [[ -f "$file" ]]; then
            ACCOUNTS_FILE="$file"
            return 0
        fi

    done

    echo
    echo -e "${RED}❌ AccountsSettings.json introuvable.${RESET}"
    echo

    return 1
}

# ------------------------------------------------------------
# NETTOYAGE TEMP LIBATION
# ------------------------------------------------------------

clean_libation_temp() {

    local inprogress

    inprogress="$(
        libationcli get-setting InProgress -b 2>/dev/null |
        tr -d '\r' |
        head -n 1
    )"

    inprogress="$(
        printf '%s\n' "$inprogress" |
        sed -E '
            s/^[[:space:]]*InProgress[[:space:]]*=[[:space:]]*//;
            s/^"//;
            s/"[[:space:]]*$//
        '
    )"

    inprogress="${inprogress#\"}"
    inprogress="${inprogress%\"}"

    if [[ -z "$inprogress" || ! -d "$inprogress" ]]; then
        return
    fi

    echo
    echo -e "${CYAN}🧹 Nettoyage du temporaire Libation...${RESET}"

    if [[ -d "$inprogress/DownloadsInProgress" ]]; then
        find "$inprogress/DownloadsInProgress" \
            -mindepth 1 \
            -maxdepth 1 \
            -exec rm -rf -- {} + \
            2>/dev/null
    fi

    if [[ -d "$inprogress/DecryptInProgress" ]]; then
        find "$inprogress/DecryptInProgress" \
            -mindepth 1 \
            -maxdepth 1 \
            -exec rm -rf -- {} + \
            2>/dev/null
    fi
}

# ------------------------------------------------------------
# DOSSIER BOOKS
# ------------------------------------------------------------

get_books_dir() {

    local raw

    echo
    echo "📂 Récupération du dossier Books de Libation..."
    echo

    raw="$(
        libationcli get-setting Books -b 2>/dev/null |
        tr -d '\r' |
        head -n 1
    )"

    BOOKS_DIR="$raw"

    BOOKS_DIR="${BOOKS_DIR#\"}"
    BOOKS_DIR="${BOOKS_DIR%\"}"

    if [[ -z "$BOOKS_DIR" || ! -d "$BOOKS_DIR" ]]; then

        BOOKS_DIR="$(
            libationcli get-setting 2>/dev/null |
            awk -F'│' '
                $2 ~ /Books/ {
                    value=$3
                    gsub(/^[ \t"]+|[ \t"]+$/, "", value)
                    print value
                    exit
                }
            '
        )"

        BOOKS_DIR="${BOOKS_DIR#\"}"
        BOOKS_DIR="${BOOKS_DIR%\"}"
    fi

    if [[ -z "$BOOKS_DIR" || ! -d "$BOOKS_DIR" ]]; then

        echo
        echo -e "${RED}❌ Impossible de déterminer le dossier Books de Libation.${RESET}"
        echo
        exit 1
    fi

    echo -e "${GREEN}✅ Dossier Books trouvé :${RESET}"
    echo "$BOOKS_DIR"
    echo
}

# ------------------------------------------------------------
# CHARGEMENT DES COMPTES
# ------------------------------------------------------------

load_accounts() {

    local accounts_file="$SCRIPT_DIR/accounts.txt"

    rm -f "$accounts_file"

    libationcli list-accounts --bare > "$accounts_file" 2>/dev/null

    if [[ ! -s "$accounts_file" ]]; then

        ACCOUNT_COUNT=0

        return 0
    fi

    unset ACCOUNT_IDS
    unset ACCOUNT_NAMES
    unset ACCOUNT_LOCALES
    unset ACCOUNT_SCAN
    unset ACCOUNT_AUTH

    declare -ga ACCOUNT_IDS
    declare -ga ACCOUNT_NAMES
    declare -ga ACCOUNT_LOCALES
    declare -ga ACCOUNT_SCAN
    declare -ga ACCOUNT_AUTH

    ACCOUNT_COUNT=0

    while IFS=$'\t' read -r ID NAME LOCALE SCAN AUTH
    do

        [[ -z "$ID" ]] && continue

        ACCOUNT_COUNT=$((ACCOUNT_COUNT + 1))

        ACCOUNT_IDS[$ACCOUNT_COUNT]="$ID"
        ACCOUNT_NAMES[$ACCOUNT_COUNT]="$NAME"
        ACCOUNT_LOCALES[$ACCOUNT_COUNT]="$LOCALE"
        ACCOUNT_SCAN[$ACCOUNT_COUNT]="$SCAN"
        ACCOUNT_AUTH[$ACCOUNT_COUNT]="$AUTH"

    done < "$accounts_file"
}

# ------------------------------------------------------------
# AJOUTER UN COMPTE
# ------------------------------------------------------------

add_account() {

    echo
    echo "=============================================="
    echo "              AJOUTER UN COMPTE"
    echo "=============================================="
    echo

    read -rp "Adresse e-mail Audible : " NEW_ACCOUNT

    if [[ -z "$NEW_ACCOUNT" ]]; then

        echo
        echo -e "${RED}❌ Adresse e-mail vide.${RESET}"
        echo
        read -rp "Entrée pour continuer..."
        return
    fi

    # --------------------------------------------------------
    # VERIFICATION EXISTENCE
    # --------------------------------------------------------

    load_accounts

    for ((i=1; i<=ACCOUNT_COUNT; i++)); do

        if [[ "${ACCOUNT_IDS[$i],,}" == "${NEW_ACCOUNT,,}" ]]; then

            echo
            echo -e "${YELLOW}⚠️ Ce compte existe déjà.${RESET}"
            echo
            read -rp "Entrée pour continuer..."
            return
        fi

    done

    # --------------------------------------------------------
    # CHOIX LOCALE
    # --------------------------------------------------------

    echo
    echo "Marketplace Audible :"
    echo
    echo "1. France"
    echo "2. Royaume-Uni"
    echo "3. Allemagne"
    echo "4. États-Unis"
    echo "5. Autre"
    echo

    while true; do

        read -rp "Choix [1-5] : " LOCALE_CHOICE

        case "$LOCALE_CHOICE" in

            1)
                NEW_LOCALE="france"
                break
                ;;

            2)
                NEW_LOCALE="uk"
                break
                ;;

            3)
                NEW_LOCALE="germany"
                break
                ;;

            4)
                NEW_LOCALE="us"
                break
                ;;

            5)

                read -rp "Locale Audible : " NEW_LOCALE

                if [[ -n "$NEW_LOCALE" ]]; then
                    break
                fi

                echo -e "${RED}❌ Locale vide.${RESET}"
                ;;

            *)
                echo -e "${RED}❌ Choix invalide.${RESET}"
                ;;
        esac

    done

    echo
    echo -e "${CYAN}🔐 Connexion Audible...${RESET}"
    echo
    echo "Une page de connexion va être utilisée."
    echo

    # --------------------------------------------------------
    # LOGIN EXTERNE LIBATION
    # --------------------------------------------------------

    if libationcli login-external \
        --account "$NEW_ACCOUNT" \
        --locale "$NEW_LOCALE"; then

        echo
        echo -e "${GREEN}✅ Compte ajouté / authentifié.${RESET}"
        echo

    else

        echo
        echo -e "${RED}❌ Échec de l'ajout du compte.${RESET}"
        echo

        read -rp "Entrée pour continuer..."
        return
    fi

    # --------------------------------------------------------
    # RECHARGEMENT
    # --------------------------------------------------------

    load_accounts

    echo
    echo "Comptes actuellement configurés :"
    echo

    for ((i=1; i<=ACCOUNT_COUNT; i++)); do
        echo "  $i. ${ACCOUNT_IDS[$i]}"
    done

    echo

    read -rp "Entrée pour continuer..."
}

# ------------------------------------------------------------
# SUPPRIMER UN COMPTE
# ------------------------------------------------------------

remove_account() {

    load_accounts

    if (( ACCOUNT_COUNT == 0 )); then

        echo
        echo -e "${YELLOW}⚠️ Aucun compte configuré.${RESET}"
        echo

        read -rp "Entrée pour continuer..."
        return
    fi

    echo
    echo "=============================================="
    echo "            SUPPRIMER UN COMPTE"
    echo "=============================================="
    echo

    for ((i=1; i<=ACCOUNT_COUNT; i++)); do

        echo "$i. ${ACCOUNT_IDS[$i]}"

        if [[ -n "${ACCOUNT_NAMES[$i]}" ]]; then
            echo "   ${ACCOUNT_NAMES[$i]}"
        fi

        echo "   Locale : ${ACCOUNT_LOCALES[$i]}"
        echo
    done

    while true; do

        read -rp "Compte à supprimer [1-$ACCOUNT_COUNT] : " REMOVE_CHOICE

        if [[ "$REMOVE_CHOICE" =~ ^[0-9]+$ ]] &&
           (( REMOVE_CHOICE >= 1 && REMOVE_CHOICE <= ACCOUNT_COUNT )); then
            break
        fi

        echo -e "${RED}❌ Choix invalide.${RESET}"
    done

    REMOVE_ACCOUNT_ID="${ACCOUNT_IDS[$REMOVE_CHOICE]}"
    REMOVE_ACCOUNT_NAME="${ACCOUNT_NAMES[$REMOVE_CHOICE]}"
    REMOVE_ACCOUNT_LOCALE="${ACCOUNT_LOCALES[$REMOVE_CHOICE]}"

    echo
    echo -e "${YELLOW}⚠️ COMPTE À SUPPRIMER${RESET}"
    echo
    echo "Compte : $REMOVE_ACCOUNT_ID"
    echo "Locale : $REMOVE_ACCOUNT_LOCALE"
    echo

    read -rp "Confirmer la suppression ? [o/N] : " CONFIRM_REMOVE

    if [[ ! "$CONFIRM_REMOVE" =~ ^[oOyY]$ ]]; then

        echo
        echo "Suppression annulée."
        echo

        read -rp "Entrée pour continuer..."
        return
    fi

    get_accounts_file || {

        read -rp "Entrée pour continuer..."
        return
    }

    # --------------------------------------------------------
    # SAUVEGARDE
    # --------------------------------------------------------

    local backup_file

    backup_file="${ACCOUNTS_FILE}.backup-$(date +%Y%m%d-%H%M%S)"

    cp -p "$ACCOUNTS_FILE" "$backup_file"

    echo
    echo -e "${GREEN}✅ Sauvegarde créée :${RESET}"
    echo "$backup_file"
    echo

    # --------------------------------------------------------
    # SUPPRESSION AVEC PYTHON
    # --------------------------------------------------------

    if python3 - "$ACCOUNTS_FILE" \
        "$REMOVE_ACCOUNT_ID" \
        "$REMOVE_ACCOUNT_LOCALE" <<'PY'

import json
import sys
import os
import tempfile

file_path = sys.argv[1]
account_id = sys.argv[2]
locale = sys.argv[3]

with open(file_path, "r", encoding="utf-8") as f:
    data = json.load(f)

accounts = data.get("Accounts")

if not isinstance(accounts, list):
    print("ERROR: structure AccountsSettings.json inattendue")
    sys.exit(2)

original_count = len(accounts)

def account_matches(account):
    if not isinstance(account, dict):
        return False

    aid = str(account.get("AccountId", ""))
    loc = str(account.get("Locale", ""))

    return (
        aid.lower() == account_id.lower()
        and loc.lower() == locale.lower()
    )

new_accounts = [
    account
    for account in accounts
    if not account_matches(account)
]

if len(new_accounts) == original_count:
    print("ERROR: compte introuvable")
    sys.exit(3)

data["Accounts"] = new_accounts

directory = os.path.dirname(file_path)

fd, temp_path = tempfile.mkstemp(
    prefix=".AccountsSettings.",
    suffix=".tmp",
    dir=directory
)

try:
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        json.dump(
            data,
            f,
            ensure_ascii=False,
            indent=2
        )
        f.write("\n")

    os.replace(temp_path, file_path)

except Exception:
    try:
        os.unlink(temp_path)
    except OSError:
        pass
    raise

print("OK")

PY
    then

        echo
        echo -e "${GREEN}✅ Compte supprimé de Libation.${RESET}"
        echo

    else

        echo
        echo -e "${RED}❌ Impossible de supprimer le compte.${RESET}"
        echo
        echo -e "${YELLOW}La sauvegarde est disponible ici :${RESET}"
        echo "$backup_file"
        echo

        read -rp "Entrée pour continuer..."
        return
    fi

    # --------------------------------------------------------
    # RECHARGEMENT
    # --------------------------------------------------------

    load_accounts

    # --------------------------------------------------------
    # SI LE COMPTE ACTUEL A ÉTÉ SUPPRIMÉ
    # --------------------------------------------------------

    if [[ "${SELECTED_ACCOUNT:-}" == "$REMOVE_ACCOUNT_ID" ]]; then
        SELECTED_ACCOUNT=""
    fi

    echo
    echo "=============================================="
    echo "          COMPTES RESTANTS"
    echo "=============================================="
    echo

    if (( ACCOUNT_COUNT == 0 )); then

        echo -e "${YELLOW}Aucun compte configuré.${RESET}"

    else

        for ((i=1; i<=ACCOUNT_COUNT; i++)); do
            echo "$i. ${ACCOUNT_IDS[$i]}"
        done

    fi

    echo

    read -rp "Entrée pour continuer..."
}

# ------------------------------------------------------------
# GESTION DES COMPTES
# ------------------------------------------------------------

account_manager() {

    while true; do

        clear 2>/dev/null || true

        load_accounts

        echo
        echo "=============================================="
        echo "              COMPTES AUDIBLE"
        echo "=============================================="
        echo

        if (( ACCOUNT_COUNT == 0 )); then

            echo -e "${YELLOW}Aucun compte Audible configuré.${RESET}"
            echo

        else

            for ((i=1; i<=ACCOUNT_COUNT; i++)); do

                echo -e "${CYAN}${i}. ${ACCOUNT_IDS[$i]}${RESET}"

                if [[ -n "${ACCOUNT_NAMES[$i]}" ]]; then
                    echo "   Nom    : ${ACCOUNT_NAMES[$i]}"
                fi

                echo "   Locale : ${ACCOUNT_LOCALES[$i]}"

                if [[ "${ACCOUNT_AUTH[$i]}" == "yes" ]]; then
                    echo -e "   Auth   : ${GREEN}connecté${RESET}"
                else
                    echo -e "   Auth   : ${RED}non connecté${RESET}"
                fi

                echo
            done

        fi

        echo "----------------------------------------------"
        echo
        echo "  [N°] Changer de compte"
        echo "  [A]   Ajouter un compte"
        echo "  [S]   Supprimer un compte"
        echo "  [Q]   Quitter"
        echo

        read -rp "Choix : " account_choice

        case "$account_choice" in

            [0-9]*)

                if [[ "$account_choice" =~ ^[0-9]+$ ]] &&
                   (( account_choice >= 1 && account_choice <= ACCOUNT_COUNT )); then

                    SELECTED_ACCOUNT="${ACCOUNT_IDS[$account_choice]}"

                    echo
                    echo -e "${GREEN}✅ Compte sélectionné : $SELECTED_ACCOUNT${RESET}"
                    echo

                    return 0

                else

                    echo
                    echo -e "${RED}❌ Choix invalide.${RESET}"
                    sleep 1
                fi
                ;;

            a|A)

                add_account
                ;;

            s|S)

                remove_account
                ;;

            q|Q)

                echo
                echo "👋 Fin du programme."
                echo
                exit 0
                ;;

            *)

                echo
                echo -e "${RED}❌ Choix invalide.${RESET}"
                sleep 1
                ;;
        esac

    done
}

# ------------------------------------------------------------
# LISTES DES LIVRES
# ------------------------------------------------------------

build_book_lists() {

    AVAILABLE_COUNT=0
    BLOCKED_COUNT=0

    AVAILABLE_ASINS=()
    AVAILABLE_TITLES=()
    AVAILABLE_AUTHORS=()
    AVAILABLE_STATUS=()

    BLOCKED_ASINS=()
    BLOCKED_TITLES=()
    BLOCKED_AUTHORS=()
    BLOCKED_STATUS=()

    while IFS=$'\t' read -r asin title author status is_plus; do

        [[ -z "$asin" ]] && continue

        AVAILABLE_COUNT=$((AVAILABLE_COUNT + 1))

        AVAILABLE_ASINS[$AVAILABLE_COUNT]="$asin"
        AVAILABLE_TITLES[$AVAILABLE_COUNT]="$title"
        AVAILABLE_AUTHORS[$AVAILABLE_COUNT]="$author"
        AVAILABLE_STATUS[$AVAILABLE_COUNT]="$status"

    done < <(

        jq -r \
            --arg account "$SELECTED_ACCOUNT" '

            .[]
            | select(.Account == $account)
            | select(
                ((.IsAudiblePlus // false) == false)
                or
                ((.BookStatus // "") == "Liberated")
                or
                ((.BookStatus // "") == "Downloaded")
              )
            | [
                (.AudibleProductId // ""),
                (.Title // "Titre inconnu"),
                (.AuthorNames // "Auteur inconnu"),
                (.BookStatus // "Inconnu"),
                ((.IsAudiblePlus // false) | tostring)
              ]
            | @tsv

        ' "$BOOKS_JSON"
    )

    while IFS=$'\t' read -r asin title author status is_plus; do

        [[ -z "$asin" ]] && continue

        BLOCKED_COUNT=$((BLOCKED_COUNT + 1))

        BLOCKED_ASINS[$BLOCKED_COUNT]="$asin"
        BLOCKED_TITLES[$BLOCKED_COUNT]="$title"
        BLOCKED_AUTHORS[$BLOCKED_COUNT]="$author"
        BLOCKED_STATUS[$BLOCKED_COUNT]="$status"

    done < <(

        jq -r \
            --arg account "$SELECTED_ACCOUNT" '

            .[]
            | select(.Account == $account)
            | select((.IsAudiblePlus // false) == true)
            | select(
                ((.BookStatus // "") != "Liberated")
                and
                ((.BookStatus // "") != "Downloaded")
              )
            | [
                (.AudibleProductId // ""),
                (.Title // "Titre inconnu"),
                (.AuthorNames // "Auteur inconnu"),
                (.BookStatus // "Inconnu"),
                ((.IsAudiblePlus // false) | tostring)
              ]
            | @tsv

        ' "$BOOKS_JSON"
    )
}

# ------------------------------------------------------------
# SCAN + EXPORT
# ------------------------------------------------------------

refresh_library() {

    echo
    echo "=============================================="
    echo "          SCAN DE LA BIBLIOTHÈQUE"
    echo "=============================================="
    echo

    echo -e "${CYAN}🔄 Scan du compte : $SELECTED_ACCOUNT${RESET}"
    echo

    local scan_log
    local scan_pid
    local scan_result

    scan_log="$(mktemp)"

    libationcli scan "$SELECTED_ACCOUNT" \
        >"$scan_log" 2>&1 &

    scan_pid=$!

    local spinner='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    local spinner_index=0
    local spinner_char

    while kill -0 "$scan_pid" 2>/dev/null; do

        spinner_char="${spinner:spinner_index:1}"

        printf "\r\033[K${CYAN}${spinner_char} Scan en cours...${RESET}"

        spinner_index=$(( (spinner_index + 1) % ${#spinner} ))

        sleep 0.12
    done

    wait "$scan_pid"
    scan_result=$?

    printf "\r\033[K"

    if [[ "$scan_result" -ne 0 ]]; then

        echo
        echo -e "${RED}❌ Le scan Libation a échoué.${RESET}"
        echo
        echo "Dernières informations :"
        tail -n 10 "$scan_log" 2>/dev/null
        echo

        rm -f "$scan_log"

        return 1
    fi

    rm -f "$scan_log"

    echo -e "${GREEN}✅ Scan terminé.${RESET}"
    echo

    echo -e "${CYAN}📦 Export de la bibliothèque...${RESET}"
    echo

    if ! libationcli export \
        --path "$BOOKS_JSON" \
        --json; then

        echo
        echo -e "${RED}❌ L'export de la bibliothèque a échoué.${RESET}"
        return 1
    fi

    if [[ ! -s "$BOOKS_JSON" ]]; then

        echo
        echo -e "${RED}❌ books_raw.json est vide.${RESET}"
        return 1
    fi

    build_book_lists

    echo
    echo -e "${GREEN}✅ Bibliothèque actualisée.${RESET}"
}

# ------------------------------------------------------------
# AFFICHAGE DE LA BIBLIOTHÈQUE
# ------------------------------------------------------------

show_books() {

    clear 2>/dev/null || true

    echo
    echo "=============================================================="
    echo "                    BIBLIOTHÈQUE AUDIBLE"
    echo "=============================================================="
    echo
    echo "Compte : $SELECTED_ACCOUNT"
    echo

    DISPLAY_NUMBER=0
    NUMBER_TO_ASIN=()

    echo -e "${GREEN}📚 TITRES DISPONIBLES${RESET}"
    echo

    if [[ "$AVAILABLE_COUNT" -eq 0 ]]; then

        echo "   Aucun titre disponible."
        echo

    else

        printf "%-4s %-65s %-30s %-15s\n" \
            "N°" "TITRE" "AUTEUR" "STATUT"

        printf "%-4s %-65s %-30s %-15s\n" \
            "----" \
            "-----------------------------------------------------------------" \
            "------------------------------" \
            "---------------"

        for ((i=1; i<=AVAILABLE_COUNT; i++)); do

            DISPLAY_NUMBER=$((DISPLAY_NUMBER + 1))

            NUMBER_TO_ASIN[$DISPLAY_NUMBER]="${AVAILABLE_ASINS[$i]}"

            title="${AVAILABLE_TITLES[$i]}"
            author="${AVAILABLE_AUTHORS[$i]}"
            status="${AVAILABLE_STATUS[$i]}"

            title="${title//$'\n'/ }"
            author="${author//$'\n'/ }"
            status="${status//$'\n'/ }"

            title="${title:0:65}"
            author="${author:0:30}"
            status="${status:0:15}"

            if [[ "$status" == "Liberated" ||
                  "$status" == "Downloaded" ]]
            then

                printf "${GREEN}%-4s %-65s %-30s %-15s${RESET}\n" \
                    "$DISPLAY_NUMBER" \
                    "$title" \
                    "$author" \
                    "Extrait"

            else

                printf "%-4s %-65s %-30s ${YELLOW}%-15s${RESET}\n" \
                    "$DISPLAY_NUMBER" \
                    "$title" \
                    "$author" \
                    "Non extrait"

            fi

        done
    fi

    echo

    echo -e "${RED}🚫 TITRES AUDIBLE BLOQUÉE${RESET}"
    echo

    if [[ "$BLOCKED_COUNT" -eq 0 ]]; then

        echo -e "${RED}   Aucun titre bloqué.${RESET}"
        echo

    else

        printf "${RED}%-65s %-30s %-15s${RESET}\n" \
            "TITRE" \
            "AUTEUR" \
            "STATUT"

        printf "${RED}%-65s %-30s %-15s${RESET}\n" \
            "-----------------------------------------------------------------" \
            "------------------------------" \
            "---------------"

        for ((i=1; i<=BLOCKED_COUNT; i++)); do

            title="${BLOCKED_TITLES[$i]}"
            author="${BLOCKED_AUTHORS[$i]}"

            title="${title//$'\n'/ }"
            author="${author//$'\n'/ }"

            title="${title:0:65}"
            author="${author:0:30}"

            printf "${RED}%-65s %-30s %-15s${RESET}\n" \
                "$title" \
                "$author" \
                "Bloqué"

        done
    fi

    echo
    echo "=============================================================="
    echo
    echo "  [N°]  Extraire un livre"
    echo "  [R]   Actualiser la bibliothèque"
    echo "  [C]   Changer de compte"
    echo "  [A]   Ajouter un compte"
    echo "  [S]   Supprimer un compte"
    echo "  [O]   Ouvrir le dossier Books"
    echo "  [Q]   Quitter"
    echo
}

# ------------------------------------------------------------
# ESPACE /TMP
# ------------------------------------------------------------

check_tmp_space() {

    local available_kb
    local available_gb

    available_kb="$(
        df -Pk /tmp |
        awk 'NR==2 {print $4}'
    )"

    if [[ -z "$available_kb" ]]; then
        USE_HOME_TEMP=false
        return 0
    fi

    available_gb=$((available_kb / 1024 / 1024))

    echo
    echo "Espace disponible dans /tmp : ${available_gb} Go"

    if (( available_gb < 5 )); then

        echo
        echo -e "${YELLOW}⚠️ ATTENTION : espace faible dans /tmp.${RESET}"
        echo
        echo "1) Continuer avec /tmp"
        echo "2) Utiliser temporairement HOME"
        echo "3) Nettoyer le temporaire Libation"
        echo "4) Annuler"
        echo

        while true; do

            read -rp "Choix [1-4] : " tmp_choice

            case "$tmp_choice" in

                1)
                    USE_HOME_TEMP=false
                    break
                    ;;

                2)
                    USE_HOME_TEMP=true
                    break
                    ;;

                3)
                    clean_libation_temp
                    echo
                    ;;

                4)
                    return 1
                    ;;

                *)
                    echo -e "${RED}❌ Choix invalide.${RESET}"
                    ;;
            esac

        done

    else

        USE_HOME_TEMP=false
    fi

    return 0
}

# ------------------------------------------------------------
# EXTRACTION
# ------------------------------------------------------------

extract_book() {

    local number="$1"
    local asin="${NUMBER_TO_ASIN[$number]}"

    if [[ -z "$asin" ]]; then

        echo
        echo -e "${RED}❌ Ce numéro ne correspond pas à un livre téléchargeable.${RESET}"
        echo

        read -rp "Entrée pour continuer..."
        return
    fi

    local title
    local author

    title="$(
        jq -r \
            --arg account "$SELECTED_ACCOUNT" \
            --arg asin "$asin" '
            .[]
            | select(
                .Account == $account
                and
                .AudibleProductId == $asin
              )
            | .Title // "Titre inconnu"
        ' "$BOOKS_JSON" |
        head -n 1
    )"

    author="$(
        jq -r \
            --arg account "$SELECTED_ACCOUNT" \
            --arg asin "$asin" '
            .[]
            | select(
                .Account == $account
                and
                .AudibleProductId == $asin
              )
            | .AuthorNames // "Auteur inconnu"
        ' "$BOOKS_JSON" |
        head -n 1
    )"

    echo
    echo "=============================================================="
    echo "                       EXTRACTION"
    echo "=============================================================="
    echo
    echo "Titre  : $title"
    echo "Auteur : $author"
    echo "ASIN   : $asin"
    echo

    check_tmp_space || {

        echo
        echo "Extraction annulée."
        read -rp "Entrée pour continuer..."
        return
    }

    local home_temp=""
    local logfile
    local start_ts
    local libation_exit

    if [[ "$USE_HOME_TEMP" == true ]]; then

        home_temp="$HOME/Audible-M4B/.libation-temp"

        rm -rf "$home_temp"
        mkdir -p "$home_temp"

        echo
        echo -e "${CYAN}📂 Temporaire utilisé pour cette extraction :${RESET}"
        echo "   $home_temp"
        echo
    fi

    start_ts="$(date +%s)"

    logfile="$LOG_DIR/${asin}_$(date +%Y%m%d_%H%M%S).log"

    echo -e "${CYAN}🔄 EXTRACTION EN COURS${RESET}"
    echo

    local extract_log
    local extract_pid
    local extract_result

    extract_log="$(mktemp)"

    local cmd=(
        libationcli
        liberate
        "$asin"
        -f
        -o
        "DownloadCoverArt=true"
    )

    if [[ "$USE_HOME_TEMP" == true ]]; then

        cmd+=(
            -o
            "InProgress=$home_temp"
        )
    fi

    "${cmd[@]}" >"$extract_log" 2>&1 &

    extract_pid=$!

    local spinner='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    local spinner_index=0
    local spinner_char

    while kill -0 "$extract_pid" 2>/dev/null; do

        spinner_char="${spinner:spinner_index:1}"

        printf "\r\033[K${CYAN}${spinner_char} Traitement ...${RESET}"

        spinner_index=$(( (spinner_index + 1) % ${#spinner} ))

        sleep 0.12
    done

    wait "$extract_pid"
    extract_result=$?

    printf "\r\033[K"

    cp "$extract_log" "$logfile" 2>/dev/null

    if grep -q "DownloadDecryptBook Completed" "$extract_log"; then

        echo -e "${GREEN}✅ EXTRACTION COMPLETE${RESET}"

    elif grep -q "DownloadDecryptBook Begin" "$extract_log"; then

        echo -e "${CYAN}🔄 EXTRACTION EN COURS${RESET}"

    fi

    if grep -q "Done\. All books have been processed" "$extract_log"; then

        echo -e "${GREEN}✅ Terminé. Tous les livres ont été traités.${RESET}"

    fi

    echo

    libation_exit="$extract_result"

    rm -f "$extract_log"

    echo "=============================================================="

    TARGET_M4B=""

    while IFS= read -r -d '' file; do

        [[ ! -f "$file" ]] && continue

        local file_mtime

        file_mtime="$(
            stat -c %Y "$file" 2>/dev/null || echo 0
        )"

        if (( file_mtime >= start_ts )); then

            TARGET_M4B="$file"
            break
        fi

    done < <(
        find "$BOOKS_DIR" \
            -type f \
            -iname "*${asin}*.m4b" \
            -print0 \
            2>/dev/null
    )

    if [[ -n "$TARGET_M4B" && -f "$TARGET_M4B" ]]; then

        echo
        echo -e "${GREEN}✅ EXTRACTION RÉUSSIE${RESET}"
        echo
        echo "Fichier :"
        echo "  $TARGET_M4B"
        echo

        local size

        size="$(du -h "$TARGET_M4B" | cut -f1)"

        echo "Taille : $size"
        echo

        local cover

        cover="$(
            find "$(dirname "$TARGET_M4B")" \
                -maxdepth 1 \
                -type f \
                \( \
                    -iname "*.jpg" \
                    -o -iname "*.jpeg" \
                    -o -iname "*.png" \
                \) \
                -print |
            head -n 1
        )"

        if [[ -n "$cover" ]]; then
            echo "Cover : $cover"
        fi

        echo
        echo "Chapitres : gérés par Libation"
        echo "Métadonnées : gérées par Libation"
        echo

        if [[ "$USE_HOME_TEMP" == true ]]; then

            echo -e "${CYAN}🧹 Nettoyage du temporaire HOME...${RESET}"

            rm -rf -- "$home_temp"

            echo -e "${GREEN}✅ Temporaire supprimé.${RESET}"

        else

            clean_libation_temp
        fi

        local output_dir

        output_dir="$(dirname "$TARGET_M4B")"

        echo
        echo -e "${CYAN}📂 Ouverture du dossier de sortie...${RESET}"
        echo "$output_dir"
        echo

        if command -v xdg-open >/dev/null 2>&1; then

            xdg-open "$output_dir" >/dev/null 2>&1 &

        elif command -v gio >/dev/null 2>&1; then

            gio open "$output_dir" >/dev/null 2>&1 &

        fi

    else

        echo
        echo -e "${RED}❌ EXTRACTION ÉCHOUÉE${RESET}"
        echo
        echo "Aucun M4B correspondant à cet ASIN n'a été trouvé :"
        echo
        echo "  $asin"
        echo
        echo "Code retour Libation : $libation_exit"
        echo
        echo "Journal :"
        echo "  $logfile"
        echo

        if grep -qi "Decrypt failed" "$logfile"; then
            echo -e "${RED}⚠️ Libation indique : Decrypt failed${RESET}"
            echo
        fi

        if grep -qi "Content license denied" "$logfile"; then
            echo -e "${RED}⚠️ Licence Audible refusée.${RESET}"
            echo
        fi

        if grep -qi "license.*denied" "$logfile"; then
            echo -e "${RED}⚠️ Problème de licence Audible détecté.${RESET}"
            echo
        fi

        if grep -qi "disk quota exceeded" "$logfile"; then
            echo -e "${RED}⚠️ Problème d'espace disque détecté.${RESET}"
            echo
        fi

        if [[ "$USE_HOME_TEMP" == true ]]; then

            echo -e "${CYAN}🧹 Nettoyage du temporaire HOME...${RESET}"

            rm -rf -- "$home_temp"

            echo -e "${GREEN}✅ Temporaire supprimé.${RESET}"

        else

            clean_libation_temp
        fi
    fi

    echo
    read -rp "Entrée pour revenir à la liste..."
}

# ------------------------------------------------------------
# OUVRIR BOOKS
# ------------------------------------------------------------

open_books_folder() {

    if [[ ! -d "$BOOKS_DIR" ]]; then

        echo
        echo -e "${RED}❌ Dossier Books introuvable.${RESET}"
        echo

        read -rp "Entrée pour continuer..."
        return
    fi

    echo
    echo "📂 $BOOKS_DIR"
    echo

    if command -v xdg-open >/dev/null 2>&1; then

        xdg-open "$BOOKS_DIR" >/dev/null 2>&1 &

    elif command -v gio >/dev/null 2>&1; then

        gio open "$BOOKS_DIR" >/dev/null 2>&1 &

    else

        echo "❌ Impossible d'ouvrir le dossier automatiquement."
    fi

    sleep 1
}

# ------------------------------------------------------------
# MENU PRINCIPAL
# ------------------------------------------------------------

main_menu() {

    while true; do

        show_books

        read -rp "Choix : " choice

        case "$choice" in

            [0-9]*)

                if [[ "$choice" =~ ^[0-9]+$ ]]; then

                    if [[ -n "${NUMBER_TO_ASIN[$choice]:-}" ]]; then

                        extract_book "$choice"

                    else

                        echo
                        echo -e "${RED}❌ Ce numéro n'est pas un titre téléchargeable.${RESET}"
                        echo
                        sleep 1
                    fi

                else

                    echo
                    echo -e "${RED}❌ Choix invalide.${RESET}"
                    sleep 1
                fi
                ;;

            r|R)

                refresh_library
                sleep 1
                ;;

            c|C)

                account_manager

                if [[ -n "$SELECTED_ACCOUNT" ]]; then
                    refresh_library
                fi

                sleep 1
                ;;

            a|A)

                add_account

                load_accounts

                if [[ -z "$SELECTED_ACCOUNT" && "$ACCOUNT_COUNT" -gt 0 ]]; then
                    account_manager
                    refresh_library
                fi

                sleep 1
                ;;

            s|S)

                remove_account

                if [[ -z "$SELECTED_ACCOUNT" ]]; then

                    if (( ACCOUNT_COUNT > 0 )); then
                        account_manager
                        refresh_library
                    else
                        echo
                        echo -e "${YELLOW}⚠️ Aucun compte Audible disponible.${RESET}"
                        echo
                        sleep 1
                    fi

                else

                    sleep 1
                fi
                ;;

            o|O)

                open_books_folder
                ;;

            q|Q)

                echo
                echo "👋 Fin du programme."
                echo
                exit 0
                ;;

            *)

                echo
                echo -e "${RED}❌ Choix invalide.${RESET}"
                sleep 1
                ;;
        esac

    done
}

# ------------------------------------------------------------
# DEMARRAGE
# ------------------------------------------------------------

check_dependencies

get_accounts_file || true

get_books_dir

load_accounts

# ------------------------------------------------------------
# PREMIER LANCEMENT / GESTION DES COMPTES
# ------------------------------------------------------------

account_manager

# ------------------------------------------------------------
# SCAN INITIAL
# ------------------------------------------------------------

if ! refresh_library; then

    echo
    echo -e "${RED}❌ Impossible de charger la bibliothèque.${RESET}"
    echo

    read -rp "Entrée pour quitter..."

    exit 1
fi

# ------------------------------------------------------------
# MENU
# ------------------------------------------------------------

main_menu
