#!/bin/sh
# Rôle : lire data/types.conf et résoudre les catégories de fichiers.
# Usage : charger ce fichier depuis bin/rangetout.sh.

CATEGORIES=""
_ext2cat_keys=""
_ext2cat_values=""

charger_types() {
    [ -r "$CONF" ] || erreur "fichier de configuration introuvable : $CONF"
    local ligne cat exts e
    CATEGORIES=""
    _ext2cat_keys=""
    _ext2cat_values=""
    while IFS= read -r ligne || [ -n "$ligne" ]; do
        ligne=$(printf '%s' "$ligne" | tr -d '\r')
        [ -z "$ligne" ] || [ "$(printf '%.1s' "$ligne")" = "#" ] && continue
        cat="${ligne%%:*}"
        exts="${ligne#*:}"
        CATEGORIES="$CATEGORIES $cat"
        for e in $exts; do
            e_lower="$(printf '%s\n' "$e" | tr 'A-Z' 'a-z')"
            _ext2cat_keys="$_ext2cat_keys:$e_lower"
            _ext2cat_values="$_ext2cat_values:$cat"
        done
    done < "$CONF"
}

# Récupère la catégorie pour une extension
_get_category() {
    local ext="$1" cat_key cat_val
    local IFS=:
    set -- $_ext2cat_keys
    shift
    local i=1
    for cat_key; do
        [ "$cat_key" = "$ext" ] && {
            set -- $_ext2cat_values
            shift
            while [ "$i" -gt 1 ]; do
                shift
                i=$((i - 1))
            done
            echo "$1"
            return 0
        }
        i=$((i + 1))
    done
    echo "$AUTRES"
}

# Catégorie d'un nom de fichier d'après son extension
categorie_de() {
    local nom="$1" ext
    if [ "$nom" != "${nom%%.*}" ] && [ "${nom%.*}" != "" ]; then
        ext="${nom##*.}"
        ext="$(printf '%s\n' "$ext" | tr 'A-Z' 'a-z')"
        _get_category "$ext"
    else
        echo "$AUTRES"
    fi
}