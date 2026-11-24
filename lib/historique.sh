#!/bin/sh
#Bibliothèque de fonction permettant l'affichage de l'historique
journaliser() {
    local action="$1" src="$2" dst="$3"
    printf '%s|%s|%s|%s\n' "$(date +%Y%m%d-%H%M%S)" "$action" "$src" "$dst" >> "$LOG" \
        || erreur "impossible d'écrire dans le journal $LOG"
}

formater_date() {
    #Permet d'afficher la date et l'heure au format JJ/MM/AAAA à HH:MM
    [ $# -ne 1 ] && echo "Invalid number of parameter" >&2 && return 1
    annee=$(echo "$1" | cut -c1-4)
    mois=$(echo "$1" | cut -c5-6)
    jour=$(echo "$1" | cut -c7-8)
    heure=$(echo "$1" | cut -c10-11)
    min=$(echo "$1" | cut -c12-13)
    echo "$jour/$mois/$annee à ${heure}h${min}"
}

trad_action() {
    #Permet d'afficher l'action au format demandé (Déplacé/Supprimé)
    [ $# -ne 1 ] && echo "Invalid number of parameter" >&2 && return 1
    if [ "$1" = "MOVE" ] 
    then
        echo "Déplacé"
        return 0
    elif [ "$1" = "DELETE" ]
    then
        echo "Supprimé"
        return 0
    fi
    echo "Unknown action">&2
    return 1
}

extraire_fichier() {
    #Permet d'afficher le fichier ainsi que son dossier parent fichier->dossier
    [ $# -ne 2 ] && echo "Invalid number of parmaeter">&2 && return 1
    { [ -z "$1" ] || [ -z "$2" ]; } && echo "Parameter cannot be empty">&2 && return 1
    nom_fichier=$(echo "$1" | rev | cut -d'/' -f 1 | rev)
    nom_dossier=$(echo "$2" | rev | cut -d'/' -f 2 | rev)
    echo "$nom_fichier -> $nom_dossier/"
}

extraire_chemin() {
    #Permet d'afficher le chemin vers un fichier
    [ $# -ne 1 ]&& echo "Invalid number of parameter">&2 && return 1
    [ -z "$1" ] && echo "Parameter cannot be empty">&2 && return 1

    echo "$1" | rev | cut -d'/' -f 2- | rev
}

afficher_historique() {
    #Fonction principale qui permet d'afficher l'historique 
    { [ $# -lt 1 ] || [ $# -gt 2 ]; } && echo "Invalid number of parameter" >&2 && return 1
    [ -z "$1" ] && echo "Parameter cannot be empty" >&2 && return 1
    [ ! -f "$1" ] && echo "File not found" >&2 && return 1
    [ $# -eq 2 ] && [ -z "$2" ] && echo "Filter directory cannot be empty" >&2 && return 1
        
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
        date_fmt=$(formater_date "$date_brute")
        action_fmt=$(trad_action "$action_brute")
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