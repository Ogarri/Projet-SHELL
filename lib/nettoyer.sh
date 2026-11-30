#!/bin/sh
# nettoyer.sh - détection des fichiers temporaires, vides ou anciens et déplacement à la corbeille

# Vérifie que la chaîne passée en paramètre est un entier positif
est_entier_positif() {
    case "$1" in
        ''|*[!0-9]*) return 1 ;;
        *) return 0 ;;
    esac
}

# Déplace (mv) un fichier vers $CORBEILLE sans écraser un fichier existant
mettre_a_la_corbeille() {
    fichier_source=$1

    [ -e "$fichier_source" ] || [ -L "$fichier_source" ] || return 1
    mkdir -p "$CORBEILLE" || return 1

    nom_base=$(basename "$fichier_source")
    destination="$CORBEILLE/$nom_base"

    # Évite d'écraser un fichier du même nom déjà présent dans la corbeille
    if [ -e "$destination" ] || [ -L "$destination" ]; then
        horodatage=$(date +%Y%m%d_%H%M%S)
        destination="$CORBEILLE/${horodatage}_$nom_base"
    fi

    # Déplacement réel (supprime l'original et le place dans la corbeille)
    mv -- "$fichier_source" "$destination"
}

# Point d'entrée : rangetout.sh nettoyer <dossier> [jours]
cmd_nettoyer() {
    dir="${1:-}"
    jours="${2:-}"

    [ -d "$dir" ] || erreur "dossier invalide : '$dir'"
    if [ "$#" -ge 2 ]; then
        est_entier_positif "$jours" || erreur "nombre de jours invalide : '$jours'"
        jours="${jours#"${jours%%[!0]*}"}"
        jours="${jours:-0}"
        date_actuelle=$(date +%s) || erreur "impossible de déterminer la date"
        limite=$((date_actuelle - jours * 86400))
    fi
    dir="$(cd "$dir" && pwd)"

    nb_tmp=0
    nb_vides=0
    nb_anciens=0
    total=0

    liste_tmp=$(mktemp) || return 1
    a_nettoyer_tmp=$(mktemp) || {
        rm -f "$liste_tmp"
        return 1
    }

    # Liste les fichiers (hors sous-dossiers de catégories) sans -print0 (compatible dash)
    find "$dir" \( -type f -o -type l \) > "$liste_tmp"
    while IFS= read -r f; do
        [ -z "$f" ] && continue
        nom=$(basename "$f")
        t=$(taille "$f") || continue
        deplacer=0

        case "$nom" in
            *.tmp)
                nb_tmp=$(( nb_tmp + 1 ))
                deplacer=1
                ;;
        esac

        if [ "$t" -eq 0 ]; then
            nb_vides=$(( nb_vides + 1 ))
            deplacer=1
        fi

        if [ -n "$jours" ]; then
            mod=$(stat -c %Y -- "$f") || continue
            if [ "$mod" -lt "$limite" ]; then
                nb_anciens=$(( nb_anciens + 1 ))
                deplacer=1
            fi
        fi

        if [ "$deplacer" -eq 1 ]; then
            printf '%s\n' "$f" >> "$a_nettoyer_tmp"
            total=$(( total + 1 ))
        fi
    done < "$liste_tmp"

    printf 'Fichiers temporaires : %d Fichiers vides : %d' "$nb_tmp" "$nb_vides"
    if [ -n "$jours" ]; then
        printf ' Fichiers de plus de %d jours : %d' "$jours" "$nb_anciens"
    fi
    printf '\n'

    if [ "$total" -eq 0 ]; then
        echo "Aucun fichier à nettoyer."
        rm -f "$liste_tmp" "$a_nettoyer_tmp"
        return 0
    fi

    printf 'Mettre ces %d fichier(s) à la corbeille ? (o/n) ' "$total"
    read -r reponse

    case "$reponse" in
        o|O|oui|OUI)
            deplaces=0
            octets_liberes=0
            while IFS= read -r f; do
                [ -z "$f" ] && continue
                t=$(taille "$f") || t=0
                if mettre_a_la_corbeille "$f"; then
                    deplaces=$(( deplaces + 1 ))
                    octets_liberes=$(( octets_liberes + t ))
                else
                    echo "Échec du déplacement de $(basename "$f")" >&2
                fi
            done < "$a_nettoyer_tmp"

            printf '%d fichier(s) déplacé(s) vers la corbeille, %s libérés.\n' \
                "$deplaces" "$(mo "$octets_liberes")"
            ;;
        *)
            echo "Nettoyage annulé."
            ;;
    esac

    rm -f "$liste_tmp" "$a_nettoyer_tmp"
    return 0
}