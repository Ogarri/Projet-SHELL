#!/bin/sh
# Rôle : afficher et vider la corbeille Rangetout.
# Usage : charger ce fichier depuis bin/rangetout.sh.

compter_fich_corb(){
    [ $# -ne 1 ] && echo "Invalid number of parameter" >&2 && return 1
    [ -z "$1" ] && echo "Parameter cannot be empty" >&2 && return 1
    [ ! -d "$1" ] && echo "Directory not found" >&2 && return 1

    nb_fichiers=$(find "$1" -maxdepth 1 -type f | wc -l)
    echo "$nb_fichiers"
    return 0
}

taille_corbeille(){
    [ $# -ne 1 ] && echo "Invalid number of parameter" >&2 && return 1
    [ -z "$1" ] && echo "Parameter cannot be empty" >&2 && return 1
    [ ! -d "$1" ] && echo "Directory not found" >&2 && return 1

    liste_fich=$(find "$1" -type f)
    taille_total=0
    if [ -n "$liste_fich" ]
    then
        nb_lignes=$(echo "$liste_fich" | wc -l)
        i=1
        while [ "$i" -le "$nb_lignes" ]
        do
            fich=$(echo "$liste_fich" | head -n "$i" | tail -n 1)
            i=$((i+1))
            [ -z "$fich" ] && continue
            taille=$(stat -c %s -- "$fich")
            taille_total=$((taille_total + taille))
        done
    fi
    mo "$taille_total"
    return 0
}

afficher_corbeille(){
    [ $# -ne 1 ] && echo "Invalid number of parameter" >&2 && return 1
    [ -z "$1" ] && echo "Parameter cannot be empty" >&2 && return 1
    [ ! -d "$1" ] && echo "Directory not found" >&2 && return 1
    nb=$(compter_fich_corb "$1") || return 1
    taille=$(taille_corbeille "$1") || return 1
    echo "Contenu de la corbeille : $nb fichier(s), $taille"
    return 0

}
vider_corbeille(){
    [ $# -ne 1 ] && echo "Invalid number of parameter" >&2 && return 1
    [ -z "$1" ] && echo "Parameter cannot be empty" >&2 && return 1
    [ ! -d "$1" ] && echo "Directory not found" >&2 && return 1
    nb=$(compter_fich_corb "$1") || return 1
    if [ "$nb" -eq 0 ]
    then
        echo "La corbeille est vide."
        return 0
    fi
    printf "Vider définitivement la corbeille (%s fichiers) ? (o/n) " "$nb"
    read -r reponse
    if [ "$reponse" = "o" ] || [ "$reponse" = "O" ]
    then
        echec=0
        liste_fich=$(find "$1" -type f)
        nb_lignes=$(echo "$liste_fich" | wc -l)
        i=1
        while [ "$i" -le "$nb_lignes" ]
        do
            fich=$(echo "$liste_fich" | head -n "$i" | tail -n 1)
            i=$((i+1))
            [ -z "$fich" ] && continue
            if rm -f -- "$fich"; then
                journaliser "DELETE" "$fich" "$fich"
            else
                echo "Erreur : impossible de supprimer $fich" >&2
                echec=1
            fi
        done
        [ "$echec" -eq 0 ] && echo "Corbeille vidée"
        return "$echec"
    else
        echo "Suppression de la corbeille annulée"
    fi
    return 0
}

cmd_corbeille(){
    mkdir -p "$CORBEILLE" || { echo "Impossible de créer la corbeille $CORBEILLE" >&2 && return 1; }
    if [ $# -eq 0 ]
    then
        afficher_corbeille "$CORBEILLE"
    elif [ $# -eq 1 ] && [ "$1" = "vider" ]
    then
        vider_corbeille "$CORBEILLE"
    else
        echo "Argument invalide pour corbeille : $*" >&2
        return 1
    fi
}