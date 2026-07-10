import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../data/mock_recommendation_repository.dart';
import '../data/mock_report_repository.dart';
import '../data/mock_trend_repository.dart';
import '../data/mock_zone_repository.dart';
import '../data/recommendation_repository.dart';
import '../data/report_repository.dart';
import '../data/trend_repository.dart';
import '../data/zone_repository.dart';
import '../models/score_trend_point.dart';
import '../models/zone.dart';
import '../models/zone_recommendation.dart';
import '../models/zone_report.dart';

/// Centre de la carte — Abidjan, repris de CityFlow_carte_reelle_vs_schematique.html.
const LatLng abidjanCenter = LatLng(5.345, -4.005);
const double abidjanInitialZoom = 12;

/// Source de données active. **Mock par défaut** — voir README, section
/// "Connexion au backend", avant de basculer sur `RemoteZoneRepository`
/// (le contrat de l'API Nexus n'a pas encore été confirmé). Pour basculer
/// une fois le contrat connu et testé :
///
/// ```dart
/// final zoneRepositoryProvider = Provider<ZoneRepository>((ref) {
///   return RemoteZoneRepository();
/// });
/// ```
final zoneRepositoryProvider = Provider<ZoneRepository>((ref) {
  return const MockZoneRepository();
});

/// Top 5 zones critiques. FutureProvider (plutôt qu'un Provider synchrone) :
/// même si le mock répond en 400ms, la forme async est celle qu'un vrai
/// appel HTTP aura — l'UI (voir dashboard_screen.dart) gère donc déjà
/// loading/erreur/données, pas seulement le cas "tout est prêt tout de
/// suite" qui ne survivra pas au branchement sur le backend réel.
final zonesProvider = FutureProvider<List<Zone>>((ref) {
  final repository = ref.watch(zoneRepositoryProvider);
  return repository.fetchZones();
});

class DashboardKpis {
  const DashboardKpis({
    required this.zonesCritiques,
    required this.signalementsEnCours,
    required this.modeleActif,
  });

  final int zonesCritiques;
  final int signalementsEnCours;
  final bool modeleActif;
}

/// Dérivé de [zonesProvider] : reste un AsyncValue pour que l'UI puisse
/// afficher le même état (loading/erreur/données) que pour les zones,
/// sans dupliquer d'appel réseau.
final kpisProvider = Provider<AsyncValue<DashboardKpis>>((ref) {
  final zonesAsync = ref.watch(zonesProvider);
  return zonesAsync.whenData((zones) {
    return DashboardKpis(
      // Compte uniquement les zones réellement critiques (score >= 75) —
      // `zones.length` comptait toutes les zones suivies, ce qui était
      // correct tant qu'elles l'étaient toutes, mais devient faux
      // maintenant que des zones fluides sont aussi affichées.
      zonesCritiques: zones.where((z) => z.isCritical).length,
      signalementsEnCours:
          zones.fold<int>(0, (sum, z) => sum + z.signalements),
      modeleActif: true,
    );
  });
});

/// Zone actuellement sélectionnée sur la carte réelle (tap sur un marqueur)
/// — équivalent du popup Leaflet ouvert au clic dans le fichier de référence.
final selectedZoneIdProvider = StateProvider<String?>((ref) => null);

/// Source des recommandations IA. **Mock par défaut** — voir README,
/// section "Recommandations IA". Pour basculer sur le backend une fois
/// l'endpoint confirmé, même principe que `zoneRepositoryProvider` :
///
/// ```dart
/// final recommendationRepositoryProvider = Provider<RecommendationRepository>((ref) {
///   return RemoteRecommendationRepository();
/// });
/// ```
final recommendationRepositoryProvider =
    Provider<RecommendationRepository>((ref) {
  return const MockRecommendationRepository();
});

