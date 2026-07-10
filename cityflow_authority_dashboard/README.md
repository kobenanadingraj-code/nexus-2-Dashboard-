# CityFlow AI — Console autorité (Flutter Web)

Conversion Flutter du dashboard autorité du mockup `CityFlow_AI_UIUX_MVP.html`
(carte des zones critiques, tableau top 5, recommandations IA, donut de
répartition, graphe de tendance, export CSV). Données mock, state
management Riverpod. **Web-only** : l'export CSV utilise `dart:html`, qui ne
compile pas pour mobile/desktop.

## Zones fluides affichées, priorité gardée aux zones critiques

La carte et le tableau ne montraient que les 5 zones critiques/modérées du
mockup d'origine. Deux zones fluides ont été ajoutées ("Boulevard de la
République", "Riviera Palmeraie", score < 50) pour donner une vue complète
du réseau, pas seulement des points chauds. La priorité visuelle reste sur
les zones critiques :

- **Données triées par score décroissant** (`mock_zone_repository.dart`) :
  les zones critiques restent toujours en tête du tableau.
- **Carte** (`city_map_pane.dart`) : marqueurs dessinés par score
  croissant, donc les critiques sont toujours peintes par-dessus si des
  points se chevauchent ; taille du marqueur croissante avec la sévérité
  (22px fluide → 30px critique).
- **Couleur à 3 niveaux centralisée** dans `lib/utils/severity_color.dart`
  (teal/amber/coral, mêmes seuils que la légende et le donut) — utilisée
  par la carte et la couleur du score dans le tableau.
- **KPI "Zones critiques actives" corrigé** : comptait `zones.length`
  (toutes les zones suivies) avant l'ajout des zones fluides, ce qui était
  juste par coïncidence. Compte maintenant explicitement les zones avec
  `score >= 75`.
- Titres génériques ("ZONES SURVEILLÉES" au lieu de "TOP 5 ZONES
  CRITIQUES") puisque le tableau et la carte montrent désormais toutes les
  zones suivies, pas seulement les critiques.
- Le texte des recommandations IA distinguait mal fluide et modéré (toute
  zone non-critique était appelée "modérée", y compris une zone à 15/100)
  — corrigé en 3 paliers dans `mock_recommendation_repository.dart`.

## Layout plein écran

Le dashboard occupe maintenant tout l'écran (topbar + KPIs fixes, contenu
scrollable au milieu — carte, tableau, recommandations —, footer fixe en
bas), plutôt qu'une carte centrée avec une largeur maximale dans une page de
mockup. Le panneau "Choix UX clés — côté autorité" (texte explicatif sous la
console) a été retiré : ce n'était pertinent que pour une présentation
jury, pas pour un tableau de bord utilisé au quotidien.

## Carte réelle (flutter_map) au lieu de la carte schématique

Suite à `CityFlow_carte_reelle_vs_schematique.html`, la carte n'est plus un
schéma `CustomPainter` mais une vraie carte **flutter_map** (équivalent
Flutter de Leaflet) avec tuiles **CartoDB "Dark Matter"** (gratuites, sans
clé API) — même fond que celui recommandé pour l'app citoyenne.

- `lib/widgets/city_map_pane.dart` : `FlutterMap` + `TileLayer` +
  `MarkerLayer` (badges colorés avec score, tap pour ouvrir un panneau info
  façon popup Leaflet : nom, score prédit, mention "zone inondable").
- `lib/models/zone.dart` : `mapPosition`/`mapRadius` (repère SVG abstrait)
  remplacés par `position: LatLng` (coordonnées GPS).
- **Note d'honnêteté reprise telle quelle du fichier fourni** : les 5
  coordonnées (`lib/providers/dashboard_providers.dart`) sont placées à
  l'œil sur Cocody, Plateau, l'Autoroute du Nord, Bingerville et le pont
  Houphouët-Boigny — ce ne sont pas des relevés GPS exacts issus d'un
  `RoadSegment` en base. À remplacer par les vraies coordonnées stockées en
  production.
- **Dépendance réseau à l'exécution** : contrairement à la carte
  schématique (100% dessinée localement), cette carte télécharge des tuiles
  depuis `basemaps.cartocdn.com` au runtime. Sans connexion internet, le
  fond de carte reste gris (`AppColors.surface3`) mais les marqueurs et le
  panneau info restent fonctionnels.

