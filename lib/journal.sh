#!/bin/bash
# journal.sh - écriture du journal technique et traduction en clair

# journaliser <horodatage> <action> <source> <destination>
journaliser() {
    local action="$1" src="$2" dst="$3"
    printf '%s|%s|%s|%s\n' "$(date +%Y%m%d-%H%M%S)" "$action" "$src" "$dst" >> "$LOG" \
        || erreur "impossible d'écrire dans le journal $LOG"
}

cmd_historique() {
    local filtre="${1:-}"
    [[ -f "$LOG" ]] || { echo "Aucun historique."; return 0; }

    if [[ -n "$filtre" ]]; then
        [[ -d "$filtre" ]] || erreur "dossier invalide : '$filtre'"
        filtre="$(cd "$filtre" && pwd)"
        echo "Historique de $filtre"
    fi

    local ts action src dst d h date_fmt dossier_src nom cat_dir
    while IFS='|' read -r ts action src dst; do
        [[ -z "$ts" ]] && continue
        dossier_src="$(dirname "$src")"
        [[ -n "$filtre" && "$dossier_src" != "$filtre" ]] && continue

        d="${ts%%-*}"; h="${ts##*-}"
        date_fmt="${d:6:2}/${d:4:2}/${d:0:4} à ${h:0:2}h${h:2:2}"
        nom="$(basename "$src")"
        cat_dir="$(basename "$(dirname "$dst")")/"

        case "$action" in
            MOVE) action="Déplacé" ;;
        esac

        if [[ -n "$filtre" ]]; then
            printf '%s %s %s -> %s\n' "$date_fmt" "$action" "$nom" "$cat_dir"
        else
            printf '%s %s %s -> %s [%s]\n' "$date_fmt" "$action" "$nom" "$cat_dir" "$dossier_src"
        fi
    done < "$LOG"
}