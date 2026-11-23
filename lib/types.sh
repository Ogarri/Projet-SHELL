#!/bin/bash
# types.sh - lecture de data/types.conf et résolution des catégories

declare -A EXT2CAT
CATEGORIES=()

charger_types() {
    [[ -r "$CONF" ]] || erreur "fichier de configuration introuvable : $CONF"
    local ligne cat exts e
    while IFS= read -r ligne || [[ -n "$ligne" ]]; do
        ligne="${ligne%$'\r'}"
        [[ -z "$ligne" || "$ligne" == \#* ]] && continue
        cat="${ligne%%:*}"
        exts="${ligne#*:}"
        CATEGORIES+=("$cat")
        for e in $exts; do
            EXT2CAT["${e,,}"]="$cat"
        done
    done < "$CONF"
}

# Catégorie d'un nom de fichier d'après son extension
categorie_de() {
    local nom="$1" ext
    if [[ "$nom" == *.* && "${nom%.*}" != "" ]]; then
        ext="${nom##*.}"
        ext="${ext,,}"
        echo "${EXT2CAT[$ext]:-$AUTRES}"
    else
        echo "$AUTRES"
    fi
}