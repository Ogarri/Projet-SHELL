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

    local f nom cat dest_dir rel_dest horodatage count=0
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
        dossiers_utilises[$cat]=1
        count=$(( count + 1 ))
    done < <(lister_fichiers_recursif "$dir")

    if (( simulation )); then
        printf 'Simulation terminée : %d fichier(s) seraient déplacé(s), aucun fichier modifié.\n' "$count"
    else
        # Supprimer les sous-dossiers vides (sauf les dossiers de catégorie)
        for subdir in "$dir"/*/ ; do
            [[ -d "$subdir" ]] || continue
            dirname=$(basename "$subdir")
            if [[ ! " ${CATEGORIES[@]} Autres " =~ " $dirname " ]]; then
                rmdir "$subdir" 2>/dev/null
            fi
        done
        printf '%d fichier(s) déplacé(s) dans %d dossier(s).\n' "$count" "${#dossiers_utilises[@]}"
    fi
}