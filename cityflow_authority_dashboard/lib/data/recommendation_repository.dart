import '../models/zone.dart';
import '../models/zone_recommendation.dart';

/// Source des recommandations IA par zone critique.
///
/// - [MockRecommendationRepository] (actif par défaut) : texte généré par
///   template local (pas de vrai LLM) — suffisant pour démontrer l'UI
///   (chargement, contenu, bandeau de responsabilité) avant que le backend
///   soit branché. Voir README, section "Recommandations IA".
/// - `RemoteRecommendationRepository` (lib/data/remote_recommendation_repository.dart) :
///   squelette HTTP, non activé — même avertissement que RemoteZoneRepository.
abstract class RecommendationRepository {
  Future<List<ZoneRecommendation>> fetchRecommendations(List<Zone> zones);
}

/// Erreur levée en cas d'échec de génération/récupération des
/// recommandations — l'UI affiche alors un texte de repli (voir
/// RecommendationsPanel), jamais un plantage silencieux.
class RecommendationRepositoryException implements Exception {
  RecommendationRepositoryException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => cause == null ? message : '$message (cause: $cause)';
}
