#!/bin/bash
# ranger.sh - déplacement des fichiers dans leur dossier de catégorie

# Renvoie un chemin libre (photo.jpg -> photo-1.jpg ...).
# Positionne COLLISION=1 si un renommage a été nécessaire.
# Attention : appeler SANS $(...) pour conserver COLLISION (voir cmd_ranger).
destination_libre() {
    local dossier="$1" nom="$2"
    local base ext i=1
    COLLISION=0
    DEST="$dossier/$nom"
    [[ ! -e "$DEST" && ! -L "$DEST" ]] && return

    COLLISION=1
    if [[ "$nom" == *.* && "${nom%.*}" != "" ]]; then
        base="${nom%.*}"; ext=".${nom##*.}"
    else
        base="$nom"; ext=""
    fi
    while [[ -e "$dossier/$base-$i$ext" || -L "$dossier/$base-$i$ext" ]]; do
        i=$(( i + 1 ))
    done
    DEST="$dossier/$base-$i$ext"
}

cmd_ranger() {
    local simulation=0
    if [[ "${1:-}" == "-n" ]]; then simulation=1; shift; fi
    local dir="${1:-}"
    [[ -d "$dir" ]] || erreur "dossier invalide : '$dir'"
    dir="$(cd "$dir" && pwd)"
    charger_types

    local f nom cat dest_dir rel_dest horodatage subdir premier dossier_categorie count=0 nb_dossiers=0
    declare -A dossiers_utilises
    horodatage=$(date +%Y%m%d-%H%M%S)

    while IFS= read -r -d '' f; do
        nom="$(basename "$f")"
        cat=$(categorie_de "$nom")
        dest_dir="$dir/$cat"

        destination_libre "$dest_dir" "$nom"
        rel_dest="$cat/$(basename "$DEST")"

        if (( simulation )); then
            if (( COLLISION )); then
                printf '[simulation] %s -> %s (un fichier du même nom existe déjà)\n' "$nom" "$rel_dest"
            else
                printf '[simulation] %s -> %s\n' "$nom" "$rel_dest"
            fi
        else
            mkdir -p -- "$dest_dir" || erreur "impossible de créer $dest_dir"
            if mv -n -- "$f" "$DEST"; then
                journaliser "MOVE" "$f" "$DEST"
            else
                echo "Échec du déplacement de $nom" >&2
                continue
            fi
        fi
        if [[ -z "${dossiers_utilises[$cat]:-}" ]]; then
            dossiers_utilises[$cat]=1
            nb_dossiers=$(( nb_dossiers + 1 ))
        fi
        count=$(( count + 1 ))
    done < <(lister_fichiers_recursif "$dir")

    if (( simulation )); then
        printf 'Simulation terminée : %d fichier(s) seraient déplacé(s), aucun fichier modifié.\n' "$count"
    else
        while IFS= read -r -d '' subdir; do
            premier="${subdir#"$dir"}"
            premier="${premier#/}"
            premier="${premier%%/*}"
            dossier_categorie=0
            for cat in "${CATEGORIES[@]}" "$AUTRES"; do
                if [[ "$premier" == "$cat" ]]; then
                    dossier_categorie=1
                    break
                fi
            done
            (( dossier_categorie )) && continue
            rmdir --ignore-fail-on-non-empty -- "$subdir" \
                || erreur "impossible de supprimer le dossier vide $subdir"
        done < <(find "$dir" -depth -mindepth 1 -type d -print0)
        printf '%d fichier(s) déplacé(s) dans %d dossier(s).\n' "$count" "$nb_dossiers"
    fi
}