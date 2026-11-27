#!/usr/bin/env bash
set -Eeuo pipefail
IFS=$'\n\t'

VERSION="3.3.2"
APP="XinyxCreation - Gestionnaire MP3 vers M4B v${VERSION}"

ROOT_DIR="${M4B_ROOT_DIR:-$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)}"

STATUS_FILE=".m4b_manager_status"

RED=$'\033[31m'
GREEN=$'\033[32m'
YELLOW=$'\033[33m'
CYAN=$'\033[36m'
BOLD=$'\033[1m'
RESET=$'\033[0m'

required() {
  command -v "$1" >/dev/null 2>&1 || {
    echo "Erreur : la commande '$1' est absente."
    exit 1
  }
}

for cmd in ffmpeg ffprobe find sort sed awk realpath; do
  required "$cmd"
done

trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

sanitize_filename() {
  local s="$1"
  s=${s//\//-}
  s=${s//:/ -}
  s=${s//$'\n'/ }
  s=${s//$'\r'/ }
  printf '%s' "$s" | sed -E 's/[[:space:]]+/ /g; s/^[[:space:]]+//; s/[[:space:]]+$//'
}

ask_default() {
  local label="$1"
  local default="${2:-}"
  local answer

  if [[ -n "$default" ]]; then
    read -r -p "$label [$default] : " answer
    printf '%s' "$(trim "${answer:-$default}")"
  else
    while :; do
      read -r -p "$label : " answer
      answer="$(trim "$answer")"
      [[ -n "$answer" ]] && {
        printf '%s' "$answer"
        return
      }
      echo "Cette valeur est obligatoire." >&2
    done
  fi
}

ask_yes_no() {
  local question="$1"
  local default="${2:-n}"
  local answer

  while :; do
    read -r -p "$question (o/n) [$default] : " answer
    answer="${answer:-$default}"
    case "${answer,,}" in
      o|oui) return 0 ;;
      n|non) return 1 ;;
      *) echo "Réponds par o ou n." ;;
    esac
  done
}

get_tag() {
  local file="$1"
  local tag="$2"
  ffprobe -v error \
    -show_entries "format_tags=${tag}" \
    -of default=noprint_wrappers=1:nokey=1 \
    -- "$file" 2>/dev/null | head -n1 || true
}

has_cover() {
  local file="$1"
  local probe_output

  probe_output="$(
    ffprobe -v error \
      -show_entries stream_disposition=attached_pic \
      -of default=noprint_wrappers=1:nokey=0 \
      -- "$file" 2>/dev/null
  )" || return 1

  [[ "$probe_output" == *"attached_pic=1"* ]]
}

duration_seconds() {
  ffprobe -v error -show_entries format=duration \
    -of default=nw=1:nk=1 -- "$1" 2>/dev/null || echo 0
}

duration_text() {
  local seconds total h m s
  seconds="$(duration_seconds "$1")"
  total="${seconds%.*}"
  [[ "$total" =~ ^[0-9]+$ ]] || total=0
  h=$((total / 3600))
  m=$(((total % 3600) / 60))
  s=$((total % 60))
  printf '%02d h %02d min %02d s' "$h" "$m" "$s"
}

chapter_count() {
  ffprobe -v error -show_chapters -of csv=p=0 -- "$1" 2>/dev/null | wc -l
}

escape_ffmetadata() {
  local s="$1"
  s=${s//\\/\\\\}
  s=${s//=/\\=}
  s=${s//;/\\;}
  s=${s//#/\\#}
  s=${s//$'\n'/ }
  printf '%s' "$s"
}

chapter_title_from_file() {
  local file="$1"
  local number="$2"
  local base="${file##*/}"
  base="${base%.*}"

  if [[ "$base" =~ [[:space:]]-[[:space:]]Ch([0-9]{1,4})$ ]]; then
    printf 'Chapitre %03d' "$((10#${BASH_REMATCH[1]}))"
    return
  fi

  if [[ "$base" =~ (--|[_-])([0-9]{3,5})$ ]]; then
    printf 'Chapitre %03d' "$((10#${BASH_REMATCH[2]}))"
    return
  fi

  local clean="$base"
  clean="$(printf '%s' "$clean" | sed -E 's/^[[:space:]]*[0-9]+[[:space:]]*[-._)]*[[:space:]]*//')"
  clean="$(trim "$clean")"

  case "${clean,,}" in
    epilogue) clean="Épilogue" ;;
    prologue) clean="Prologue" ;;
    remerciement|remerciements) clean="Remerciements" ;;
    introduction) clean="Introduction" ;;
    avant-propos|avant\ propos) clean="Avant-propos" ;;
  esac

  if [[ -z "$clean" || ( "$clean" == "$base" && "$base" =~ ^[0-9]+$ ) ]]; then
    printf 'Chapitre %03d' "$number"
  else
    printf '%s' "$clean"
  fi
}

