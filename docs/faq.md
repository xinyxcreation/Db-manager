# FAQ

## Le programme ne démarre pas

Vérifier :

```bash
chmod +x *.sh
chmod +x functions/*.sh
```

---

## MariaDB est inaccessible

Tester :

```bash
mysql -h HOST -u USER -p
```

Vérifier :

- HOST
- PORT
- USER
- PASSWORD

---

## Les sauvegardes sont vides

Vérifier :

- les droits d'accès ;
- l'espace disque ;
- le dossier backups.

---

## Une migration échoue

Consulter :

```
logs/mariadb-manager.log
```

---

## Comment mettre à jour ?

```bash
./update.sh
```

---

## Où est stockée la configuration ?

```
config.conf
```

---

## Puis-je supprimer le projet ?

Oui.

Attention :

les bases MariaDB ne sont pas supprimées automatiquement.

---

## Les plugins sont-ils conservés lors d'une mise à jour ?

Oui.

Le dossier :

```
plugins/
```

est conservé.

---

## Les sauvegardes sont-elles conservées ?

Oui.

Le dossier :

```
backups/
```

n'est jamais supprimé.
