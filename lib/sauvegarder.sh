#!/bin/bash

cmd_sauvegarder() (
    [[ $# -eq 3 ]] || erreur "usage : sauvegarder <dossier> <destination> <nb_a_conserver>"
    local source="$1" destination="$2" nombre="$3"
    [[ -d "$source" ]] || erreur "dossier source invalide : '$source'"
    [[ -n "$destination" ]] || erreur "destination vide"
    [[ "$nombre" =~ ^[0-9]+$ && "$nombre" =~ [1-9] ]] \
        || erreur "le nombre à conserver doit être un entier positif"
    nombre="${nombre#"${nombre%%[!0]*}"}"

    source=$(realpath -e -- "$source") || erreur "impossible de résoudre le dossier source"
    destination=$(realpath -m -- "$destination") || erreur "impossible de résoudre la destination"
    [[ "$source" != / && "$destination" != "$source" && "$destination" != "$source/"* ]] \
        || erreur "la destination doit être située hors du dossier source"
    mkdir -p -- "$destination" || erreur "impossible de créer $destination"

    local nom parent date_archive archive suffixe=0 fd octets taille_archive
    nom=$(basename -- "$source")
    parent=$(dirname -- "$source")
    date_archive=$(date +%Y-%m-%d_%Hh%M) || erreur "impossible de déterminer la date"
    archive="$destination/${nom}_${date_archive}.tar.gz"

    set -o noclobber
    while ! { exec {fd}>"$archive"; } 2>/dev/null; do
        [[ -e "$archive" || -L "$archive" ]] || erreur "impossible de créer $archive"
        suffixe=$((suffixe + 1))
        archive="$destination/${nom}_${date_archive}-${suffixe}.tar.gz"
    done
    if ! tar -czf - -C "$parent" -- "$nom" >&"$fd"; then
        exec {fd}>&-
        rm -- "$archive" || echo "Erreur : impossible de supprimer $archive" >&2
        erreur "échec de la création de l'archive"
    fi
    exec {fd}>&-

    octets=$(taille "$archive") || erreur "impossible de mesurer $archive"
    taille_archive=$(mo "$octets") || erreur "impossible de formater la taille"
    printf 'Archive créée : %s (%s)\n' "$archive" "$taille_archive"

    local fichier reste liste conserves=1 supprimes=0
    local -a archives=()
    for fichier in "$destination"/* "$destination"/.[!.]* "$destination"/..?*; do
        [[ -f "$fichier" && ! -L "$fichier" && "$fichier" != "$archive" ]] || continue
        reste="${fichier##*/}"
        [[ "$reste" == "$nom"_* ]] || continue
        reste="${reste#"$nom"_}"
        [[ "$reste" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}_[0-9]{2}h[0-9]{2}(-[1-9][0-9]*)?\.tar\.gz$ ]] || continue
        archives+=("$fichier")
    done

    if [[ -n "${archives[0]:-}" ]]; then
        liste=$(mktemp "$destination/.rangetout-tri-XXXXXXXX") \
            || erreur "impossible de préparer la rotation"
        set -o pipefail
        if ! printf '%s\0' "${archives[@]}" | LC_ALL=C sort -zVr >| "$liste"; then
            rm -- "$liste" || echo "Erreur : impossible de supprimer $liste" >&2
            erreur "impossible de trier les archives ; aucune rotation effectuée"
        fi
        while IFS= read -r -d '' fichier; do
            if [[ "$conserves" == "$nombre" ]]; then
                if ! rm -- "$fichier"; then
                    rm -- "$liste" || echo "Erreur : impossible de supprimer $liste" >&2
                    erreur "impossible de supprimer $fichier ; rotation interrompue"
                fi
                supprimes=$((supprimes + 1))
            else
                conserves=$((conserves + 1))
            fi
        done < "$liste"
        rm -- "$liste" || erreur "impossible de supprimer $liste"
    fi
    printf 'Rotation : %d ancienne(s) archive(s) supprimée(s), %d conservée(s)\n' "$supprimes" "$conserves"
)