find_external_cover_source() {
  local media_file="${1:-}"
  local dir="."
  local stem=""
  local candidate

  if [[ -n "$media_file" ]]; then
    dir="$(dirname -- "$media_file")"
    stem="$(basename -- "${media_file%.*}")"
  fi

  # Priorité aux noms de couverture explicites présents dans le dossier.
  for candidate in \
    cover.jpg cover.jpeg cover.png cover.webp \
    folder.jpg folder.jpeg folder.png folder.webp \
    front.jpg front.jpeg front.png front.webp \
    couverture.jpg couverture.jpeg couverture.png couverture.webp
  do
    [[ -f "$dir/$candidate" ]] && { printf '%s' "$dir/$candidate"; return 0; }
  done

  # Puis une image portant le même nom que le média.
  if [[ -n "$stem" ]]; then
    for candidate in jpg jpeg png webp; do
      [[ -f "$dir/$stem.$candidate" ]] && { printf '%s' "$dir/$stem.$candidate"; return 0; }
    done
  fi

  # Enfin, première image trouvée dans le dossier.
  while IFS= read -r -d '' candidate; do
    printf '%s' "$candidate"
    return 0
  done < <(find "$dir" -maxdepth 1 -type f \
    \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \) \
    ! -name '.xinyx_cover_*' -print0 | sort -z -V)

  return 1
}

find_cover_source() {
  local media_file="$1"
  local candidate

  # Toujours préférer une image séparée à une couverture intégrée au MP3/M4B.
  if candidate="$(find_external_cover_source "$media_file")"; then
    printf '%s' "$candidate"
    return 0
  fi

  # En secours seulement : chercher une couverture intégrée dans les MP3.
  while IFS= read -r -d '' candidate; do
    if has_cover "$candidate"; then
      printf '%s' "$candidate"
      return 0
    fi
  done < <(find "$(dirname -- "$media_file")" -maxdepth 1 -type f -iname '*.mp3' -print0 | sort -z -V)

  return 1
}

extract_cover() {
  local source="$1"
  local output="$2"

  case "${source,,}" in
    *.jpg|*.jpeg|*.png|*.webp)
      ffmpeg -hide_banner -loglevel error -y -i "$source" -frames:v 1 "$output"
      ;;
    *)
      ffmpeg -hide_banner -loglevel error -y -i "$source" -map 0:v:0 -frames:v 1 "$output"
      ;;
  esac
}

status_get() {
  local folder="$1"
  local key="$2"
  local file="$folder/$STATUS_FILE"

  [[ -f "$file" ]] || return 0
  sed -n "s/^${key}=//p" "$file" | tail -n1
}

