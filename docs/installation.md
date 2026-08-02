# Installation

## Prérequis

- Linux
- Bash 5+
- MariaDB Client
- mysql
- mysqldump
- mysqladmin
- gzip
- tar
- whiptail

Optionnel :

- uuidgen

---

## Installation

Rendre les scripts exécutables :

```bash
chmod +x *.sh
chmod +x functions/*.sh
```

Lancer l'installation :

```bash
./install.sh
```

Le script :

- vérifie les dépendances ;
- crée l'arborescence du projet ;
- crée le fichier config.conf si nécessaire ;
- initialise les dossiers ;
- peut tester la connexion MariaDB.

---

## Arborescence

```
MariaDB-Manager/

main.sh
install.sh
update.sh
config.conf

functions/
plugins/
migrations/
logs/
backups/
exports/
config/
data/
```

---

## Premier lancement

```bash
./main.sh
```

---

## Mise à jour

```bash
./update.sh
```

La configuration est conservée.

---

## Désinstallation

Supprimer simplement le dossier du projet.

Les bases MariaDB ne sont jamais supprimées automatiquement.
