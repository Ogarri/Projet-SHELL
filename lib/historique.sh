#!/bin/sh
# Rôle : enregistrer et afficher l'historique des opérations.
# Usage : charger ce fichier depuis bin/rangetout.sh.
journaliser() {
    [ $# -eq 3 ] || { echo "Erreur : journaliser attend une action, une source et une destination" >&2; return 1; }
    { [ -n "$1" ] && [ -n "$2" ] && [ -n "$3" ]; } || { echo "Erreur : paramètres vides pour journaliser" >&2; return 1; }
    action="$1" src="$2" dst="$3"
    printf '%s|%s|%s|%s\n' "$(date +%Y%m%d-%H%M%S)" "$action" "$src" "$dst" >> "$LOG" \
        || erreur "impossible d'écrire dans le journal $LOG"
}

formater_date() {
    #Permet d'afficher la date et l'heure au format JJ/MM/AAAA à HH:MM
    [ $# -eq 1 ] || { echo "Erreur : formater_date attend un horodatage" >&2; return 1; }
    case "$1" in
        [0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9][0-9][0-9]) ;;
        *) echo "Erreur : horodatage invalide : $1" >&2; return 1 ;;
    esac
    annee=$(echo "$1" | cut -c1-4)
    mois=$(echo "$1" | cut -c5-6)
    jour=$(echo "$1" | cut -c7-8)
    heure=$(echo "$1" | cut -c10-11)
    min=$(echo "$1" | cut -c12-13)
    echo "$jour/$mois/$annee à ${heure}h${min}"
}

trad_action() {
    #Permet d'afficher l'action au format demandé (Déplacé/Supprimé)
    [ $# -eq 1 ] || { echo "Erreur : trad_action attend une action" >&2; return 1; }
    if [ "$1" = "MOVE" ] 
    then
        echo "Déplacé"
        return 0
    elif [ "$1" = "DELETE" ]
    then
        echo "Supprimé"
        return 0
    fi
    echo "Erreur : action inconnue '$1'" >&2
    return 1
}

extraire_fichier() {
    #Permet d'afficher le fichier ainsi que son dossier parent fichier->dossier
    [ $# -ne 2 ] && echo "Erreur : extraire_fichier attend deux chemins" >&2 && return 1
    { [ -z "$1" ] || [ -z "$2" ]; } && echo "Erreur : chemin vide" >&2 && return 1
    nom_fichier=$(echo "$1" | rev | cut -d'/' -f 1 | rev)
    nom_dossier=$(echo "$2" | rev | cut -d'/' -f 2 | rev)
    echo "$nom_fichier -> $nom_dossier/"
}

extraire_chemin() {
    #Permet d'afficher le chemin vers un fichier
    [ $# -ne 1 ] && echo "Erreur : extraire_chemin attend un chemin" >&2 && return 1
    [ -z "$1" ] && echo "Erreur : chemin vide" >&2 && return 1

    echo "$1" | rev | cut -d'/' -f 2- | rev
}

afficher_historique() {
    #Fonction principale qui permet d'afficher l'historique 
    { [ $# -lt 1 ] || [ $# -gt 2 ]; } && echo "Erreur : affichage_historique attend un fichier journal et un dossier facultatif" >&2 && return 1
    [ -z "$1" ] && echo "Erreur : fichier journal vide" >&2 && return 1
    [ ! -f "$1" ] && echo "Erreur : fichier journal introuvable : $1" >&2 && return 1
    [ $# -eq 2 ] && [ -z "$2" ] && echo "Erreur : dossier de filtrage vide" >&2 && return 1
        
    #filtre pour se retrouver avec des chemins absolu
    filtre=""
    if [ $# -eq 2 ]
    then
        echo "Historique de $2"
        if [ -d "$2" ]
        then
            filtre=$(cd "$2" && pwd)
        else
            filtre=$(echo "$2" | sed 's:/*$::')
        fi
    fi

    nb_lignes=$(wc -l < "$1")
    i=1
    while [ "$i" -le "$nb_lignes" ]
    do
        ligne=$(head -n "$i" "$1" | tail -n 1)
        i=$((i + 1))
        [ -z "$ligne" ] && continue
        date_brute=$(echo "$ligne" | cut -d'|' -f 1)
        action_brute=$(echo "$ligne" | cut -d'|' -f 2)
        source=$(echo "$ligne" | cut -d'|' -f 3)
        dest=$(echo "$ligne" | cut -d'|' -f 4)
        date_fmt=$(formater_date "$date_brute") || {
            echo "Erreur : date invalide dans le journal : $date_brute" >&2
            return 1
        }
        action_fmt=$(trad_action "$action_brute") || return 1
        fichier_fmt=$(extraire_fichier "$source" "$dest")
        dossier_orig=$(extraire_chemin "$source")
        
        if [ $# -ne 2 ]
        then
            echo "$date_fmt   $action_fmt   $fichier_fmt [$dossier_orig]"
        elif [ "$dossier_orig" = "$filtre" ]
        then
            echo "$date_fmt   $action_fmt   $fichier_fmt"
        fi
    done
}