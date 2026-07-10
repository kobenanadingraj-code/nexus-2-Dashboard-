import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/api_config.dart';
import '../models/zone.dart';
import 'zone_repository.dart';

/// ⚠️ SQUELETTE NON VALIDÉ — ne pas activer sans avoir confirmé le contrat
/// réel de l'API backend Nexus (endpoint, forme du JSON, éventuelle auth).
///
/// Testé depuis l'environnement où ce code a été écrit : réponses vides sur
/// `/`, `/docs`, `/openapi.json`, `/api`, `/health` — soit un cold-start
/// Render (le service se réveille en 30-60s après une période d'inactivité
/// sur le plan gratuit), soit des routes différentes de celles devinées
/// ci-dessous. Avant de basculer `zoneRepositoryProvider` sur cette classe
/// (voir dashboard_providers.dart) :
///
///   1. Confirmer le chemin exact de l'endpoint (`/zones` est un pur
///      placeholder — peut être `/api/zones`, `/road-segments`, etc.).
///   2. Confirmer la forme du JSON retourné et ajuster `Zone.fromJson`
///      (models/zone.dart) en conséquence — le mapping actuel devine
///      plusieurs noms de champs plausibles mais n'a jamais été testé
///      contre une vraie réponse.
///   3. Ajouter l'authentification si le backend en exige une (header
///      `Authorization`, clé API, etc.) — rien n'est géré ici pour l'instant.
class RemoteZoneRepository implements ZoneRepository {
  RemoteZoneRepository({http.Client? client})
      : _client = client ?? http.Client();

  final http.Client _client;

  /// Chemin placeholder — À CONFIRMER avant usage réel.
  static const String _zonesPath = '/zones';

  @override
  Future<List<Zone>> fetchZones() async {
    final http.Response response;
    try {
      response = await _client
          .get(ApiConfig.uri(_zonesPath))
          .timeout(const Duration(seconds: 15));
    } catch (e) {
      throw ZoneRepositoryException(
        'Impossible de joindre $_zonesPath sur ${ApiConfig.baseUrl}',
        cause: e,
      );
    }

    if (response.statusCode != 200) {
      throw ZoneRepositoryException(
        'Réponse ${response.statusCode} de $_zonesPath : ${response.body}',
      );
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (e) {
      throw ZoneRepositoryException(
        'Réponse de $_zonesPath non-JSON ou malformée',
        cause: e,
      );
    }

    // Certaines API enveloppent la liste dans un objet ({"results": [...]}
    // ou {"zones": [...]}) plutôt que de retourner un tableau nu — on gère
    // les deux cas plausibles.
    final List<dynamic> list;
    if (decoded is List) {
      list = decoded;
    } else if (decoded is Map<String, dynamic>) {
      list = (decoded['results'] ?? decoded['zones'] ?? decoded['data'])
              as List<dynamic>? ??
          const [];
    } else {
      throw ZoneRepositoryException(
        'Forme de réponse inattendue de $_zonesPath : ${decoded.runtimeType}',
      );
    }

    try {
      return list
          .map((json) => Zone.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw ZoneRepositoryException(
        'Échec du parsing JSON -> Zone (schéma probablement différent de '
        "celui deviné dans Zone.fromJson)",
        cause: e,
      );
    }
  }

  void dispose() => _client.close();
}
