# Plugins

Les plugins sont installés dans :

```
plugins/
```

Chaque plugin possède son propre dossier.

Exemple :

```
plugins/

monitor/

backup-cloud/

export-json/
```

---

## Installation

Depuis le menu :

```
Plugins

↓

Installer
```

ou en copiant directement le dossier.

---

## Activation

L'activation crée :

```
.enabled
```

dans le dossier du plugin.

---

## Désactivation

Supprime simplement :

```
.enabled
```

---

## Informations

Chaque plugin peut contenir :

```
plugin.conf
```

avec :

- nom ;
- auteur ;
- version ;
- description.
