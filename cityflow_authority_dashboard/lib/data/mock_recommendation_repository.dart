import '../models/zone.dart';
import '../models/zone_recommendation.dart';
import 'recommendation_repository.dart';

/// Génère un texte de recommandation par template local (pas de LLM réel) —
/// suffisant pour démontrer l'UI (chargement, contenu, bandeau de
/// responsabilité) avant que le vrai backend IA soit branché. À remplacer
/// par `RemoteRecommendationRepository` une fois l'endpoint confirmé.
class MockRecommendationRepository implements RecommendationRepository {
  const MockRecommendationRepository();

  @override
  Future<List<ZoneRecommendation>> fetchRecommendations(
    List<Zone> zones,
  ) async {
    // Latence volontairement plus longue que celle des zones (400ms) : une
    // vraie génération LLM est plus lente qu'une lecture de base de données.
    // Sert aussi à garder l'état de chargement visible/testable.
    await Future<void>.delayed(const Duration(milliseconds: 900));
    return zones.map(_recommendationFor).toList();
  }

  ZoneRecommendation _recommendationFor(Zone zone) {
    final buffer = StringBuffer();

    // Distinction fluide/modéré/critique par seuil de score — mêmes seuils
    // que severity_color.dart (<50 fluide, 50-74 modéré, >=75 critique).
    // Ne pas fusionner fluide et modéré : une zone à 15 n'est pas "modérée".
    if (zone.isCritical) {
      final hausse = zone.tendance == Tendance.hausse;
      buffer.write(
        'Zone critique (score ${zone.score}${hausse ? ', en hausse' : ''}). ',
      );
    } else if (zone.score >= 50) {
      buffer.write('Congestion modérée (score ${zone.score}). ');
    } else {
      buffer.write('Trafic fluide (score ${zone.score}). ');
    }

    if (zone.zoneInondable && zone.meteo != null) {
      buffer.write(
        'Segment historiquement inondable avec ${zone.meteo!.toLowerCase()} '
        'en cours : envisager une déviation temporaire et un renfort '
        'agents sur les axes voisins.',
      );
    } else if (zone.signalements >= 3) {
      buffer.write(
        '${zone.signalements} signalements actifs sur ce segment : un '
        'retour terrain permettrait de confirmer avant toute action.',
      );
    } else {
      buffer.write(
        'Aucune action urgente identifiée pour le moment — surveillance '
        'standard suffisante.',
      );
    }

    return ZoneRecommendation(
      zoneId: zone.id,
      zoneNom: zone.nom,
      texte: buffer.toString(),
    );
  }
}
