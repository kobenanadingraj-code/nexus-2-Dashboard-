/// Recommandation générée pour une zone critique (pour l'instant simulée
/// côté front par template — voir MockRecommendationRepository).
///
/// ⚠️ Ce n'est PAS une directive automatique : la décision d'intervention
/// (déviation, fermeture, renfort agents...) reste humaine. Le bandeau de
/// responsabilité est affiché dans RecommendationsPanel, pas seulement en
/// commentaire ici — voir lib/widgets/recommendations_panel.dart.
class ZoneRecommendation {
  const ZoneRecommendation({
    required this.zoneId,
    required this.zoneNom,
    required this.texte,
  });

  final String zoneId;
  final String zoneNom;
  final String texte;
}