status_set_many() {
  local folder="$1"
  shift
  local file="$folder/$STATUS_FILE"
  local tmp="${file}.tmp.$$"
  local key value

  if [[ -f "$file" ]]; then
    cp -- "$file" "$tmp"
  else
    : > "$tmp"
  fi

  while (( $# >= 2 )); do
    key="$1"
    value="$2"
    shift 2
    sed -i "/^${key}=/d" "$tmp"
    printf '%s=%s\n' "$key" "$value" >> "$tmp"
  done

  mv -f -- "$tmp" "$file"
}

write_book_status() {
  local folder="$1"
  local converted="$2"
  local analyzed="$3"
  local title="$4"
  local author="$5"
  local series="$6"
  local volume="$7"
  local chapters="$8"
  local duration="$9"
  local m4b="${10}"
  local conversion_date="${11}"
  local analysis_date="${12}"

  status_set_many "$folder" \
    "titre" "$title" \
    "auteur" "$author" \
    "serie" "$series" \
    "tome" "$volume" \
    "chapitres" "$chapters" \
    "duree" "$duration" \
    "converti" "$converted" \
    "analyse" "$analyzed" \
    "m4b" "$m4b" \
    "date_conversion" "$conversion_date" \
    "date_analyse" "$analysis_date"
}

update_analysis_status() {
  local folder="$1"
  local file="$2"
  local title author album track chapters duration converted conversion_date

  title="$(get_tag "$file" title)"
  author="$(get_tag "$file" artist)"
  album="$(get_tag "$file" album)"
  track="$(get_tag "$file" track)"
  track="${track%%/*}"
  chapters="$(chapter_count "$file")"
  duration="$(duration_text "$file")"
  converted="$(status_get "$folder" "converti")"
  conversion_date="$(status_get "$folder" "date_conversion")"

  write_book_status \
    "$folder" \
    "${converted:-non}" \
    "oui" \
    "$title" \
    "$author" \
    "$album" \
    "$track" \
    "$chapters" \
    "$duration" \
    "$(basename "$file")" \
    "$conversion_date" \
    "$(date '+%Y-%m-%d %H:%M:%S')"
}


# ---------------------------------------------------------------------------
# Informations communes au mode Conversion et au mode Analyse.
# Toute modification du nommage ou des métadonnées se fait ici une seule fois.
# ---------------------------------------------------------------------------

collect_book_info() {
  local default_title="${1:-}"
  local default_author="${2:-}"
  local default_series="${3:-}"
  local default_volume="${4:-}"
  local default_is_series="n"

  default_volume="${default_volume%%/*}"
  default_volume="${default_volume%%[[:space:]]*}"

  [[ -n "$default_series" || -n "$default_volume" ]] && default_is_series="o"

  BOOK_TITLE="$(ask_default "Titre du livre" "$default_title")"
  BOOK_AUTHOR="$(ask_default "Auteur" "$default_author")"

  BOOK_IS_SERIES="non"
  BOOK_SERIES=""
  BOOK_VOLUME=""

  if ask_yes_no "Le livre appartient-il à une série ?" "$default_is_series"; then
    BOOK_IS_SERIES="oui"
    BOOK_SERIES="$(ask_default "Nom de la série" "$default_series")"

    while :; do
      BOOK_VOLUME="$(ask_default "Numéro du tome" "$default_volume")"
      [[ "$BOOK_VOLUME" =~ ^[0-9]+$ ]] && break
      echo "Le tome doit être un nombre entier."
      default_volume=""
    done
  fi

  BOOK_TITLE="$(sanitize_filename "$BOOK_TITLE")"
  BOOK_AUTHOR="$(sanitize_filename "$BOOK_AUTHOR")"
  BOOK_SERIES="$(sanitize_filename "$BOOK_SERIES")"

  if [[ "$BOOK_IS_SERIES" == "oui" ]]; then
    printf -v BOOK_VOLUME_FORMATTED '%02d' "$((10#$BOOK_VOLUME))"
    BOOK_BASE_NAME="${BOOK_AUTHOR} - ${BOOK_SERIES} - T${BOOK_VOLUME_FORMATTED} - ${BOOK_TITLE}"
  else
    BOOK_VOLUME_FORMATTED=""
    BOOK_BASE_NAME="${BOOK_AUTHOR} - ${BOOK_TITLE}"
  fi

  BOOK_OUTPUT="${BOOK_BASE_NAME}.m4b"
}

build_common_metadata_args() {
  COMMON_METADATA_ARGS=(
    -metadata title="$BOOK_TITLE"
    -metadata artist="$BOOK_AUTHOR"
    -metadata album_artist="$BOOK_AUTHOR"
    -metadata genre="Audiobook"
    -metadata comment="Créé avec XinyxCreation M4B Manager v${VERSION}"
  )

  if [[ "$BOOK_IS_SERIES" == "oui" ]]; then
    COMMON_METADATA_ARGS+=(
      -metadata album="$BOOK_SERIES"
      -metadata track="$BOOK_VOLUME"
      -metadata disc="$BOOK_VOLUME"
    )
  else
    COMMON_METADATA_ARGS+=(
      -metadata album=
      -metadata track=
      -metadata disc=
    )
  fi
}

show_final_summary() {
  local action="$1"
  local file="$2"
  local cover="$3"
  local chapters="$4"

  echo
  echo "========================================="
  echo " $action terminée"
  echo "========================================="
  echo "Livre       : $BOOK_TITLE"
  echo "Auteur      : $BOOK_AUTHOR"

  if [[ "$BOOK_IS_SERIES" == "oui" ]]; then
    echo "Série       : $BOOK_SERIES"
    echo "Tome        : $BOOK_VOLUME"
  fi

  echo "Chapitres   : $chapters"
  echo "Durée       : $(duration_text "$file")"
  echo "Couverture  : $cover"
  echo "Encoder     : $(get_tag "$file" encoder)"
  echo "Commentaire : $(get_tag "$file" comment)"
  echo "Fichier     : $file"
}


validate_m4b() {
  local file="$1"
  [[ -s "$file" ]] || return 1
  ffprobe -v error -show_entries format=duration \
    -of default=nw=1:nk=1 -- "$file" 2>/dev/null |
    awk '($1+0)>0 {ok=1} END {exit !ok}'
}

# Écriture finale commune aux deux modes.
# kind=mp3 : source = liste concat, chapters_source = fichier ffmetadata
# kind=m4b : source = M4B existant, chapters_source inutilisé
write_final_m4b() {
  local kind="$1"
  local source="$2"
  local chapters_source="$3"
  local cover_source="$4"
  local final_output="$5"
  local audio_codec="$6"
  local final_dir temp_output
  local cover_mode="Non"
  local -a cmd

  final_dir="$(dirname -- "$final_output")"
  temp_output="${final_dir}/.xinyx_reprise.m4b"

  # Si le fichier de reprise est lui-même la source, utiliser un second temporaire.
  if [[ "$(realpath -m -- "$source")" == "$(realpath -m -- "$temp_output")" ]]; then
    temp_output="${final_dir}/.xinyx_reprise_nouveau.m4b"
  fi

  build_common_metadata_args

  if [[ -n "$cover_source" && -s "$cover_source" ]]; then
    cover_mode="Oui"
  fi

  if [[ "$kind" == "mp3" ]]; then
    cmd=(ffmpeg -hide_banner -y
      -f concat -safe 0 -i "$source"
      -f ffmetadata -i "$chapters_source"
    )

    if [[ "$cover_mode" == "Oui" ]]; then
      cmd+=(
        -i "$cover_source"
        -map 0:a:0
        -map 2:v:0
        -map_chapters 1
        -c:a "$audio_codec"
      )
      [[ "$audio_codec" == "aac" ]] && cmd+=(-b:a 96k)
      cmd+=(
        -c:v mjpeg
        -disposition:v:0 attached_pic
        -metadata:s:v:0 title="Couverture"
        -metadata:s:v:0 comment="Cover (front)"
      )
    else
      cmd+=(
        -map 0:a:0
        -map_chapters 1
        -c:a "$audio_codec"
      )
      [[ "$audio_codec" == "aac" ]] && cmd+=(-b:a 96k)
      cmd+=(-vn)
    fi
  else
    cmd=(ffmpeg -hide_banner -y -i "$source")

    if [[ "$cover_mode" == "Oui" && "$(realpath -m -- "$cover_source")" != "$(realpath -m -- "$source")" ]]; then
      cmd+=(
        -i "$cover_source"
        -map 0:a:0
        -map 1:v:0
        -map_chapters 0
        -c:a copy
        -c:v mjpeg
        -disposition:v:0 attached_pic
        -metadata:s:v:0 title="Couverture"
        -metadata:s:v:0 comment="Cover (front)"
      )
    else
      cmd+=(
        -map 0:a:0
        -map 0:v?
        -map_chapters 0
        -c:a copy
        -c:v copy
      )
      [[ "$cover_mode" == "Oui" ]] && cmd+=(-disposition:v:0 attached_pic)
    fi
  fi

  cmd+=("${COMMON_METADATA_ARGS[@]}" \
      -movflags +faststart \
      "$temp_output")

  if ! "${cmd[@]}"; then
    echo "Erreur : FFmpeg n'a pas terminé correctement."
    echo "Fichier temporaire conservé : $temp_output"
    return 1
  fi

  if ! validate_m4b "$temp_output"; then
    echo "Erreur : le fichier temporaire est invalide."
    echo "Fichier temporaire conservé : $temp_output"
    return 1
  fi

  if [[ "$(get_tag "$temp_output" title)" != "$BOOK_TITLE" ]]; then
    echo "Erreur : le titre n'a pas été correctement écrit."
    echo "Fichier temporaire conservé : $temp_output"
    return 1
  fi

  if [[ "$(get_tag "$temp_output" artist)" != "$BOOK_AUTHOR" ]]; then
    echo "Erreur : l'auteur n'a pas été correctement écrit."
    echo "Fichier temporaire conservé : $temp_output"
    return 1
  fi

  if [[ "$cover_mode" == "Oui" ]] && ! has_cover "$temp_output"; then
    echo "Avertissement : la couverture n'a pas été intégrée."
    echo "Le M4B sera tout de même conservé."
    FINAL_COVER_STATE="Non"
  else
    FINAL_COVER_STATE="$cover_mode"
  fi

  # Si le fichier final est exactement le fichier sélectionné comme source,
  # le remplacement est automatique.
  local source_abs final_abs
  source_abs="$(realpath -m -- "$source")"
  final_abs="$(realpath -m -- "$final_output")"

  if [[ -e "$final_output" && "$source_abs" != "$final_abs" ]]; then
    if ! ask_yes_no "Le fichier '$final_output' existe déjà. Le remplacer ?" "o"; then
      echo "Fichier temporaire conservé : $temp_output"
      return 1
    fi
  fi

  mv -f -- "$temp_output" "$final_output"

  # Nettoyer l'éventuel second fichier de reprise après succès.
  rm -f -- "${final_dir}/.xinyx_reprise_nouveau.m4b"
  return 0
}

select_valid_m4b_in_folder() {
  local folder="$1"
  local remembered candidate
  local -a valid_files=()

  remembered="$(status_get "$folder" "m4b")"
  if [[ -n "$remembered" && -f "$folder/$remembered" ]] && validate_m4b "$folder/$remembered"; then
    printf '%s' "$folder/$remembered"
    return 0
  fi

  while IFS= read -r -d '' candidate; do
    if validate_m4b "$candidate"; then
      valid_files+=("$candidate")
    else
      echo "${YELLOW}Fichier M4B invalide ignoré : $(basename "$candidate")${RESET}" >&2
    fi
  done < <(find "$folder" -maxdepth 1 -type f -iname '*.m4b' ! -name '.xinyx_reprise*.m4b' -print0 | sort -z -V)

  case "${#valid_files[@]}" in
    0) return 1 ;;
    1) printf '%s' "${valid_files[0]}"; return 0 ;;
  esac

  echo "Plusieurs M4B valides sont présents :" >&2
  local i choice
  for i in "${!valid_files[@]}"; do
    printf '%d) %s\n' "$((i+1))" "$(basename "${valid_files[$i]}")" >&2
  done
  while :; do
    read -r -p "Fichier à analyser : " choice </dev/tty
    [[ "$choice" =~ ^[0-9]+$ ]] &&
      (( choice >= 1 && choice <= ${#valid_files[@]} )) && {
        printf '%s' "${valid_files[$((choice-1))]}"
        return 0
      }
    echo "Choix invalide." >&2
  done
}

convert_folder() {
  local folder="$1"
  local oldpwd="$PWD"
  local list=".xinyx_liste.txt"
  local meta=".xinyx_chapitres.ffmetadata"
  local cover=".xinyx_couverture.jpg"
  local title_default author_default series_default volume_default output first duration duration_ms start_ms end_ms chapter
  local resume_file=".xinyx_reprise.m4b"
  local cover_state="Non"
  local old_analyzed old_analysis_date verified_title verified_author
  local -a mp3s new_names

  cd "$folder"

  cleanup_convert() {
    rm -f -- "$list" "$meta" "$cover"
  }
  trap cleanup_convert RETURN

  mapfile -d '' mp3s < <(find . -maxdepth 1 -type f -iname '*.mp3' -print0 | sort -z -V)

  if (( ${#mp3s[@]} == 0 )); then
    echo "Aucun MP3 trouvé dans ce dossier."
    cd "$oldpwd"
    return 1
  fi

  first="${mp3s[0]}"

  title_default="$(get_tag "$first" title)"
  author_default="$(get_tag "$first" artist)"
  series_default=""
  volume_default=""

  if [[ "${title_default,,}" =~ ^(chapitre|chapter|prologue|epilogue|épilogue)[[:space:]]*[0-9]*$ ]]; then
    title_default=""
  fi

  # Après un échec, reprendre automatiquement les métadonnées du M4B temporaire.
  if [[ -s "$resume_file" ]]; then
    local resume_title resume_author resume_series resume_volume
    resume_title="$(get_tag "$resume_file" title)"
    resume_author="$(get_tag "$resume_file" artist)"
    resume_series="$(get_tag "$resume_file" album)"
    resume_volume="$(get_tag "$resume_file" track)"
    resume_volume="${resume_volume%%/*}"

    if [[ -n "$resume_title" || -n "$resume_author" ]]; then
      title_default="${resume_title:-$title_default}"
      author_default="${resume_author:-$author_default}"
      series_default="$resume_series"
      volume_default="$resume_volume"
      echo
      echo "Reprise détectée : les métadonnées du précédent essai sont réutilisées."
      echo "  Fichier : $resume_file"
    fi
  fi

  echo
  echo "Métadonnées détectées :"
  echo "  Titre  : ${title_default:-non détecté}"
  echo "  Auteur : ${author_default:-non détecté}"
  [[ -n "$series_default" ]] && echo "  Série  : $series_default"
  [[ -n "$volume_default" ]] && echo "  Tome   : $volume_default"
  echo

  collect_book_info "$title_default" "$author_default" "$series_default" "$volume_default"
  output="$BOOK_OUTPUT"

  if [[ -e "$output" ]]; then
    if ask_yes_no "Le fichier '$output' existe déjà. Le remplacer ?" "n"; then
      rm -f -- "$output"
    else
      echo "Conversion annulée."
      cd "$oldpwd"
      return 1
    fi
  fi

  printf ';FFMETADATA1\n' > "$meta"
  printf 'title=%s\n' "$(escape_ffmetadata "$BOOK_TITLE")" >> "$meta"
  printf 'artist=%s\n' "$(escape_ffmetadata "$BOOK_AUTHOR")" >> "$meta"
  printf 'album_artist=%s\n' "$(escape_ffmetadata "$BOOK_AUTHOR")" >> "$meta"
  printf 'genre=Audiobook\n' >> "$meta"
  printf 'comment=%s\n' "$(escape_ffmetadata "Créé avec XinyxCreation M4B Manager v${VERSION}")" >> "$meta"

  if [[ "$BOOK_IS_SERIES" == "oui" ]]; then
    printf 'album=%s\n' "$(escape_ffmetadata "$BOOK_SERIES")" >> "$meta"
    printf 'track=%s\n' "$BOOK_VOLUME" >> "$meta"
    printf 'disc=%s\n' "$BOOK_VOLUME" >> "$meta"
  fi

  : > "$list"
  start_ms=0

  for i in "${!mp3s[@]}"; do
    file="${mp3s[$i]}"
    number=$((i + 1))
    duration="$(duration_seconds "$file")"

    [[ "$duration" =~ ^[0-9]+([.][0-9]+)?$ ]] || {
      echo "Durée illisible : $file"
      cd "$oldpwd"
      return 1
    }

    duration_ms="$(awk -v d="$duration" 'BEGIN { printf "%.0f", d * 1000 }')"
    end_ms=$((start_ms + duration_ms))
    chapter="$(chapter_title_from_file "$file" "$number")"

    {
      echo
      echo "[CHAPTER]"
      echo "TIMEBASE=1/1000"
      echo "START=$start_ms"
      echo "END=$end_ms"
      echo "title=$(escape_ffmetadata "$chapter")"
    } >> "$meta"

    printf "file '%s'\n" "$(realpath -- "$file" | sed "s/'/'\\\\''/g")" >> "$list"

    printf -v ch '%03d' "$number"
    new_names+=("${BOOK_BASE_NAME} - Ch${ch}.mp3")
    start_ms=$end_ms
  done

  # Couverture : utiliser d'abord un fichier image du dossier.
  local selected_cover=""
  if selected_cover="$(find_external_cover_source "$first")"; then
    if extract_cover "$selected_cover" "$cover" && [[ -s "$cover" ]]; then
      cover_state="Oui"
      echo "Couverture utilisée : $(basename -- "$selected_cover")"
    else
      echo "Avertissement : impossible de préparer l'image '$selected_cover'."
    fi
  fi

  # Aucun fichier image exploitable : extraire la couverture intégrée au premier MP3.
  if [[ "$cover_state" != "Oui" ]] && \
     ffmpeg -hide_banner -loglevel error -y \
       -i "$first" -map 0:v:0 -frames:v 1 "$cover" 2>/dev/null &&
     [[ -s "$cover" ]]; then
    cover_state="Oui"
    echo "Couverture extraite du premier MP3."
  fi

  echo
  echo "Conversion en AAC 96 kb/s..."

  if ! write_final_m4b "mp3" "$list" "$meta" "$([[ "$cover_state" == "Oui" ]] && printf '%s' "$cover")" "$output" "aac"; then
    echo "Erreur : la conversion a échoué."
    cd "$oldpwd"
    return 1
  fi

  cover_state="$FINAL_COVER_STATE"

  for i in "${!mp3s[@]}"; do
    target="./${new_names[$i]}"
    [[ "${mp3s[$i]}" == "$target" ]] && continue
    [[ -e "$target" ]] && {
      echo "Renommage impossible : '$target' existe déjà."
      cd "$oldpwd"
      return 1
    }
  done

  local -a temp_names
  for i in "${!mp3s[@]}"; do
    temp="./.xinyx_rename_${$}_${i}.mp3"
    mv -- "${mp3s[$i]}" "$temp"
    temp_names+=("$temp")
  done

  for i in "${!temp_names[@]}"; do
    mv -- "${temp_names[$i]}" "./${new_names[$i]}"
  done

  rm -f -- "$list" "$meta" "$cover"
  trap - RETURN

  old_analyzed="$(status_get "$folder" "analyse")"
  old_analysis_date="$(status_get "$folder" "date_analyse")"

  write_book_status     "$folder"     "oui"     "${old_analyzed:-non}"     "$BOOK_TITLE"     "$BOOK_AUTHOR"     "$BOOK_SERIES"     "$BOOK_VOLUME"     "${#mp3s[@]}"     "$(duration_text "$output")"     "$output"     "$(date '+%Y-%m-%d %H:%M:%S')"     "$old_analysis_date"

  show_final_summary "Conversion" "$output" "$cover_state" "${#mp3s[@]}"
  echo "Qualité     : AAC 96 kb/s"

  cd "$oldpwd"
  return 0
}

analyze_file() {
  local input="$1"
  local title artist album album_artist track disc encoder comment
  local output cover_tmp cover_source="" cover_before="Non" cover_after="Non"
  local manual_cover input_abs output_abs original_input

  original_input="$input"

  if ! validate_m4b "$input"; then
    echo "Erreur : '$input' n'est pas un M4B valide."
    return 1
  fi

  title="$(get_tag "$input" title)"
  artist="$(get_tag "$input" artist)"
  album="$(get_tag "$input" album)"
  album_artist="$(get_tag "$input" album_artist)"
  track="$(get_tag "$input" track)"
  disc="$(get_tag "$input" disc)"
  encoder="$(get_tag "$input" encoder)"
  comment="$(get_tag "$input" comment)"
  has_cover "$input" && cover_before="Oui"

  echo
  echo "============================================================"
  echo "Fichier : $input"
  echo "============================================================"
  echo "Titre         : ${title:-vide}"
  echo "Auteur        : ${artist:-vide}"
  echo "Album         : ${album:-vide}"
  echo "Album Artist  : ${album_artist:-vide}"
  echo "Track         : ${track:-vide}"
  echo "Disc          : ${disc:-vide}"
  echo "Chapitres     : $(chapter_count "$input")"
  echo "Durée         : $(duration_text "$input")"
  echo "Couverture    : $cover_before"
  echo "Encoder       : ${encoder:-vide}"
  echo "Commentaire   : ${comment:-vide}"
  echo

  if ! ask_yes_no "Modifier ou compléter ce fichier ?" "o"; then
    echo "Aucune modification demandée : fichier considéré comme valide."
    LAST_ANALYZED="$(realpath -- "$input")"
    return 0
  fi

  collect_book_info "$title" "$artist" "$album" "$track"
  output="$BOOK_OUTPUT"
  cover_tmp=".xinyx_cover_${$}.jpg"
  rm -f -- "$cover_tmp"

  if has_cover "$input"; then
    cover_source="$input"
  elif cover_source="$(find_cover_source "$input")"; then
    if extract_cover "$cover_source" "$cover_tmp" && [[ -s "$cover_tmp" ]]; then
      cover_source="$cover_tmp"
      echo "Couverture trouvée automatiquement."
    else
      cover_source=""
    fi
  fi

  if [[ -z "$cover_source" ]]; then
    read -r -p "Chemin d'une image JPG/PNG, ou Entrée sans couverture : " manual_cover
    manual_cover="$(trim "$manual_cover")"
    if [[ -n "$manual_cover" ]]; then
      [[ -f "$manual_cover" ]] || {
        echo "Image introuvable."
        return 1
      }
      extract_cover "$manual_cover" "$cover_tmp"
      cover_source="$cover_tmp"
    fi
  fi

  input_abs="$(realpath -m -- "$input")"
  output_abs="$(realpath -m -- "$output")"

  # Si le nom final est identique, write_final_m4b crée malgré tout un
  # fichier temporaire séparé avant le remplacement atomique.
  if ! write_final_m4b "m4b" "$input" "" "$cover_source" "$output" "copy"; then
    echo "Erreur : le nouveau fichier n'a pas été créé."
    rm -f -- "$cover_tmp"
    return 1
  fi

  rm -f -- "$cover_tmp"
  cover_after="$FINAL_COVER_STATE"

  # Suppression de l'ancien uniquement si le nom a réellement changé
  # et seulement après création + validation du nouveau fichier.
  if [[ "$input_abs" != "$output_abs" && -f "$original_input" ]]; then
    if ask_yes_no "Supprimer l'ancien M4B '$original_input' ?" "o"; then
      rm -f -- "$original_input"
    fi
  fi

  LAST_ANALYZED="$(realpath -- "$output")"
  show_final_summary "Modification" "$output" "$cover_after" "$(chapter_count "$output")"
  return 0
}

list_convert_targets() {
  CONVERT_TARGETS=()
  CONVERT_LABELS=()
  CONVERT_DONE=()

  while IFS= read -r -d '' folder; do
    has_mp3="0"
    [[ -n "$(find "$folder" -maxdepth 1 -type f -iname '*.mp3' -print -quit)" ]] && has_mp3="1"

    # Un dossier déjà converti reste visible grâce au fichier caché,
    # même si le M4B a ensuite été déplacé vers le serveur.
    if [[ "$has_mp3" == "1" || -f "$folder/$STATUS_FILE" ]]; then
      CONVERT_TARGETS+=("$folder")
      CONVERT_LABELS+=("$(basename "$folder")")

      if [[ "$(status_get "$folder" "converti")" == "oui" ]]; then
        CONVERT_DONE+=("1")
      else
        CONVERT_DONE+=("0")
      fi
    fi
  done < <(find "$ROOT_DIR" -mindepth 1 -maxdepth 1 -type d -print0 | sort -z -V)
}

list_analyze_targets() {
  ANALYZE_TARGETS=()
  ANALYZE_LABELS=()
  ANALYZE_TYPES=()
  ANALYZE_DONE=()

  local file folder

  while IFS= read -r -d '' file; do
    ANALYZE_TARGETS+=("$file")
    ANALYZE_LABELS+=("[RACINE] $(basename "$file")")
    ANALYZE_TYPES+=("file")

    if [[ -f "${file}.${STATUS_FILE}" ]]; then
      ANALYZE_DONE+=("1")
    else
      ANALYZE_DONE+=("0")
    fi
  done < <(find "$ROOT_DIR" -maxdepth 1 -type f -iname '*.m4b' -print0 | sort -z -V)

  while IFS= read -r -d '' folder; do
    has_m4b="0"
    has_mp3="0"
    [[ -n "$(find "$folder" -type f -iname '*.m4b' -print -quit)" ]] && has_m4b="1"
    [[ -n "$(find "$folder" -maxdepth 1 -type f -iname '*.mp3' -print -quit)" ]] && has_mp3="1"

    # Le dossier reste affiché si son marqueur existe, même après
    # déplacement du M4B. Les dossiers MP3 sans M4B sont aussi visibles
    # afin de proposer directement leur conversion.
    if [[ "$has_m4b" == "1" || "$has_mp3" == "1" || -f "$folder/$STATUS_FILE" ]]; then
      ANALYZE_TARGETS+=("$folder")
      ANALYZE_LABELS+=("$(basename "$folder")")

      if [[ "$has_m4b" == "1" ]]; then
        ANALYZE_TYPES+=("folder")
      else
        ANALYZE_TYPES+=("folder_no_m4b")
      fi

      if [[ "$(status_get "$folder" "analyse")" == "oui" ]]; then
        ANALYZE_DONE+=("1")
      else
        ANALYZE_DONE+=("0")
      fi
    fi
  done < <(find "$ROOT_DIR" -mindepth 1 -maxdepth 1 -type d -print0 | sort -z -V)
}

choose_from_list() {
  local title="$1"
  local targets_name="$2"
  local labels_name="$3"
  local done_name="$4"

  local -n targets_ref="$targets_name"
  local -n labels_ref="$labels_name"
  local -n done_ref="$done_name"

  local i choice color state

  echo
  echo "============================================================"
  echo " $title"
  echo "============================================================"
  echo

  for i in "${!targets_ref[@]}"; do
    if [[ "${done_ref[$i]}" == "1" ]]; then
      color="$GREEN"
      state="FAIT"
    else
      color="$RED"
      state="À FAIRE"
    fi

    printf "%s%2d) %-60s [%s]%s\n" \
      "$color" "$((i + 1))" "${labels_ref[$i]}" "$state" "$RESET"
  done

  echo
  echo " 0) Retour"
  echo

  while :; do
    read -r -p "Ton choix : " choice
    [[ "$choice" =~ ^[0-9]+$ ]] || {
      echo "Entre un numéro."
      continue
    }

    if (( choice == 0 )); then
      return 1
    fi

    if (( choice >= 1 && choice <= ${#targets_ref[@]} )); then
      SELECTED_INDEX=$((choice - 1))
      return 0
    fi

    echo "Choix invalide."
  done
}

conversion_menu() {
  while :; do
    list_convert_targets

    if (( ${#CONVERT_TARGETS[@]} == 0 )); then
      echo "Aucun sous-dossier contenant des MP3."
      return
    fi

    if ! choose_from_list \
      "Conversion MP3 → M4B" \
      CONVERT_TARGETS CONVERT_LABELS CONVERT_DONE; then
      return
    fi

    convert_folder "${CONVERT_TARGETS[$SELECTED_INDEX]}" || true

    if ! ask_yes_no "Convertir un autre dossier ?" "o"; then
      return
    fi
  done
}

analyze_menu() {
  while :; do
    list_analyze_targets

    if (( ${#ANALYZE_TARGETS[@]} == 0 )); then
      echo "Aucun fichier M4B trouvé."
      return
    fi

    if ! choose_from_list \
      "Analyse et vérification M4B" \
      ANALYZE_TARGETS ANALYZE_LABELS ANALYZE_DONE; then
      return
    fi

    target="${ANALYZE_TARGETS[$SELECTED_INDEX]}"
    type="${ANALYZE_TYPES[$SELECTED_INDEX]}"

    if [[ "$type" == "file" ]]; then
      oldpwd="$PWD"
      cd "$ROOT_DIR"

      if analyze_file "$target"; then
        root_status="${LAST_ANALYZED}.${STATUS_FILE}"
        root_title="$(get_tag "$LAST_ANALYZED" title)"
        root_author="$(get_tag "$LAST_ANALYZED" artist)"
        root_album="$(get_tag "$LAST_ANALYZED" album)"
        root_track="$(get_tag "$LAST_ANALYZED" track)"
        root_track="${root_track%%/*}"

        {
          echo "titre=$root_title"
          echo "auteur=$root_author"
          echo "serie=$root_album"
          echo "tome=$root_track"
          echo "chapitres=$(chapter_count "$LAST_ANALYZED")"
          echo "duree=$(duration_text "$LAST_ANALYZED")"
          echo "converti=non"
          echo "analyse=oui"
          echo "m4b=$(basename "$LAST_ANALYZED")"
          echo "date_conversion="
          echo "date_analyse=$(date '+%Y-%m-%d %H:%M:%S')"
        } > "$root_status"
      fi

      cd "$oldpwd"

    elif [[ "$type" == "folder_no_m4b" ]]; then
      echo
      echo "${YELLOW}Aucun fichier M4B n'est présent dans ce dossier.${RESET}"

      if find "$target" -maxdepth 1 -type f -iname '*.mp3' -print -quit | grep -q .; then
        if ask_yes_no "Des MP3 sont présents. Veux-tu convertir ce dossier maintenant ?" "o"; then
          if convert_folder "$target"; then
            echo
            if ask_yes_no "Conversion terminée. Analyser maintenant le nouveau M4B ?" "o"; then
              oldpwd="$PWD"
              cd "$target"
              success=0
              if file="$(select_valid_m4b_in_folder ".")"; then
                if analyze_file "$file"; then
                  ((success += 1))
                  update_analysis_status "." "$LAST_ANALYZED"
                fi
              fi
              cd "$oldpwd"

              if (( success > 0 )); then
                if ask_yes_no "Veux-tu analyser un autre dossier ?" "o"; then
                  continue
                else
                  return 0
                fi
              fi
            fi
          fi
        fi
      elif [[ -f "$target/$STATUS_FILE" && "$(status_get "$target" "analyse")" == "oui" ]]; then
        echo "${GREEN}Ce dossier est déjà marqué comme analysé grâce au fichier caché.${RESET}"
      else
        echo "Aucun MP3 disponible pour effectuer une conversion."
      fi

    else
      oldpwd="$PWD"
      cd "$target"

      success=0
      if file="$(select_valid_m4b_in_folder ".")"; then
        if analyze_file "$file"; then
          ((success += 1))
          update_analysis_status "." "$LAST_ANALYZED"
        fi
      else
        echo "Aucun M4B valide dans ce dossier."
      fi

      cd "$oldpwd"

      # Une seule analyse par sélection. Le fichier ne doit jamais être
      # retraité automatiquement après une réponse "n".
      if (( success > 0 )); then
        if ask_yes_no "Veux-tu analyser un autre dossier ?" "o"; then
          continue
        else
          return 0
        fi
      fi
    fi

    if ! ask_yes_no "Analyser un autre dossier ou fichier ?" "o"; then
      return
    fi
  done
}

main_menu() {
  local choice

  while :; do
    clear
    echo "============================================================"
    echo " $APP"
    echo "============================================================"
    echo
    echo "1) Convertir un dossier MP3 en M4B"
    echo "2) Analyser / corriger un M4B"
    echo "0) Quitter"
    echo

    read -r -p "Ton choix : " choice

    case "$choice" in
      1) conversion_menu ;;
      2) analyze_menu ;;
      0) break ;;
      *) echo "Choix invalide."; sleep 1 ;;
    esac
  done
}

main_menu

echo
echo "Fin du programme."
