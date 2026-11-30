#!/bin/bash
# nettoyer.sh - détection des fichiers temporaires, vides ou anciens et mise à la corbeille

# Vérifie que la chaîne passée en paramètre est un entier positif
est_entier_positif() {
    case "$1" in
        ''|*[!0-9]*) return 1 ;;
        *) return 0 ;;
    esac
}

# Point d'entrée : rangetout.sh nettoyer <dossier> [jours]
cmd_nettoyer() {
    local dir="${1:-}"
    local jours="${2:-$JOURS_ANCIEN}"

    [[ -d "$dir" ]] || erreur "dossier invalide : '$dir'"
    est_entier_positif "$jours" || erreur "nombre de jours invalide : '$jours'"
    dir="$(cd "$dir" && pwd)"

    local limite=$(( $(date +%s) - jours * 86400 ))
    local nb_tmp=0 nb_vides=0 nb_anciens=0
    local a_nettoyer=()
    local f nom t mod

    # Parcours des fichiers du dossier (hors sous-dossiers de catégories)
    while IFS= read -r -d '' f; do
        nom="$(basename "$f")"
        t=$(taille "$f")
        mod=$(stat -c %Y -- "$f")

        if [[ "$nom" == *.tmp ]]; then
            nb_tmp=$(( nb_tmp + 1 ))
            a_nettoyer+=("$f")
        elif (( t == 0 )); then
            nb_vides=$(( nb_vides + 1 ))
            a_nettoyer+=("$f")
        elif (( mod < limite )); then
            nb_anciens=$(( nb_anciens + 1 ))
            a_nettoyer+=("$f")
        fi
    done < <(lister_fichiers_recursif "$dir")

    local total=${#a_nettoyer[@]}

    printf 'Fichiers temporaires : %d Fichiers vides : %d Fichiers de plus de %d jours : %d\n' \
        "$nb_tmp" "$nb_vides" "$jours" "$nb_anciens"

    if (( total == 0 )); then
        echo "Aucun fichier à nettoyer."
        return 0
    fi

    printf 'Mettre ces %d fichier(s) à la corbeille ? (o/n) ' "$total"
    local reponse
    read -r reponse

    case "$reponse" in
        o|O|oui|OUI)
            local deplaces=0 octets_liberes=0
            for f in "${a_nettoyer[@]}"; do
                t=$(taille "$f")
                if mettre_a_la_corbeille "$f"; then
                    deplaces=$(( deplaces + 1 ))
                    octets_liberes=$(( octets_liberes + t ))
                else
                    echo "Échec de la mise à la corbeille de $(basename "$f")" >&2
                fi
            done
            printf '%d fichier(s) mis à la corbeille, %s libérés.\n' \
                "$deplaces" "$(mo "$octets_liberes")"
            ;;
        *)
            echo "Nettoyage annulé."
            ;;
    esac
}

mettre_a_la_corbeille() {
    local fichier="$1"
    [[ -e "$fichier" || -L "$fichier" ]] || return 1

    mkdir -p -- "$CORBEILLE" || erreur "impossible de créer la corbeille $CORBEILLE"
    local nom
    nom="$(basename "$fichier")"

    # Gestion des collisions de noms dans la corbeille (via ranger.sh)
    destination_libre "$CORBEILLE" "$nom"

    if mv -- "$fichier" "$DEST"; then
        journaliser "MOVE" "$fichier" "$DEST"
        return 0
    fi
    return 1
}