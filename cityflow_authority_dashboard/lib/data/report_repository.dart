import '../models/zone.dart';
import '../models/zone_report.dart';

/// Source des signalements individuels par zone (détail derrière le compte
/// `zone.signalements`).
///
/// - [MockReportRepository] (actif par défaut) : génère des signalements
///   cohérents avec `zone.signalements`, pas une donnée indépendante.
/// - `RemoteReportRepository` n'existe pas encore : le cahier des charges
///   backend (livré séparément) propose de l'adosser au modèle `Report`
///   déjà décrit dans le projet Django (dédoublonnage, throttling...).
abstract class ReportRepository {
  Future<List<ZoneReport>> fetchReports(List<Zone> zones);
}

class ReportRepositoryException implements Exception {
  ReportRepositoryException(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => cause == null ? message : '$message (cause: $cause)';
}