## Connexion au backend (Nexus)

Architecture en couche repository, pour ne pas coder les appels HTTP à
l'aveugle sans avoir confirmé le contrat de l'API :

- `lib/data/zone_repository.dart` : interface `ZoneRepository`
  (`Future<List<Zone>> fetchZones()`).
- `lib/data/mock_zone_repository.dart` : implémentation **active par
  défaut**. Données statiques (les mêmes 5 zones que le mockup), avec une
  latence simulée de 400ms pour que les états de chargement de l'UI soient
  exercés dans des conditions proches d'un vrai appel réseau.
- `lib/data/remote_zone_repository.dart` : **squelette HTTP non activé**
  vers `https://cityflow-backend-vhz5.onrender.com`. Gère déjà timeout,
  erreurs HTTP, JSON malformé et les deux formes de réponse plausibles
  (tableau nu ou `{"results"/"zones"/"data": [...]}`) — mais le chemin
  d'endpoint (`/zones`, placeholder) et le mapping des champs JSON
  (`Zone.fromJson` dans `lib/models/zone.dart`) n'ont **pas été vérifiés
  contre une vraie réponse du backend** : `/`, `/docs`, `/openapi.json`,
  `/api`, `/health` ont tous renvoyé une réponse vide au moment de
  l'écriture (cold-start Render probable, le service gratuit s'endort
  après inactivité et met 30-60s à se réveiller — ou routes différentes de
  celles devinées).

**Pour activer la vraie API une fois le contrat confirmé**, dans
`lib/providers/dashboard_providers.dart` :

```dart
final zoneRepositoryProvider = Provider<ZoneRepository>((ref) {
  return RemoteZoneRepository(); // au lieu de MockZoneRepository()
});
```

puis ajuster `_zonesPath` (remote_zone_repository.dart) et `Zone.fromJson`
(models/zone.dart) selon le vrai schéma. Aucune authentification n'est
gérée pour l'instant — à ajouter dans `RemoteZoneRepository.fetchZones()`
si le backend en exige une.

## Recommandations IA (mock)

Nouveau panneau sous le tableau des zones critiques
(`lib/widgets/recommendations_panel.dart`), même principe de couche
repository que pour les zones :

- `lib/data/recommendation_repository.dart` : interface
  `RecommendationRepository`.
- `lib/data/mock_recommendation_repository.dart` : **actif par défaut**.
  Génère un texte par **template local** (pas un vrai LLM) à partir du
  score/tendance/météo/signalements de chaque zone — suffisant pour
  démontrer l'UI complète (chargement, contenu, texte de repli) avant que
  le backend IA soit branché.
- `lib/data/remote_recommendation_repository.dart` : **squelette HTTP non
  activé** (`POST /recommendations`, endpoint placeholder — même
  avertissement que pour `RemoteZoneRepository`, rien n'a pu être vérifié
  contre le vrai backend).

États gérés dans l'UI, indépendamment de ceux des zones (une recommandation
qui échoue ne bloque jamais l'affichage des données de trafic) :
chargement (spinner + texte), erreur (texte de repli explicite + bouton
"Réessayer"), données (une carte par zone).

**Bandeau de responsabilité toujours visible**, pas seulement dans un
tooltip au survol (peu fiable au tactile / sur Flutter Web) : "Recommandation,
pas une directive automatique — la décision d'intervention reste à l'agent."
Un `Tooltip` complémentaire donne le détail au survol/appui long sur l'icône
d'info à côté du titre.

Pour activer la vraie API une fois le contrat confirmé, même principe que
pour les zones : basculer `recommendationRepositoryProvider` sur
`RemoteRecommendationRepository()` dans `dashboard_providers.dart`, puis
ajuster `_path` et le mapping JSON dans `remote_recommendation_repository.dart`.

### Restreint aux zones critiques + repris dans le panneau détail

`recommendationsProvider` ne récupère (et ne génère, une fois un vrai LLM
branché) des recommandations **que pour les zones critiques** (score ≥ 75,
voir `_isEligibleForRecommendation` dans `dashboard_providers.dart`) — pour
qu'un agent puisse scanner le panneau du bas d'un coup d'œil sans avoir à
ignorer mentalement des zones fluides/modérées sans action requise. État
vide explicite ("Aucune zone critique actuellement") si aucune zone n'est
critique — ce n'est pas une erreur, donc pas de bouton "Réessayer" ni de
ton alarmant.

