# MariaDB Manager

Gestionnaire MariaDB en Bash avec interface Whiptail.

MariaDB Manager permet d'administrer facilement un ou plusieurs serveurs MariaDB depuis un terminal Linux sans avoir à mémoriser les commandes SQL ou les commandes d'administration.

---

# Fonctionnalités

## Tableau de bord

- État du serveur
- Version MariaDB
- Nombre de bases
- Nombre d'utilisateurs
- Connexions actives
- Sauvegardes disponibles
- Uptime

---

## Gestion des bases

- Création
- Suppression
- Renommage
- Duplication
- Optimisation
- Vérification
- Réparation
- Vidage
- Informations
- Taille
- Nombre de tables

---

## Création d'application

Création automatique de :

- Base MariaDB
- Utilisateur MariaDB
- Permissions
- Fichier .env
- database.json
- Structure de projet

---

## Gestion des utilisateurs

- Création
- Suppression
- Renommage
- Modification du mot de passe
- Attribution des permissions
- Révocation des permissions
- Attribution des droits administrateur
- Affichage des privilèges

---

## Sauvegardes

- Sauvegarde d'une base
- Sauvegarde de toutes les bases
- Compression gzip
- Rotation automatique
- Nettoyage
- Vérification

---

## Restaurations

- Import SQL
- Import SQL.gz
- Restauration complète
- Vérification des sauvegardes

---

## Console SQL

- Console MariaDB interactive
- Exécution de requêtes
- Historique
- Favoris
- Export CSV
- Import CSV
- Description des tables
- Comptage des lignes

---

## Serveur MariaDB

- Version
- Variables
- Processlist
- Plugins
- Jeux de caractères
- Moteurs
- Ping
- Lecture seule
- Rechargement des privilèges

---

## Migrations

- Création
- Exécution
- Liste
- schema_version
- Table settings

---

## Plugins

- Installation
- Désinstallation
- Activation
- Désactivation
- Informations

---

# Architecture

```
MariaDB-Manager/

main.sh
install.sh
update.sh
config.conf

functions/

backups/
config/
data/
exports/
logs/
migrations/
plugins/

docs/
```

---

# Modules

| Module | Description |
|---------|-------------|
| utils.sh | Fonctions utilitaires |
| mysql.sh | Accès MariaDB |
| database.sh | Bases de données |
| security.sh | Utilisateurs et permissions |
| users.sh | Interface utilisateurs |
| backup.sh | Sauvegardes |
| restore.sh | Restaurations |
| sql.sh | Console SQL |
| dashboard.sh | Tableau de bord |
| server.sh | Administration MariaDB |
| migration.sh | Migrations |
| config.sh | Configuration |
| logs.sh | Journalisation |
| plugins.sh | Plugins |

---

# Installation

## Prérequis

- Linux
- Bash 5+
- MariaDB Client
- mysql
- mysqldump
- mysqladmin
- whiptail
- gzip
- tar

---

Rendre les scripts exécutables :

```bash
chmod +x *.sh
chmod +x functions/*.sh
```

Lancer ensuite :

```bash
./install.sh
```

---

# Lancement

```bash
./main.sh
```

---

# Mise à jour

```bash
./update.sh
```

La configuration, les sauvegardes, les plugins et les migrations sont conservés.

---

# Configuration

Toute la configuration est stockée dans :

```
config.conf
```

Exemple :

```bash
HOST="127.0.0.1"
PORT="3306"
USER="root"
PASSWORD=""

BACKUP_DIR="./backups"
LOG_DIR="./logs"
EXPORT_DIR="./exports"
DATA_DIR="./data"

BACKUP_KEEP="10"

DEBUG="false"
```

---

# Philosophie

Le projet suit plusieurs règles de conception :

- un module = une responsabilité ;
- aucune dépendance circulaire ;
- séparation logique/interface ;
- interface Whiptail ;
- Bash POSIX compatible autant que possible ;
- journalisation systématique ;
- structure simple à maintenir.

---

# Sécurité

Le projet recommande :

- un utilisateur MariaDB dédié par application ;
- des permissions minimales ;
- des sauvegardes régulières ;
- `chmod 600 config.conf` ;
- aucune utilisation de root pour les applications.

---

# Documentation

Toute la documentation est disponible dans :

```
docs/
```

- installation.md
- configuration.md
- architecture.md
- plugins.md
- migrations.md
- security.md
- faq.md

---

# Feuille de route

## V1.1

- Audit ShellCheck
- Audit sécurité
- Sélection des bases via menus
- Sélection des utilisateurs
- Barre de progression
- Export JSON
- Export Markdown
- Dashboard enrichi

---

## V2

- Multi-serveurs MariaDB
- Planification automatique
- Sauvegardes chiffrées
- Notifications
- Interface TUI améliorée
- Packaging .deb/.rpm
- GitHub Actions
- Tests automatiques

---

# Licence

Voir le fichier :

```
LICENSE
```

---

# Auteur

Développé par **Romain DAVY**.

---

# Version

```
MariaDB Manager

Version 1.0
```
