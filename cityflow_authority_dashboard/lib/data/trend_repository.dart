import '../models/score_trend_point.dart';
import '../models/zone.dart';

/// Source de l'historique du score moyen de congestion (graphe de tendance).
///
/// - [MockTrendRepository] (actif par défaut) : marche pseudo-aléatoire
///   **seedée** (déterministe, pas de vraie donnée) ancrée sur le score
///   moyen actuel — voir README, section "Vue d'ensemble (tendance)".
/// - Une implémentation `RemoteTrendRepository` n'existe pas encore : elle
///   nécessite un endpoint d'historique côté backend qui n'existe pas
///   forcément aujourd'hui. À créer sur le même modèle que
///   `RemoteZoneRepository` une fois cet endpoint confirmé.
abstract class TrendRepository {
  Future<List<ScoreTrendPoint>> fetchTrend(List<Zone> zones);

  /// Historique pour une seule zone (panneau détail) — même principe que
  /// [fetchTrend] mais ancré sur le score de cette zone précisément.
  Future<List<ScoreTrendPoint>> fetchZoneTrend(Zone zone);
}

class TrendRepositoryException implements Exception {
  TrendRepositoryException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => cause == null ? message : '$message (cause: $cause)';
}
