# Migrations

Toutes les migrations sont stockées dans :

```
migrations/
```

Exemple :

```
001_initial.sql

002_add_users.sql

003_add_indexes.sql
```

---

## Création

Depuis :

```
Migrations

↓

Créer
```

---

## Exécution

Toutes les migrations sont exécutées dans l'ordre numérique.

---

## Convention

Toujours utiliser :

```sql
START TRANSACTION;

...

COMMIT;
```

---

## Table settings

Le projet utilise :

```
settings
```

pour stocker :

```
schema_version
```

Exemple :

```
schema_version = 12
```
