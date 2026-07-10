import '../models/zone.dart';

/// Source de données des zones critiques du dashboard autorité.
///
/// Deux implémentations :
/// - [MockZoneRepository] (actif par défaut, voir `zoneRepositoryProvider`
///   dans `dashboard_providers.dart`) : données statiques, fiable pour la
///   démo tant que le contrat de l'API backend n'est pas confirmé.
/// - `RemoteZoneRepository` (lib/data/remote_zone_repository.dart) :
///   squelette HTTP vers le backend Nexus. Pas activé par défaut — voir
///   README, section "Connexion au backend", avant de basculer dessus.
abstract class ZoneRepository {
  Future<List<Zone>> fetchZones();
}

/// Erreur levée par une implémentation de [ZoneRepository] en cas d'échec
/// réseau ou de réponse invalide — permet à l'UI de distinguer "en cours de
/// chargement" / "erreur" / "données prêtes" (voir AsyncValue côté UI).
class ZoneRepositoryException implements Exception {
  ZoneRepositoryException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() =>
      cause == null ? message : '$message (cause: $cause)';
}
