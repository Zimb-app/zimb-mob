# Zimb mobile

Application Android (Flutter) de Zimb : ce qui est nouveau et disponible en Nouvelle-Calédonie, pour quatre
catégories, le streaming (`tv`), les jeux (`play`), le cinéma (`cine`) et les actualités (`news`).

Elle ne lit que les API publiques de zimb, sans compte utilisateur. Tout part de l'index commun
**https://api.zimb.app/v1/index.json** : catégories, couleurs, icônes, facettes, tris, adresses des catalogues
et des nouveautés, modèles d'URL des fiches et mention des sources. Le contrat des données est dans
[Zimb-app/zimb-api](https://github.com/Zimb-app/zimb-api) (`v1/element.schema.json` et son README).

## Écrans

| Écran | Ce qu'il montre |
|---|---|
| **Accueil** | Les quatre catégories, « Ce soir au ciné », puis « Quoi de neuf » : les nouveautés de chaque catégorie depuis la dernière visite, une section « Déjà vu cette semaine », le bouton « Marquer comme vu » et « Voir les N autres de la semaine ». C'est la logique du hub web [zimb.app](https://zimb.app). |
| **Catalogue** | Un seul gabarit pour toutes les catégories : en-tête teinté de la couleur de la catégorie, recherche dans le catalogue, sélecteur propre (listes du streaming, phases des jeux, jours du ciné, rubriques des actus), puces des facettes et tris lus dans l'index, liste de cartes. Les actus, triées par date, s'affichent en fil comme sur news.zimb.app : « Sujets de la semaine », « En ce moment » (classement des 3 dernières heures), puis « Autres histoires » groupées par jour ; chaque carte montre la rubrique, « Nouveau » ou « Mis à jour », les médias et articles, le résumé, la dernière évolution, la durée de suivi et les sujets. |
| **Fiche** | Un seul gabarit : photo fondue dans la page, boutons en verre (retour, favori, partager), surtitre, titre, badges, bouton d'action vers `url`, puis des sections en accordéon (Résumé, la section propre à la catégorie, bande-annonce, Infos). |
| **Recherche** | La recherche commune `zimb_recherche` sur le streaming, les jeux et le ciné, groupée par catégorie. Les actus n'y sont pas encore : l'écran le signale. |
| **Favoris** | Les fiches marquées d'un cœur, gardées sur le téléphone. |
| **Plus** | La mention de chaque source (logo et phrase TMDB), l'état de la synchronisation, les conditions d'usage. |

Les maquettes sont sur le canvas « Zimb : maquettes de l'app » (planches `Main`, `Recherche`, `Systeme`,
`Structure`, `Catalogue*`, `Fiche*`), inspirées de l'app GDL.

## Synchronisation

