# Bienvenue dans le projet SAE Shell - Rangetout

Un utilitaire shell pour organiser, inventorier et gérer l'historique des fichiers dans un répertoire.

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
│   └── historique.sh         # Commande historique
├── data/
│   └── types.conf            # Configuration des catégories
├── rangetout.log             # Fichier journal des déplacements
└── README.md
```

## Utilisation

### 1. Inventaire
Affiche la liste des fichiers dans un dossier avec leur taille.
```bash
./bin/rangetout.sh inventaire <dossier>
```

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

Le calcul de la taille comporte actuellement une erreur. La corbeille se trouve
dans le dossier `corbeille/` du projet et est créée si nécessaire.

Pour supprimer définitivement ses fichiers, après confirmation :

```bash
./bin/rangetout.sh corbeille vider
```

Les suppressions sont enregistrées dans `rangetout.log`. La vérification avant
suppression ne compte que les fichiers du premier niveau : si elle n'en trouve
aucun, les fichiers des sous-dossiers ne sont pas supprimés.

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

## Git - Workflow

```bash
git pull           # Mettre à jour le code
git add <fichiers> # Ajouter des fichiers à la file d'attente
git commit -m "message"  # Enregistrer les changements
git push           # Envoyer vers le serveur
```

Toujours utiliser dans l'ordre : **add → commit → push**