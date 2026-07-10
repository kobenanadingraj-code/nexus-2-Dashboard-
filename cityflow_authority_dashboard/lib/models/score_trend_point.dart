/// Point d'historique du score moyen de congestion — utilisé par le graphe
/// de tendance (TrendChart). Voir MockTrendRepository pour l'avertissement
/// sur l'origine simulée de ces données tant que le backend n'expose pas
/// de vrai historique.
class ScoreTrendPoint {
  const ScoreTrendPoint({required this.time, required this.score});

  final DateTime time;
  final double score;
}