Compromis assumé, pas résolu : une zone modérée en forte hausse (proche du
seuil) n'a pas de recommandation avant de franchir 75, alors que c'est
potentiellement le moment le plus utile pour agir. À revoir si ça s'avère
un vrai problème à l'usage.

Le panneau "Détail de la zone" (voir section suivante) affiche la même
recommandation pour la zone sélectionnée, sous "Proposition de l'IA" —
dérivée du **même** `recommendationsProvider` via un provider `.family`
(`zoneRecommendationProvider`), jamais un second appel qui pourrait
diverger. Si la zone sélectionnée n'est pas critique, message explicite
("réservée aux zones critiques") plutôt qu'une section vide.

## Vue d'ensemble (répartition + tendance)

Nouvelle section entre les KPIs et la carte/tableau, inspirée d'un template
de dashboard de production (donut + graphe de tendance) mais adaptée à nos
propres principes d'accessibilité (jamais de donut à la place d'un score
déjà lisible en texte — voir plus bas pourquoi les mini-gauges par zone
n'ont pas été reprises).

- `lib/widgets/severity_distribution_chart.dart` : donut **Fluide/Modéré/
  Critique**, données réelles dérivées de `zonesProvider` (pas de mock ici).
  Utilise `fl_chart` (`PieChart`).
- `lib/widgets/trend_chart.dart` : graphe de **tendance du score moyen**
  sur les 3 dernières heures (`LineChart` fl_chart). Badge **"Historique
  simulé" toujours visible** (pas seulement en tooltip) — voir ci-dessous.

⚠️ **L'historique de tendance est entièrement simulé** : il n'existe
aujourd'hui aucune donnée d'historique réelle (ni dans `Zone`, ni côté
backend confirmé). `lib/data/mock_trend_repository.dart` génère une marche
pseudo-aléatoire **seedée** (déterministe — le graphe ne change pas de
forme à chaque rechargement) ancrée sur le score moyen actuel. Ce n'est
pas un vrai historique de trafic. Quand le backend exposera un endpoint
d'historique, créer un `RemoteTrendRepository` sur le même modèle que
`RemoteZoneRepository` et basculer `trendRepositoryProvider` dans
`dashboard_providers.dart`.

**Pourquoi pas de mini-donuts par zone** (contrairement à un template
classique avec une gauge par ligne) : le score 0-100 de chaque zone est
déjà affiché en pastille couleur + texte dans le tableau — dupliquer ça en
donut serait un recul sur notre principe "jamais coder l'info uniquement
par la couleur/forme, toujours avec du texte lisible".

## Détail de la zone (facteurs, signalements, tendance) + recherche/filtre/tri

Suite à la question "ce tableau de bord aurait besoin de quoi pour des
actions plus optimisées sur le terrain ?", quatre ajouts **réalisables
côté front seul** (tout le reste — assignation d'agents, alertes
proactives, historique réel — nécessite du backend, voir le cahier des
charges séparé) :

- **Explicabilité du score** (`lib/widgets/zone_detail_panel.dart`,
  `lib/models/zone.dart` → `ScoreFactors`) : cliquer sur une zone (carte ou
  tableau) ouvre un panneau "Détail de la zone" avec la décomposition du
  score en 3 facteurs (historique / météo / signalements), même principe
  que le "Pourquoi ce score ?" déjà présent côté app citoyenne. Si
  `zone.factors` est `null` (ex : backend renvoie des facteurs qualitatifs,
  pas des pourcentages — voir cahier des charges), le panneau affiche
  "Facteurs non disponibles" plutôt que de planter ou d'inventer des
  chiffres.
- **Signalements détaillés par zone** (`lib/models/zone_report.dart`,
  `lib/data/mock_report_repository.dart`) : le panneau détail liste les
  signalements individuels (type, horodatage relatif) derrière le simple
  compte déjà affiché dans le tableau. Le mock génère **exactement**
  `zone.signalements` signalements par zone (pas un nombre indépendant
  inventé à côté), seedé par zone donc stable d'un rechargement à l'autre.
- **Tendance par zone** (`TrendRepository.fetchZoneTrend`, sparkline dans
  le panneau détail) : même principe que le graphe de tendance globale,
  mais ancré sur le score de la zone sélectionnée plutôt que la moyenne.
  Badge "simulé" toujours visible, même avertissement que la tendance
  globale — ce n'est pas un vrai historique tant que le backend n'expose
  pas d'endpoint dédié.
