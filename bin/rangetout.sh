#!/bin/sh
# Rôle : charger les modules et dispatcher la commande Rangetout.
# Usage : rangetout.sh COMMANDE [ARGUMENTS...]

set -u

BASE_DIR="$(cd "$(dirname "$0")/.." && pwd)"
LIB_DIR="$BASE_DIR/lib"

for module in commun types historique inventaire ranger corbeille sauvegarder nettoyer; do
    # shellcheck source=/dev/null
    . "$LIB_DIR/$module.sh" || { echo "Erreur : module '$module' introuvable" >&2; exit 1; }
done

main() {
    [ $# -ge 1 ] || usage
    local commande="$1"; shift
    case "$commande" in
        inventaire)  cmd_inventaire "$@" ;;
        ranger)      cmd_ranger "$@" ;;
        sauvegarder) cmd_sauvegarder "$@" ;;
        historique)  afficher_historique "$BASE_DIR/rangetout.log" "$@" ;;
        nettoyer)    cmd_nettoyer "$@" ;;
        corbeille)   cmd_corbeille "$@" ;;
        -h|--help)
            [ $# -eq 0 ] || erreur "usage : rangetout.sh [--help]"
            usage 0
            ;;
        *)           echo "Commande inconnue : $commande" >&2; usage ;;
    esac
}

main "$@"