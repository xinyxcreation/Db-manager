# DevCenter 0.3.0

## Installation / mise à jour
Extraire puis lancer `./install.sh`. Les paramètres utilisateur sont conservés.

## GitHub
Dépendances : `git` et `gh` (`sudo dnf install git gh`), puis `gh auth login`.
DevCenter utilise le coffre d'authentification de GitHub CLI et ne stocke aucun token.
- Cloner un dépôt sélectionné.
- Synchroniser GitHub → PC avec `git pull --rebase --autostash`.
- Remplacer PC par GitHub après copie complète dans `backups/github`.
- Remplacer GitHub par PC : commit des changements, création d'une branche de sauvegarde distante, puis `--force-with-lease`.

## VPS / SSH
Profils par défaut `ovh` et `pwa`, repris de ton ancien menu Dev Manager. Ils doivent être définis dans `~/.ssh/config`, avec clés et agent SSH fonctionnels.
- Test SSH
- Ouverture d'un terminal Konsole interactif
- Diagnostics en lecture seule : hostname, uptime, df, docker ps, docker compose ls.

Aucun secret SSH n'est stocké dans DevCenter.

## Authentification GitHub au démarrage
Au lancement de DevCenter, si `git` et `gh` sont installés mais qu'aucun compte GitHub n'est authentifié, une demande de connexion apparaît. Tu peux refuser et te connecter plus tard depuis Paramètres. L'authentification est gérée par `gh auth login` dans Konsole ; aucun jeton n'est stocké par DevCenter.
\n\nVersion 0.3.28 : paramètres Serveurs multi-types, identifiants via trousseau système, icône d'application DC et intitulé générique Serveurs.\n
Version 0.3.28 : onglets Serveurs plus lisibles, supervision HTTP(S) des serveurs web et paramètres GitHub regroupés.

Version 0.3.28 : le contrôle des serveurs web utilise désormais le champ Port du profil lorsque l'URL n'en contient pas, et affiche les erreurs réseau de façon lisible.

Version 0.3.28 : diagnostic TLS distinguant serveur joignable avec certificat non validé et serveur inaccessible.

Version 0.3.28 : liaison visuelle entre dépôts GitHub et dossiers locaux via l'URL Git origin, état de synchronisation local/upstream et actions ciblant le dossier réellement lié.

Version 0.3.28 : renommage de la rubrique Sites & Accès en OVH, ChatGPT, GitHub.

Version 0.3.28 : menu Sites & Accès restauré avec raccourcis OVH, ChatGPT et GitHub ; les erreurs de supervision web ne sont plus affichées comme des erreurs SSH et leur détail est visible.

Version 0.3.28 : correction de l'import ssl pour le diagnostic HTTPS et réintégration effective des raccourcis OVH, ChatGPT et GitHub dans la page Sites & Accès.

Version 0.3.28 : états serveur en vert lorsque la connexion est établie ; gestion des accès Sites & Accès (ajout, modification, suppression, identifiants et mots de passe dans le trousseau système).
\nVersion 0.3.28 : rafraîchissement immédiat de Sites & Accès après enregistrement et à l'ouverture de la page ; statut TLS orange ; tableau de bord avec état détaillé de chaque serveur et erreurs visibles.\n\nVersion 0.3.28 : tableau de bord limité aux erreurs nécessitant une action (aucun affichage lorsque tout est OK) ; ajout du bouton Copier mot de passe pour les accès enregistrés dans le trousseau.\n
Version 0.3.28 : retrait des entrées Développement et Scripts du menu ; copie presse-papiers explicite ; ajout du contrôle API AdGuard Home dans la supervision des serveurs.
\nVersion 0.3.28 : défilement vertical global pour chaque page de contenu, du dessous de l'en-tête jusqu'au journal d'activité qui reste fixe ; suppression du défilement limité à la zone Serveurs dans Paramètres.\n
Version 0.3.28 : AdGuard Home renvoie un état accessible lorsque l'API répond HTTP 401/403 ; l'échec d'authentification est signalé en orange et apparaît dans les erreurs du tableau de bord.

Version 0.3.28 : erreurs du tableau de bord cliquables avec ouverture du serveur concerné ; cartes de supervision réorganisées en 1, 2 ou 4 colonnes selon la largeur de la fenêtre.

Version 0.3.28 : correction des imports Qt manquants pour la liste d'erreurs cliquables et la disposition adaptative des cartes serveurs (QListWidget, QListWidgetItem, QGridLayout, QSizePolicy).

## Audible (0.3.29)
La page Audible lance les deux scripts fournis : Libation (comptes, scan et extraction)
et XinyxCreation M4B Manager 3.3.2 (conversion MP3→M4B et analyse/correction).
Le dossier de travail du gestionnaire M4B est configurable (par défaut /home/audiobook).
Les menus interactifs s'ouvrent dans un terminal séparé. Le chemin Books configuré
dans Libation n'est pas modifié par DevCenter.
\n## Serveurs (0.3.30)\nLes cartes de supervision passent en deux colonnes dès que la zone centrale\npermet leur affichage, y compris lorsque la fenêtre est réduite à environ\nla moitié de l’écran. Une colonne est conservée sur les fenêtres très étroites.\n
## Audible intégré (0.3.31)
Les scripts Libation et M4B Manager sont lancés par QProcess dans la console intégrée
de la page Audible, sans ouvrir Konsole ni autre terminal. Les menus interactifs
restent utilisables via le champ de réponse intégré. Les sorties et erreurs sont
affichées dans DevCenter. La fermeture de DevCenter arrête le processus Audible.

## Audible — scripts indépendants (0.3.32)
Retour au lancement des scripts dans un terminal séparé. DevCenter sert de lanceur ;
les scripts Bash restent autonomes, modifiables directement et conservent leur
interface console, leurs couleurs et leurs menus. Le dossier M4B reste configurable.

## Version de l'application (0.3.33)
Le journal de démarrage lit désormais la version dans version.txt. Mettre à jour
ce fichier à chaque livraison suffit pour afficher la bonne version dans DevCenter.

## Correction version (0.3.34)
Correction de l'appel à la fonction globale app_version() dans le journal de démarrage.
La version reste lue depuis version.txt.

## Gestion des anomalies (0.3.35)
Les exceptions Python non gérées sont désormais signalées dans le journal d'activité
et enregistrées avec leur traceback complet dans Historique. Les entrées sont
conservées dans data/errors.jsonl entre les redémarrages.