- **Proposition de l'IA dans le détail** (`_ZoneRecommendationSection` dans
  `zone_detail_panel.dart`) : reprend, pour la zone sélectionnée, la même
  recommandation que le panneau du bas — voir section "Recommandations IA
  (mock)" pour le détail (restriction aux zones critiques, source unique).
- **Recherche / filtre / tri du tableau**
  (`lib/widgets/zones_table_pane.dart`, providers `zoneSearchQueryProvider`
  / `zoneSeverityFilterProvider` / `zoneSortProvider` dans
  `dashboard_providers.dart`) : champ de recherche par nom, filtre par
  sévérité (Toutes/Critique/Modérée/Fluide), tri (score ↓/↑, nom, nombre de
  signalements ↓). Par défaut (aucun filtre touché, tri "Score ↓"), le
  comportement est **identique à avant** — les zones critiques restent en
  tête. Chaque ligne reste tap-able pour ouvrir le détail (même mécanisme
  que le clic sur un marqueur de la carte).

**Layout** (`lib/screens/dashboard_screen.dart`) : le panneau détail
s'intègre au layout responsive existant à trois paliers — écran très large
(>1280px) : carte / tableau / détail côte à côte ; écran moyen (>860px) :
carte + tableau côte à côte, détail en dessous pleine largeur ; écran
étroit : tout empilé. Sélectionner une zone n'occulte jamais la carte ni le
tableau.

## Lancer le projet

Le projet a déjà été scaffoldé (`flutter create .`) et `flutter pub get`
a déjà réussi ici — `pubspec.lock` en fait foi. Après chaque modification :

```bash
cd cityflow_authority_dashboard
flutter pub get      # si pubspec.yaml a changé (ex: ajout de http)
flutter analyze       # doit sortir "No issues found!"
flutter run -d chrome
```

## Ce qui diffère volontairement du mockup HTML

- Le **mode "Scénario jury"** (rejeu scripté en 4 étapes, mise à jour live du
  score Latrille) n'a pas été porté — hors périmètre demandé.
- La logique de couleur des marqueurs sur la carte (rouge si score ≥ 75,
  sinon ambre) est déduite du HTML (5 zones : 82/76 rouges, 71/65/58 ambre)
  et généralisée en règle plutôt que codée en dur zone par zone.

## Non fait / à valider

- Pas de test unitaire ni de test widget écrit.
- Pas de connexion réelle à un modèle scikit-learn ni à une base de données
  de signalements — tout est mock (`MockZoneRepository`) tant que le
  contrat de l'API Nexus n'est pas confirmé (voir section ci-dessus).
- Pas de responsive mobile poussé au-delà du point de rupture repris du CSS
  (860px) : le dashboard est pensé desktop-first, comme le mockup.
- Les recommandations IA sont un **texte templaté local**, pas une vraie
  génération LLM — voir section "Recommandations IA (mock)".
- Le graphe de tendance affiche un **historique entièrement simulé** (mock
  seedé), pas de vraies données de trafic passées — voir section "Vue
  d'ensemble (répartition + tendance)".
- `fl_chart` (^1.2.0) vient d'être ajouté au pubspec — **relancer
  `flutter pub get`** pour le résoudre, pas encore fait dans l'environnement
  où ce code a été écrit (pas d'accès réseau en sandbox).
- Pas de cache/fallback hors-ligne pour les tuiles de carte ni pour les
  données de zones/recommandations (si les repositories `Remote*` sont
  activés et que l'appel échoue, l'utilisateur voit l'écran d'erreur avec
  bouton "Réessayer" — pas de dernier état connu affiché en attendant).
- Aucune authentification implémentée côté `RemoteZoneRepository` /
  `RemoteRecommendationRepository`.
- Les signalements du panneau détail sont **générés**, pas de vraie table
  `Report` interrogée — voir section "Détail de la zone" et le cahier des
  charges backend pour le contrat proposé.
- La sparkline de tendance par zone est simulée au même titre que la
  tendance globale (mock seedé, pas d'historique réel).
- Le cahier des charges backend↔frontend (`CAHIER_DES_CHARGES_BACKEND.md`)
  liste précisément ce qui manque côté API pour désactiver tous les mocks
  listés ci-dessus.