L'application garde chaque catalogue dans une base sqlite locale, ce qui la fait marcher hors ligne. À chaque
ouverture, elle affiche d'abord ce qui est en local, puis relit l'index et synchronise les catégories en
parallèle (tirer l'écran vers le bas relance la synchronisation). Le mode de chaque catégorie est donné par
`categories[].synchronisation` dans l'index.

### Mode « manifeste » (tv, play, cine)

Pour une catégorie dont la révision locale est `r` :

1. Lire `manifeste.json` (quelques centaines d'octets).
2. `r == revision` : rien à télécharger.
3. `r >= rattrapable_depuis` : télécharger les journaux `journal/<r+1>.json` … `journal/<revision>.json`, puis
   les appliquer dans l'ordre : `ajouts` et `modifs` remplacent l'élément par son `id`, `suppressions` le
   retirent. Tous les journaux sont lus avant d'en appliquer un : s'il en manque un, on passe à l'étape 4.
4. Sinon (premier lancement, plus de 30 jours de retard, journal manquant) : télécharger `catalogue.json` et
   repartir de sa `revision`.

Les données TMDB ne doivent pas être gardées plus de six mois. Le catalogue complet est donc retéléchargé tous
les 150 jours, même s'il est tenu à jour par les journaux, et une catégorie non synchronisée depuis 180 jours
est effacée au démarrage.

Le ciné télécharge aussi `seances.json` (toutes les séances de la semaine ; le catalogue n'en donne que les six
prochaines) et le streaming `departs.json` (titres partis des plateformes).

### Mode « curseur » (news)

Les actus sont des données vivantes servies par des fonctions Supabase, dont les adresses (avec la clé
publique) sont dans l'index :

1. Premier lancement, ou curseur de plus de 7 jours : `api_v1_catalogue` (les dernières histoires), puis
   `api_v1_changements` sans curseur (les dernières 48 heures).
2. Ensuite : `api_v1_changements?depuis=…&apres_id=…` avec le curseur gardé, et on rappelle tant que `suite`
   vaut `true`.
3. Il n'y a pas de suppressions : l'application oublie les histoires dont `details.derniere_vue` a plus de
   7 jours.
4. À chaque synchronisation, l'application relit aussi `a_la_une` (`api_v1_a_la_une`, « En ce moment », avec
   `details.rang` et `details.nb_sources_fenetre`) et `sujets_de_la_semaine` (`week_topics`), gardés en local pour
   l'affichage hors ligne. Les évolutions de chaque histoire sont dans `details.evolutions` ; la fiche les montre
   dans « Fil de l'histoire ».

### Nouveautés de l'accueil

Comme sur le hub web : `nouveautes.json` de chaque catégorie (arrivées des 7 derniers jours, avec
`ajoute_le`), et pour news les histoires apparues cette semaine, les plus suivies d'abord. Une arrivée est
« nouvelle » si `ajoute_le` est après la visite précédente. Cette référence est figée pendant toute la visite,
la visite en cours devient la référence de la prochaine fois, et « Marquer comme vu » la place à maintenant.
Un retour dans l'appli après plus d'une heure en arrière-plan compte comme une nouvelle visite.

### Images

Jeux et ciné : l'appli prend d'abord les versions légères (WebP) que les relevés hébergent dans le bucket
`images` de la base zimb (`details.images` : `carre` 480 × 480, `portrait` 600 px, `paysage` 1024 px, voir le
README d'api.zimb.app), soit 20 à 90 Ko au lieu de 350 Ko à 1 Mo. Sans elles, elle garde les images d'origine
en grand format (`imageGrande()`). Les affiches TMDB restent sur le CDN de TMDB. Le cache d'images n'a pas de
limite de nombre : une image n'est retirée que lorsque plus aucun élément local ne la référence, ou après six
mois sans affichage. L'adresse d'une version légère ne change (`?v=`) que si l'image change.

Le code est dans `lib/donnees/` : `api.dart` (client HTTP), `synchro.dart` (les deux modes),
`magasin_sqlite.dart` (base locale), `visites.dart` (dernière visite et découpage de l'accueil), `depot.dart`
(état de l'appli).

## Structure du code

```
lib/
  main.dart, app.dart        démarrage, routeur (go_router), barre d'onglets
  donnees/                   modèles, client API, base locale, synchronisation, visites
  declinaisons/              ce qui est propre à chaque catégorie (tv, play, cine, news)
  ecrans/                    accueil, catalogue (+ filtres), fiche, recherche, favoris, plus
  widgets/                   cartes, vignettes, badges, piste de tri, boutons en verre, mention des sources
  theme/jetons.dart          couleurs, rayons, ombres, typo Inter, courbe d'animation de GDL
test/                        synchronisation, champs pointés, visites, filtres et tris
```

Le catalogue et la fiche sont des gabarits communs. Chaque catégorie ne remplit que ses emplacements propres
dans `lib/declinaisons/`. Une catégorie ajoutée plus tard à l'index s'affiche avec la déclinaison générique.

## Lancer l'application

Prérequis : Flutter 3.47 ou plus récent, le SDK Android et un JDK 17 ou plus récent (celui d'Android Studio
convient : `C:\Program Files\Android\Android Studio\jbr`).

```powershell
flutter pub get
flutter analyze
flutter test
```

Sur un émulateur ou un téléphone branché :

```powershell
flutter run
```

APK de débogage (`build/app/outputs/flutter-apk/app-debug.apk`) :

```powershell
flutter build apk --debug
```

Si Gradle ne trouve pas Java, indiquez le JDK d'Android Studio, une fois pour toutes :

```powershell
flutter config --jdk-dir "C:\Program Files\Android\Android Studio\jbr"
```

## Sources et conditions

- L'appli affiche la mention de chaque source (champ `attribution` de l'index) dans l'onglet Plus, au pied des
  catalogues et des fiches, et sur l'accueil pour les mentions obligatoires : le logo et la phrase exigés par
  TMDB pour le streaming, la citation d'IGDB (avec lien) pour les jeux.
- Usage non commercial, comme l'exigent les conditions de TMDB : ni publicité ni revenus.
- Aucune donnée ni clé secrète dans ce dépôt. La seule clé présente est la clé **publique** (publishable) du
  projet Supabase « zimb », qui ne permet que la lecture.
- Les favoris et la date de dernière visite restent sur le téléphone. Rien n'est envoyé.
- La bande-annonce n'est qu'une image fixe : YouTube ne s'ouvre qu'au toucher, jamais tout seul.
