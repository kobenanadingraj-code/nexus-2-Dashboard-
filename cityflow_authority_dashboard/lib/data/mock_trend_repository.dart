import 'dart:math';

import '../models/score_trend_point.dart';
import '../models/zone.dart';
import 'trend_repository.dart';

/// ⚠️ HISTORIQUE SIMULÉ — voir README, section "Vue d'ensemble (tendance)".
///
/// Génère une marche pseudo-aléatoire **seedée** (donc reproductible d'un
/// lancement à l'autre, jamais un historique différent à chaque rechargement)
/// ancrée sur le score actuel (moyenne globale, ou score d'une zone
/// précise). Ce n'est PAS un vrai historique de trafic — juste de quoi
/// démontrer le graphe de tendance avant que le backend expose un endpoint
/// d'historique réel.
class MockTrendRepository implements TrendRepository {
  const MockTrendRepository();

  static const int _pointCount = 12; // 3h d'historique, pas de 15 min
  static const int _globalSeed = 42;

  @override
  Future<List<ScoreTrendPoint>> fetchTrend(List<Zone> zones) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (zones.isEmpty) return const [];
    final currentAvg =
        zones.fold<int>(0, (sum, z) => sum + z.score) / zones.length;
    return _walk(anchor: currentAvg, seed: _globalSeed);
  }

  @override
  Future<List<ScoreTrendPoint>> fetchZoneTrend(Zone zone) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    // Seed dérivé de l'id de la zone : chaque zone a une forme d'historique
    // différente mais stable, sans dépendre d'un état partagé.
    return _walk(anchor: zone.score.toDouble(), seed: zone.id.hashCode);
  }

  List<ScoreTrendPoint> _walk({required double anchor, required int seed}) {
    final random = Random(seed);
    final now = DateTime.now();

    final scores = List<double>.filled(_pointCount, 0);
    scores[_pointCount - 1] = anchor;
    for (var i = _pointCount - 2; i >= 0; i--) {
      final drift = (random.nextDouble() - 0.5) * 10;
      scores[i] = (scores[i + 1] - drift).clamp(5, 98);
    }

    return List.generate(_pointCount, (i) {
      final minutesAgo = (_pointCount - 1 - i) * 15;
      return ScoreTrendPoint(
        time: now.subtract(Duration(minutes: minutesAgo)),
        score: scores[i],
      );
    });
  }
}
