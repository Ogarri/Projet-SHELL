#!/bin/sh
# Rôle : définir les constantes et fonctions utilitaires partagées.
# Usage : charger ce fichier depuis bin/rangetout.sh.

CONF="$BASE_DIR/data/types.conf"
LOG="$BASE_DIR/rangetout.log"
AUTRES="Autres"
JOURS_ANCIEN=30
CORBEILLE="$BASE_DIR/corbeille"

erreur() {
    echo "Erreur : $*" >&2
    exit 1
}

usage() {
    code="${1:-1}"
    if [ "$code" -eq 0 ]; then
        cat <<EOF
Usage :
  rangetout.sh inventaire <dossier>
  rangetout.sh ranger [-n] <dossier>
  rangetout.sh sauvegarder <dossier> <destination> <nb_a_conserver>
  rangetout.sh historique [dossier]
  rangetout.sh nettoyer <dossier> [jours]
  rangetout.sh corbeille [vider]
EOF
    else
        cat >&2 <<EOF
Usage :
  rangetout.sh inventaire <dossier>
  rangetout.sh ranger [-n] <dossier>
  rangetout.sh sauvegarder <dossier> <destination> <nb_a_conserver>
  rangetout.sh historique [dossier]
  rangetout.sh nettoyer <dossier> [jours]
  rangetout.sh corbeille [vider]
EOF
    fi
    exit "$code"
}

# Octets -> "12,3 Mo"
mo() {
    awk -v o="$1" 'BEGIN { s = sprintf("%.1f", o / 1048576); sub(/\./, ",", s); print s " Mo" }'
}

# Taille d'un fichier en octets
taille() {
    stat -c %s -- "$1"
}

# Fichiers du premier niveau d'un dossier, séparés par \0
lister_fichiers() {
    find "$1" -maxdepth 1 \( -type f -o -type l \) -print0
}

# Fichiers de tous les niveaux (excluant les dossiers de catégorie), séparés par \0
lister_fichiers_recursif() {
    find "$1" \( -type f -o -type l \) ! -path "$1/[A-Z]*/\*" -print0
}