# Configuration

Toute la configuration est stockée dans :

```
config.conf
```

## Paramètres

```bash
HOST="127.0.0.1"

PORT="3306"

USER="root"

PASSWORD=""

BACKUP_DIR="./backups"

LOG_DIR="./logs"

EXPORT_DIR="./exports"

DATA_DIR="./data"

CONFIG_DIR="./config"

DEFAULT_PASSWORD=""

BACKUP_KEEP="10"

DEBUG="false"
```

---

## Description

### HOST

Adresse IP ou nom DNS du serveur MariaDB.

### PORT

Port TCP MariaDB.

Par défaut :

```
3306
```

### USER

Utilisateur administrateur.

### PASSWORD

Mot de passe de connexion.

### BACKUP_DIR

Répertoire des sauvegardes SQL.

### LOG_DIR

Répertoire des journaux.

### EXPORT_DIR

Répertoire des exports.

### DATA_DIR

Historique SQL et données internes.

### BACKUP_KEEP

Nombre de sauvegardes conservées.

### DEBUG

Active les logs de débogage.

```
true
false
```
