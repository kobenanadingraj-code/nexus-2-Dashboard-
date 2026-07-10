/// Configuration de connexion au backend CityFlow ("Nexus").
///
/// Base URL fournie par l'utilisateur. Aucun endpoint n'a pu être vérifié
/// depuis l'environnement où ce code a été écrit : réponses vides testées
/// sur `/`, `/docs`, `/openapi.json`, `/api`, `/health` (cold-start Render
/// possible, ou routes simplement différentes). Tant que le contrat exact
/// n'est pas confirmé, [RemoteZoneRepository] reste un squelette non activé
/// — voir README, section "Connexion au backend".
class ApiConfig {
  ApiConfig._();

  static const String baseUrl = 'https://cityflow-backend-vhz5.onrender.com';

  /// Construit une URL complète à partir d'un chemin relatif, ex:
  /// `ApiConfig.uri('/zones')`.
  static Uri uri(String path, [Map<String, dynamic>? query]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$baseUrl$normalizedPath').replace(
      queryParameters:
          query?.map((key, value) => MapEntry(key, '$value')),
    );
  }
}
