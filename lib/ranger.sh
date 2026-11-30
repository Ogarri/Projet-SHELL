#!/bin/sh
# Rôle : déplacer les fichiers dans leur dossier de catégorie.
# Usage : rangetout.sh ranger [-n] DOSSIER

# Renvoie un chemin libre (photo.jpg -> photo-1.jpg ...).
# Positionne COLLISION=1 si un renommage a été nécessaire.
destination_libre() {
    local dossier="$1" nom="$2"
    local base ext i=1
    COLLISION=0
    DEST="$dossier/$nom"
    [ ! -e "$DEST" ] && [ ! -L "$DEST" ] && return

    COLLISION=1
    if [ "$nom" != "${nom%%.*}" ] && [ "${nom%.*}" != "" ]; then
        base="${nom%.*}"; ext=".${nom##*.}"
    else
        base="$nom"; ext=""
    fi
    while [ -e "$dossier/$base-$i$ext" ] || [ -L "$dossier/$base-$i$ext" ]; do
        i=$((i + 1))
    done
    DEST="$dossier/$base-$i$ext"
}

cmd_ranger() {
    local simulation=0
    if [ "${1:-}" = "-n" ]; then simulation=1; shift; fi
    [ "$#" -eq 1 ] || erreur "usage : rangetout.sh ranger [-n] <dossier>"
    local dir="${1:-}"
    [ -d "$dir" ] || erreur "dossier invalide : '$dir'"
    dir="$(cd "$dir" && pwd)"
    charger_types

    local f nom cat dest_dir rel_dest horodatage subdir premier dossier_categorie count=0 nb_dossiers=0 echec=0
    local tmpfile liste_fichiers dossiers_utilises_file
    tmpfile=$(mktemp) || erreur "impossible de créer un fichier temporaire"
    liste_fichiers=$(mktemp) || {
        rm -f "$tmpfile"
        erreur "impossible de créer un fichier temporaire"
    }
    dossiers_utilises_file=$(mktemp) || {
        rm -f "$tmpfile" "$liste_fichiers"
        erreur "impossible de créer un fichier temporaire"
    }
    horodatage=$(date +%Y%m%d-%H%M%S)

    if ! lister_fichiers_recursif "$dir" > "$tmpfile"; then
        rm -f "$tmpfile" "$liste_fichiers" "$dossiers_utilises_file"
        erreur "impossible de parcourir $dir"
    fi
    tr '\0' '\n' < "$tmpfile" > "$liste_fichiers" || {
        rm -f "$tmpfile" "$liste_fichiers" "$dossiers_utilises_file"
        erreur "impossible de préparer la liste des fichiers"
    }
    while IFS= read -r f; do
        [ -z "$f" ] && continue
        nom="$(basename "$f")"
        cat=$(categorie_de "$nom")
        dest_dir="$dir/$cat"

        destination_libre "$dest_dir" "$nom"
        rel_dest="$cat/$(basename "$DEST")"

        if [ "$simulation" -eq 1 ]; then
            if [ "$COLLISION" -eq 1 ]; then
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
                echec=1
                continue
            fi
        fi
        if ! grep -q "^$cat\$" "$dossiers_utilises_file" 2>/dev/null; then
            echo "$cat" >> "$dossiers_utilises_file"
            nb_dossiers=$((nb_dossiers + 1))
        fi
        count=$((count + 1))
    done < "$liste_fichiers"

    if [ "$simulation" -eq 1 ]; then
        printf 'Simulation terminée : %d fichier(s) seraient déplacé(s), aucun fichier modifié.\n' "$count"
    else
        find "$dir" -depth -mindepth 1 -type d > "$liste_fichiers" || {
            rm -f "$tmpfile" "$liste_fichiers" "$dossiers_utilises_file"
            erreur "impossible de parcourir les dossiers de $dir"
        }
        while IFS= read -r subdir; do
            premier="${subdir#"$dir"}"
            premier="${premier#/}"
            premier="${premier%%/*}"
            dossier_categorie=0
            for cat in $CATEGORIES "$AUTRES"; do
                [ "$premier" = "$cat" ] && {
                    dossier_categorie=1
                    break
                }
            done
            [ "$dossier_categorie" -eq 1 ] && continue
            rmdir --ignore-fail-on-non-empty -- "$subdir" \
                || erreur "impossible de supprimer le dossier vide $subdir"
        done < "$liste_fichiers"
        printf '%d fichier(s) déplacé(s) dans %d dossier(s).\n' "$count" "$nb_dossiers"
    fi
    rm -f "$tmpfile" "$liste_fichiers" "$dossiers_utilises_file"
    return "$echec"
}