/// Dépend de [zonesProvider] : les recommandations ne se (re)génèrent
/// qu'une fois les zones chargées, et se régénèrent automatiquement si les
/// zones changent (nouveau `fetchZones()`).
///
/// **Restreint aux zones critiques (score >= 75)** — décision produit :
/// un agent doit pouvoir scanner le panneau "Recommandations IA" d'un coup
/// d'œil sans filtrer mentalement les zones fluides/modérées. Restreindre
/// ici, à la source, plutôt qu'un simple filtre d'affichage : évite aussi
/// de générer (et payer, une fois un vrai LLM branché) des recommandations
/// pour des zones qui n'en ont pas besoin.
///
/// Compromis assumé : une zone modérée en forte hausse (ex: score 68,
/// tendance ↑) n'a pas de recommandation tant qu'elle n'atteint pas 75,
/// alors que c'est potentiellement le moment le plus utile pour agir. Si
/// ça devient un problème en usage réel, élargir `_isEligible` plutôt que
/// de changer le seuil de criticité partagé (`Zone.isCritical`).
bool _isEligibleForRecommendation(Zone zone) => zone.isCritical;

final recommendationsProvider =
    FutureProvider<List<ZoneRecommendation>>((ref) async {
  final zones = await ref.watch(zonesProvider.future);
  final eligibleZones = zones.where(_isEligibleForRecommendation).toList();
  if (eligibleZones.isEmpty) return const [];
  final repository = ref.watch(recommendationRepositoryProvider);
  return repository.fetchRecommendations(eligibleZones);
});

/// Recommandation d'une seule zone, dérivée de [recommendationsProvider]
/// (même source que le panneau du bas — pas un second appel qui pourrait
/// diverger). Retourne `null` en cas de succès sans recommandation pour
/// cette zone (zone non éligible, voir `_isEligibleForRecommendation`) :
/// à distinguer d'un état de chargement/erreur, géré par l'AsyncValue
/// englobante.
final zoneRecommendationProvider =
    Provider.family<AsyncValue<ZoneRecommendation?>, String>((ref, zoneId) {
  final recosAsync = ref.watch(recommendationsProvider);
  return recosAsync.whenData((recos) {
    for (final reco in recos) {
      if (reco.zoneId == zoneId) return reco;
    }
    return null;
  });
});

/// Source de l'historique du score moyen (graphe de tendance). **Mock
/// seedé par défaut** — voir README, section "Vue d'ensemble (tendance)" :
/// ce n'est pas un vrai historique tant qu'aucun endpoint backend ne
/// l'expose.
final trendRepositoryProvider = Provider<TrendRepository>((ref) {
  return const MockTrendRepository();
});

final trendProvider = FutureProvider<List<ScoreTrendPoint>>((ref) async {
  final zones = await ref.watch(zonesProvider.future);
  final repository = ref.watch(trendRepositoryProvider);
  return repository.fetchTrend(zones);
});

/// Historique pour UNE zone (sparkline du panneau détail). `.family` sur
/// l'id plutôt que sur la `Zone` entière : Riverpod compare par égalité et
/// un `String` id est un cache key stable, alors que reconstruire une
/// nouvelle instance `Zone` à chaque frame casserait le cache.
final zoneTrendProvider =
    FutureProvider.family<List<ScoreTrendPoint>, String>((ref, zoneId) async {
  final zones = await ref.watch(zonesProvider.future);
  final zone = zones.firstWhere(
    (z) => z.id == zoneId,
    orElse: () => throw StateError('Zone $zoneId introuvable'),
  );
  final repository = ref.watch(trendRepositoryProvider);
  return repository.fetchZoneTrend(zone);
});

/// Source des signalements individuels par zone (détail derrière le compte
/// `zone.signalements`). **Mock par défaut** — voir README. Pour basculer
/// sur le backend une fois l'endpoint confirmé, même principe que les
/// autres repositories de ce fichier.
final reportRepositoryProvider = Provider<ReportRepository>((ref) {
  return const MockReportRepository();
});

