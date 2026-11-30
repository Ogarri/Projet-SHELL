# Bienvenue dans le projet SAE Shell - Rangetout

Un utilitaire shell pour organiser, inventorier et gérer l'historique des fichiers dans un répertoire.

Le point d'entrée utilise `/bin/sh` (généralement lié à `dash` sous Linux) et
des utilitaires GNU, notamment `find`, `stat`, `realpath`, `sort` et `tar`,
ainsi que `gzip` et `awk`.

## Codes de sortie

Toutes les commandes renvoient `0` lorsque leur exécution se termine sans
erreur. L'aide (`--help`) et l'annulation explicite d'une opération interactive
renvoient également `0`. Une valeur non nulle (actuellement `1`) signale une
erreur d'arguments ou un échec d'opération ; les messages d'erreur sont écrits
sur la sortie d'erreur standard.

## Arborescence du projet

```
Projet-SHELL/
├── bin/
│   └── rangetout.sh          # Point d'entrée principal
├── lib/
│   ├── commun.sh             # Fonctions utilitaires partagées
│   ├── types.sh              # Gestion des catégories de fichiers
│   ├── inventaire.sh         # Commande inventaire
│   ├── ranger.sh             # Commande ranger
│   ├── corbeille.sh          # Gestion de la corbeille
│   ├── nettoyer.sh           # Commande nettoyer
│   ├── sauvegarder.sh        # Commande sauvegarder
│   └── historique.sh         # Commande historique
├── data/
│   └── types.conf            # Configuration des catégories
├── rangetout.log             # Fichier journal des déplacements
└── README.md
```

## Utilisation

### 1. Inventaire
Parcourt récursivement le dossier, sans modifier son contenu :

```sh
./bin/rangetout.sh inventaire <dossier>
```

Le bilan affiche :
- le nombre de fichiers et leur taille totale par catégorie, y compris `Autres` ;
- le nombre et la taille totale de tous les fichiers ;
- les trois fichiers les plus volumineux, ou moins s'il y en a moins de trois ;
- le nombre de fichiers modifiés il y a plus de 30 jours.

Les catégories sont déterminées par l'extension, sans distinction entre
majuscules et minuscules. Les tailles sont affichées en Mo (1 Mo = 1 048 576
octets). Les liens symboliques sont comptés comme des entrées ; les liens vers
des dossiers ne sont pas suivis.

### 2. Ranger
Déplace les fichiers dans des sous-dossiers selon leur catégorie (définie dans `data/types.conf`).
- Traite les fichiers du premier niveau ET des sous-dossiers
- Crée un dossier par catégorie si nécessaire
- Gère les collisions de noms (ajoute `-1`, `-2`, etc.)
- Supprime automatiquement les sous-dossiers vides après le traitement
- Enregistre chaque déplacement dans `rangetout.log`

```bash
./bin/rangetout.sh ranger [-n] <dossier>
```
Options :
- `-n` : simulation (affiche ce qui serait fait sans modifier)

### 3. Historique
Affiche l'historique des déplacements de fichiers.
```bash
./bin/rangetout.sh historique [dossier]
```
- Sans argument : affiche tout l'historique
- Avec un dossier : filtre l'historique pour ce dossier

### 4. Sauvegarder
Crée une archive `tar.gz` datée du dossier, puis conserve le nombre demandé
d'archives, nouvelle archive comprise :

```bash
./bin/rangetout.sh sauvegarder /home/toto/Documents /home/toto/Sauvegardes 5
```

Le nombre à conserver doit être strictement positif. La destination est créée si
nécessaire et doit être extérieure au dossier source. L'archive contient le
dossier source lui-même. Si son nom existe déjà, un suffixe numérique est ajouté.

La rotation supprime les archives les plus anciennes correspondant au nom du
dossier et au format `Documents_AAAA-MM-JJ_HHhMM[-numéro].tar.gz` ; la nouvelle
archive est toujours conservée. Les autres fichiers ne sont pas supprimés. Utilisez
des destinations distinctes pour des dossiers sources différents portant le même
nom. Si la création de l'archive échoue, aucune rotation n'est effectuée.

### 5. Corbeille
Affiche le nombre de fichiers au premier niveau de la corbeille et une taille :

```bash
./bin/rangetout.sh corbeille
```

La corbeille se trouve dans le dossier `corbeille/` du projet et est créée si nécessaire.

Pour supprimer définitivement ses fichiers, après confirmation :

```bash
./bin/rangetout.sh corbeille vider
```

Les suppressions sont enregistrées dans `rangetout.log`.

### 6. Nettoyer
Recherche récursivement les fichiers temporaires (`*.tmp`) et les fichiers
vides, puis propose de les déplacer à la corbeille après confirmation :

```sh
./bin/rangetout.sh nettoyer <dossier> [jours]
```

Sans `jours`, l'ancienneté n'est pas prise en compte. Si un nombre de jours est
indiqué, les fichiers modifiés avant ce seuil sont également sélectionnés.
`jours` doit être un entier supérieur ou égal à zéro.

Un fichier peut être compté dans plusieurs catégories (par exemple, un fichier
temporaire vide et ancien). Le nombre proposé pour le déplacement compte chaque
fichier sélectionné une seule fois : il peut donc être inférieur à la somme des
compteurs affichés. Les déplacements effectués par `nettoyer` ne sont pas
enregistrés dans l'historique.

Les commandes parcourant les fichiers utilisent des listes séparées par des
retours à la ligne : les noms contenant un retour à la ligne ne sont pas pris
en charge correctement. Le déplacement dans la corbeille ne libère pas
nécessairement de place si elle se trouve sur le même système de fichiers.

## Catégories de fichiers

Les catégories sont définies dans `data/types.conf` :
```
Images:jpg jpeg png gif bmp
Documents:pdf doc docx odt txt md
Archives:zip tar gz tgz rar
Code:c h py java sh
Videos:mp4 avi mkv
```

Les fichiers avec une extension non reconnue sont rangés dans le dossier `Autres`.