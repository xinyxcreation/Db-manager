# Sécurité

## Bonnes pratiques

Ne jamais utiliser :

```
root
```

comme utilisateur d'application.

Créer un utilisateur dédié.

Exemple :

```
planning_douleur_user
```

---

## Permissions

Une application possède uniquement :

- SELECT
- INSERT
- UPDATE
- DELETE

Les permissions administrateur sont réservées aux administrateurs MariaDB.

---

## Sauvegardes

Toujours sauvegarder avant :

- migration ;
- restauration ;
- suppression.

---

## Configuration

Le fichier :

```
config.conf
```

contient le mot de passe administrateur.

Limiter les permissions :

```bash
chmod 600 config.conf
```

---

## Plugins

N'installer que des plugins provenant d'une source de confiance.

---

## Journalisation

Toutes les opérations importantes sont enregistrées dans :

```
logs/
```
