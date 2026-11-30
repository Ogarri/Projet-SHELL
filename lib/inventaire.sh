#!/bin/sh
# Rôle : inventorier les fichiers d'un dossier et afficher un bilan.
# Usage : rangetout.sh inventaire DOSSIER

# Détermine la catégorie d'un fichier d'après son extension dans $CONF.
determiner_categorie() {
    nom_fichier=$1
    fichier_config=$2

    extension=""
    case "$nom_fichier" in
        *.*)
            if [ "${nom_fichier%.*}" != "" ]; then
                extension=${nom_fichier##*.}
            fi
            ;;
    esac
    extension=$(printf '%s' "$extension" | tr '[:upper:]' '[:lower:]')

    if [ -z "$extension" ] || [ ! -r "$fichier_config" ]; then
        echo "$AUTRES"
        return 0
    fi

    while IFS=: read -r cat liste_ext || [ -n "$cat" ]; do
        [ -z "$cat" ] && continue
        for e in $liste_ext; do
            if [ "$e" = "$extension" ]; then
                echo "$cat"
                return 0
            fi
        done
    done < "$fichier_config"

    echo "$AUTRES"
}

cmd_inventaire() {
    [ "$#" -eq 1 ] || erreur "usage : rangetout.sh inventaire <dossier>"
    dossier=$1
    fichier_config="$CONF"

    if [ -z "$dossier" ] || [ ! -d "$dossier" ]; then
        erreur "dossier invalide : '$dossier'"
    fi

    if [ ! -r "$fichier_config" ]; then
        erreur "fichier de configuration introuvable : $fichier_config"
    fi

    total_fichiers=0
    total_octets=0
    anciens_fichiers=0

    # Fichiers temporaires pour la liste, les catégories et le classement des tailles.
    liste_tmp=$(mktemp) || return 1
    cats_tmp=$(mktemp) || {
        rm -f "$liste_tmp"
        return 1
    }
    gros_tmp=$(mktemp) || {
        rm -f "$liste_tmp" "$cats_tmp"
        return 1
    }

    if ! find "$dossier" \( -type f -o -type l \) > "$liste_tmp"; then
        echo "Erreur : impossible de parcourir le dossier." >&2
        rm -f "$liste_tmp" "$cats_tmp" "$gros_tmp"
        return 1
    fi

    date_actuelle=$(date +%s) || {
        rm -f "$liste_tmp" "$cats_tmp" "$gros_tmp"
        return 1
    }
    limite=$((date_actuelle - JOURS_ANCIEN * 86400))

    # Parcours de tous les fichiers.
    while IFS= read -r fichier
    do
        nom=$(basename "$fichier")
        categorie=$(determiner_categorie "$nom" "$fichier_config")

        taille_f=$(taille "$fichier") || continue
        date_epoch=$(stat -c '%Y' -- "$fichier") || continue

        total_fichiers=$((total_fichiers + 1))
        total_octets=$((total_octets + taille_f))

        # Enregistrement pour le bilan par catégorie et le classement des tailles.
        printf '%s\t%s\n' "$categorie" "$taille_f" >> "$cats_tmp"
        printf '%s\t%s\n' "$taille_f" "$fichier" >> "$gros_tmp"

        # Vérification de l'ancienneté du fichier.
        if [ "$date_epoch" -lt "$limite" ]; then
            anciens_fichiers=$((anciens_fichiers + 1))
        fi

    done < "$liste_tmp"

    # Affichage du bilan par catégorie (dynamique depuis $CONF + $AUTRES).
    tabulation=$(printf '\t')
    categories=$(cut -d: -f1 "$fichier_config")

    for cat in $categories "$AUTRES"; do
        nb_cat=0
        taille_cat=0

        while IFS="$tabulation" read -r c t; do
            if [ "$c" = "$cat" ]; then
                nb_cat=$((nb_cat + 1))
                taille_cat=$((taille_cat + t))
            fi
        done < "$cats_tmp"

        echo "$cat : $nb_cat fichier(s) $(mo "$taille_cat")"
    done

    echo "Total : $total_fichiers fichier(s), $(mo "$total_octets")"

    # Recherche des trois fichiers les plus volumineux.
    if [ "$total_fichiers" -gt 0 ]; then
        nb_top=3
        [ "$total_fichiers" -lt 3 ] && nb_top="$total_fichiers"
        compteur=0

        sort -nr "$gros_tmp" | while IFS="$tabulation" read -r taille_f fichier
        do
            [ "$compteur" -ge 3 ] && break
            nom=$(basename "$fichier")

            if [ "$compteur" -eq 0 ]; then
                printf 'Les %d plus gros : %s (%s)' "$nb_top" "$nom" "$(mo "$taille_f")"
            else
                printf ', %s (%s)' "$nom" "$(mo "$taille_f")"
            fi

            compteur=$((compteur + 1))
        done
        echo
    fi

    # Nombre de fichiers modifiés il y a plus de 30 jours.
    echo "Fichiers de plus de $JOURS_ANCIEN jours : $anciens_fichiers"

    rm -f "$liste_tmp" "$cats_tmp" "$gros_tmp"
    return 0
}