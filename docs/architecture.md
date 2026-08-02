# Architecture

Le projet est organisé en modules indépendants.

```
main.sh
```

charge :

```
functions/
```

Chaque module possède une responsabilité unique.

## Modules

```
utils.sh
```

Fonctions utilitaires.

---

```
mysql.sh
```

Accès MariaDB.

---

```
database.sh
```

Gestion des bases.

---

```
security.sh
```

Gestion des utilisateurs et permissions.

---

```
users.sh
```

Interface utilisateur.

---

```
backup.sh
```

Sauvegardes.

---

```
restore.sh
```

Restaurations.

---

```
sql.sh
```

Console SQL.

---

```
server.sh
```

Administration du serveur.

---

```
dashboard.sh
```

Tableau de bord.

---

```
migration.sh
```

Gestion des migrations.

---

```
config.sh
```

Configuration.

---

```
plugins.sh
```

Plugins.

---

## Philosophie

Chaque module :

- ne fait qu'une seule chose ;
- expose des fonctions ;
- ne dépend que des modules nécessaires.

La logique MariaDB est centralisée dans :

```
mysql.sh
```

L'interface utilisateur est réalisée avec :

```
whiptail
```
