# RMovieDatabase

RMovieDatabase est un fork personnel d'[Ant Movie Catalog](http://www.antp.be/software/moviecatalog/) (AMC), un logiciel de catalogage de films écrit en Delphi 7. Le rebranding et les améliorations ci-dessous sont apportés au-dessus de la base AMC 4.2.x.

## Installation

Télécharge le dernier installeur depuis la page [Releases](../../releases) et lance `RMovieDatabase_install.exe`.

## Principales modifications par rapport à Ant Movie Catalog

### Rebranding
- Renommage complet de l'application (nom, icônes, dossier de paramètres partagés `%ProgramData%\RMovieDatabase`) sans casser la compatibilité avec les catalogues `.amc` existants.
- Nouveau jeu d'icônes de barre d'outils, style plat/outline.
- Thème sombre retravaillé (re-thématisation des onglets, corrections de rendu).

### Corrections de bugs
- **Persistance de l'unité de taille (Go/Mo)** : un vieux contrôle de migration de version forçait le retour en Mo à chaque redémarrage - supprimé. Les tailles en Go s'affichent maintenant avec 2 décimales au lieu d'être tronquées en entier.
- **Drapeaux de pays cassés dans le template Haseo** : le dossier de drapeaux actif ne contenait presque aucune image - complété avec l'ensemble des drapeaux ISO déjà présents dans le pack, plus une table d'alias pour couvrir les nombreuses variantes (anglais, adjectifs français masculin/féminin/singulier/pluriel) utilisées dans un vrai catalogue. Les séparateurs `/` et `,` (avec ou sans espace) sont maintenant normalisés avant l'analyse.
- Détection des doublons/jaquettes manquantes/descriptions manquantes fiabilisée (faux positifs corrigés).
- Correctifs de stabilité : erreur runtime 217 à la fermeture, panneau image vierge sur certains films, hauteur de la barre de recherche réinitialisée au démarrage.

### Performance sur les gros catalogues
Sur un catalogue de plusieurs milliers de films, l'ajout d'un lot de fichiers (glisser-déposer ou "Extraire des infos > De fichiers") redéclenchait, **pour chaque fichier**, un tri complet de la liste des films et une reconstruction complète du visualiseur de vignettes (avec arrêt/redémarrage du thread d'arrière-plan). Les deux ne se font désormais **qu'une seule fois par lot**, ce qui élimine le ralentissement croissant avec la taille du catalogue.

### Template HTML "Haseo"
- Ajout du chemin du fichier et de la durée au format `Hh MM` (`$$ITEM_LENGTH_HM`).
- Liste des épisodes triée par saison, une colonne par saison (via un script d'import dédié qui liste chaque épisode comme un "Extra" individuel plutôt qu'une entrée fusionnée).
- Drapeaux de pays (`$$ITEM_COUNTRY_FLAGS`), voir ci-dessus.

### Onglet Extras
- Ajout d'une vue en liste compacte (en plus de la vue en grille/vignettes), avec bascule persistée.

### Scripts fournis
- Script de traduction automatique des critiques IMDb en français (sans modifier le script IMDb existant).
- Script de conversion en masse des tailles stockées en Mo vers le nouveau format Go.
- Script de diagnostic listant les pays du catalogue sans drapeau correspondant.

## Compilation

- Delphi 7 (`Movie Catalog/RMovieDatabase.dpr`).
- `build_version_res.py` pour l'info de version de l'exécutable (remplace `brcc32`, qui a un bug d'encodage sur les chaînes `VERSIONINFO`).
- `set_icon.py` pour l'icône de l'exécutable.
- `Movie Catalog/dev/inno.iss` + Inno Setup (`ISCC.exe`) pour générer l'installeur.