final reportsProvider = FutureProvider<List<ZoneReport>>((ref) async {
  final zones = await ref.watch(zonesProvider.future);
  final repository = ref.watch(reportRepositoryProvider);
  return repository.fetchReports(zones);
});

/// Signalements d'une seule zone, dérivés de [reportsProvider] (pas un
/// nouvel appel réseau — juste un filtre côté client).
final zoneReportsProvider =
    Provider.family<AsyncValue<List<ZoneReport>>, String>((ref, zoneId) {
  final reportsAsync = ref.watch(reportsProvider);
  return reportsAsync.whenData(
    (reports) => reports.where((r) => r.zoneId == zoneId).toList(),
  );
});

// ---------------------------------------------------------------------------
// Recherche / filtre / tri du tableau des zones (task 35).
// ---------------------------------------------------------------------------

enum ZoneSeverityFilter { toutes, critique, modere, fluide }

extension ZoneSeverityFilterUi on ZoneSeverityFilter {
  String get label {
    switch (this) {
      case ZoneSeverityFilter.toutes:
        return 'Toutes';
      case ZoneSeverityFilter.critique:
        return 'Critique';
      case ZoneSeverityFilter.modere:
        return 'Modérée';
      case ZoneSeverityFilter.fluide:
        return 'Fluide';
    }
  }

  bool matches(Zone zone) {
    switch (this) {
      case ZoneSeverityFilter.toutes:
        return true;
      case ZoneSeverityFilter.critique:
        return zone.isCritical;
      case ZoneSeverityFilter.modere:
        return !zone.isCritical && zone.score >= 50;
      case ZoneSeverityFilter.fluide:
        return zone.score < 50;
    }
  }
}

enum ZoneSort { scoreDesc, scoreAsc, nomAsc, signalementsDesc }

extension ZoneSortUi on ZoneSort {
  String get label {
    switch (this) {
      case ZoneSort.scoreDesc:
        return 'Score ↓';
      case ZoneSort.scoreAsc:
        return 'Score ↑';
      case ZoneSort.nomAsc:
        return 'Nom (A→Z)';
      case ZoneSort.signalementsDesc:
        return 'Signalements ↓';
    }
  }

  int compare(Zone a, Zone b) {
    switch (this) {
      case ZoneSort.scoreDesc:
        return b.score.compareTo(a.score);
      case ZoneSort.scoreAsc:
        return a.score.compareTo(b.score);
      case ZoneSort.nomAsc:
        return a.nom.compareTo(b.nom);
      case ZoneSort.signalementsDesc:
        return b.signalements.compareTo(a.signalements);
    }
  }
}

final zoneSearchQueryProvider = StateProvider<String>((ref) => '');
final zoneSeverityFilterProvider =
    StateProvider<ZoneSeverityFilter>((ref) => ZoneSeverityFilter.toutes);
final zoneSortProvider = StateProvider<ZoneSort>((ref) => ZoneSort.scoreDesc);

/// Zones filtrées/triées pour le tableau. Les zones critiques restent
/// toujours visibles en priorité par défaut (tri par score décroissant) —
/// le filtre et la recherche ne les masquent que si l'autorité le demande
/// explicitement (ex : filtre "Fluide" seul).
final filteredSortedZonesProvider = Provider<AsyncValue<List<Zone>>>((ref) {
  final zonesAsync = ref.watch(zonesProvider);
  final query = ref.watch(zoneSearchQueryProvider).trim().toLowerCase();
  final severityFilter = ref.watch(zoneSeverityFilterProvider);
  final sort = ref.watch(zoneSortProvider);

  return zonesAsync.whenData((zones) {
    final filtered = zones
        .where((z) => severityFilter.matches(z))
        .where((z) => query.isEmpty || z.nom.toLowerCase().contains(query))
        .toList();
    filtered.sort(sort.compare);
    return filtered;
  });
});
