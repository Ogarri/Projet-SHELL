#!/bin/bash
# inventaire.sh - statistiques par catégorie

cmd_inventaire() {
    local dir="${1:-}"
    [[ -d "$dir" ]] || erreur "dossier invalide : '$dir'"
    charger_types

    declare -A nb taille_cat
    local cat f t total_nb=0 total_taille=0 anciens=0
    local limite=$(( $(date +%s) - JOURS_ANCIEN * 86400 ))
    local liste=()   # "taille<TAB>nom"

    for cat in "${CATEGORIES[@]}" "$AUTRES"; do
        nb[$cat]=0
        taille_cat[$cat]=0
    done

    while IFS= read -r -d '' f; do
        t=$(taille "$f")
        cat=$(categorie_de "$(basename "$f")")
        nb[$cat]=$(( ${nb[$cat]} + 1 ))
        taille_cat[$cat]=$(( ${taille_cat[$cat]} + t ))
        total_nb=$(( total_nb + 1 ))
        total_taille=$(( total_taille + t ))
        liste+=("$t"$'\t'"$(basename "$f")")
        (( $(stat -c %Y -- "$f") < limite )) && anciens=$(( anciens + 1 ))
    done < <(lister_fichiers "$dir")

    for cat in "${CATEGORIES[@]}" "$AUTRES"; do
        printf '%s : %d fichier(s) %s\n' "$cat" "${nb[$cat]}" "$(mo "${taille_cat[$cat]}")"
    done
    printf 'Total : %d fichier(s), %s\n' "$total_nb" "$(mo "$total_taille")"

    if (( total_nb > 0 )); then
        local top="" n sep=""
        while IFS=$'\t' read -r t n; do
            top+="$sep$n ($(mo "$t"))"
            sep=", "
        done < <(printf '%s\n' "${liste[@]}" | sort -t$'\t' -k1,1nr | head -n 3)
        local nb_top=$(( total_nb < 3 ? total_nb : 3 ))
        printf 'Les %d plus gros : %s\n' "$nb_top" "$top"
    fi
    printf 'Fichiers de plus de %d jours : %d\n' "$JOURS_ANCIEN" "$anciens"
}