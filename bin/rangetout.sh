#!/bin/bash
# rangetout.sh - point d'entrée : charge les modules et dispatche la commande

set -u

BASE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LIB_DIR="$BASE_DIR/lib"

for module in commun types historique inventaire ranger corbeille sauvegarder nettoyer; do
    # shellcheck source=/dev/null
    source "$LIB_DIR/$module.sh" || { echo "Erreur : module '$module' introuvable" >&2; exit 1; }
done

main() {
    [[ $# -ge 1 ]] || usage
    local commande="$1"; shift
    case "$commande" in
        inventaire)  cmd_inventaire "$@" ;;
        ranger)      cmd_ranger "$@" ;;
        sauvegarder) cmd_sauvegarder "$@" ;;
        historique)  afficher_historique "$BASE_DIR/rangetout.log" "$@" ;;
        nettoyer)    cmd_nettoyer "$@" ;;
        corbeille)   cmd_corbeille "$@" ;;
        -h|--help)   usage 0 ;;
        *)           echo "Commande inconnue : $commande" >&2; usage ;;
    esac
}

main "$@"