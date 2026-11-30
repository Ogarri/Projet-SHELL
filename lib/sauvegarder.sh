#!/bin/sh
# Rôle : créer une archive du dossier et appliquer la rotation des sauvegardes.
# Usage : rangetout.sh sauvegarder DOSSIER DESTINATION NB_A_CONSERVER

cmd_sauvegarder() {
    [ $# -eq 3 ] || erreur "usage : sauvegarder <dossier> <destination> <nb_a_conserver>"
    local source="$1" destination="$2" nombre="$3"
    [ -d "$source" ] || erreur "dossier source invalide : '$source'"
    [ -n "$destination" ] || erreur "destination vide"
    case "$nombre" in
        ''|*[!0-9]*) erreur "le nombre à conserver doit être un entier positif" ;;
    esac
    nombre="${nombre#"${nombre%%[!0]*}"}"
    [ -n "$nombre" ] || erreur "le nombre à conserver doit être un entier positif"

    source=$(realpath -e -- "$source") || erreur "impossible de résoudre le dossier source"
    destination=$(realpath -m -- "$destination") || erreur "impossible de résoudre la destination"
    [ "$source" != / ] || erreur "la destination doit être située hors du dossier source"
    case "$destination" in
        "$source"|"$source"/*) erreur "la destination doit être située hors du dossier source" ;;
    esac
    mkdir -p -- "$destination" || erreur "impossible de créer $destination"

    local nom parent date_archive archive suffixe=0 fd octets taille_archive
    nom=$(basename -- "$source")
    parent=$(dirname -- "$source")
    date_archive=$(date +%Y-%m-%d_%Hh%M) || erreur "impossible de déterminer la date"
    archive="$destination/${nom}_${date_archive}.tar.gz"

    while [ -e "$archive" ] || [ -L "$archive" ]; do
        suffixe=$((suffixe + 1))
        archive="$destination/${nom}_${date_archive}-${suffixe}.tar.gz"
    done

    if ! tar -czf "$archive" -C "$parent" -- "$nom"; then
        rm -f -- "$archive" 2>/dev/null || echo "Erreur : impossible de supprimer $archive" >&2
        erreur "échec de la création de l'archive"
    fi

    octets=$(taille "$archive") || erreur "impossible de mesurer $archive"
    taille_archive=$(mo "$octets") || erreur "impossible de formater la taille"
    printf 'Archive créée : %s (%s)\n' "$archive" "$taille_archive"

    local fichier reste suffixe_archive tmpfile liste_triee conserves=1 supprimes=0
    tmpfile=$(mktemp "$destination/.rangetout-tri-XXXXXXXX") || erreur "impossible de préparer la rotation"
    liste_triee=$(mktemp "$destination/.rangetout-tri-XXXXXXXX") || {
        rm -- "$tmpfile" || echo "Erreur : impossible de supprimer $tmpfile" >&2
        erreur "impossible de préparer la rotation"
    }

    for fichier in "$destination"/* "$destination"/.[!.]* "$destination"/..?*; do
        [ -f "$fichier" ] && [ ! -L "$fichier" ] && [ "$fichier" != "$archive" ] || continue
        reste="${fichier##*/}"
        case "$reste" in
            "$nom"_*) ;;
            *) continue ;;
        esac
        reste="${reste#"$nom"_}"
        case "$reste" in
            [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]_[0-9][0-9]h[0-9][0-9].tar.gz) ;;
            [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]_[0-9][0-9]h[0-9][0-9]-[1-9]*.tar.gz)
                suffixe_archive="${reste#????????????????-}"
                suffixe_archive="${suffixe_archive%.tar.gz}"
                case "$suffixe_archive" in *[!0-9]*) continue ;; esac
                ;;
            *) continue ;;
        esac
        printf '%s\n' "$reste" >> "$tmpfile" || {
            rm -- "$tmpfile" "$liste_triee" || echo "Erreur : impossible de supprimer les fichiers temporaires" >&2
            erreur "impossible de préparer la rotation"
        }
    done

    if ! LC_ALL=C sort -Vr "$tmpfile" > "$liste_triee"; then
        rm -- "$tmpfile" "$liste_triee" || echo "Erreur : impossible de supprimer les fichiers temporaires" >&2
        erreur "impossible de trier les archives ; aucune rotation effectuée"
    fi
    if [ -s "$liste_triee" ]; then
        while IFS= read -r reste; do
            fichier="$destination/${nom}_$reste"
            if [ "$conserves" = "$nombre" ]; then
                rm -f -- "$fichier" || {
                    rm -- "$tmpfile" "$liste_triee" || echo "Erreur : impossible de supprimer les fichiers temporaires" >&2
                    erreur "impossible de supprimer $fichier ; rotation interrompue"
                }
                supprimes=$((supprimes + 1))
            else
                conserves=$((conserves + 1))
            fi
        done < "$liste_triee"
    fi
    rm -- "$tmpfile" "$liste_triee" || erreur "impossible de supprimer les fichiers temporaires"
    printf 'Rotation : %d ancienne(s) archive(s) supprimée(s), %d conservée(s)\n' "$supprimes" "$conserves"
}
