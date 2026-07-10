import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/api_config.dart';
import '../models/zone.dart';
import '../models/zone_recommendation.dart';
import 'recommendation_repository.dart';

/// ⚠️ SQUELETTE NON VALIDÉ — même avertissement que RemoteZoneRepository
/// (lib/data/remote_zone_repository.dart) : le chemin `/recommendations`
/// est un pur placeholder, jamais testé contre le backend Nexus (voir
/// README, section "Connexion au backend"). Ne pas activer sans avoir
/// confirmé l'endpoint, la forme du JSON envoyé/reçu et l'éventuelle auth.
class RemoteRecommendationRepository implements RecommendationRepository {
  RemoteRecommendationRepository({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  /// Chemin placeholder — À CONFIRMER.
  static const String _path = '/recommendations';

  @override
  Future<List<ZoneRecommendation>> fetchRecommendations(
    List<Zone> zones,
  ) async {
    final http.Response response;
    try {
      response = await _client
          .post(
            ApiConfig.uri(_path),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode({'zoneIds': zones.map((z) => z.id).toList()}),
          )
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      throw RecommendationRepositoryException(
        'Impossible de joindre $_path sur ${ApiConfig.baseUrl}',
        cause: e,
      );
    }

    if (response.statusCode != 200) {
      throw RecommendationRepositoryException(
        'Réponse ${response.statusCode} de $_path : ${response.body}',
      );
    }

    try {
      final decoded = jsonDecode(response.body) as List<dynamic>;
      return decoded.map((json) {
        final map = json as Map<String, dynamic>;
        return ZoneRecommendation(
          zoneId: (map['zoneId'] ?? map['zone_id']).toString(),
          zoneNom: (map['zoneNom'] ?? map['zone'] ?? '').toString(),
          texte:
              (map['texte'] ?? map['text'] ?? map['recommendation'] ?? '')
                  .toString(),
        );
      }).toList();
    } catch (e) {
      throw RecommendationRepositoryException(
        'Échec du parsing JSON -> ZoneRecommendation (schéma probablement '
        'différent de celui deviné ici)',
        cause: e,
      );
    }
  }

  void dispose() => _client.close();
}
