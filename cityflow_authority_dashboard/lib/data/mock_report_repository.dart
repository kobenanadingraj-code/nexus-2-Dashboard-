import 'dart:math';

import '../models/zone.dart';
import '../models/zone_report.dart';
import 'report_repository.dart';

/// ⚠️ SIGNALEMENTS SIMULÉS — générés pour correspondre exactement au compte
/// `zone.signalements` déjà affiché (pas une donnée indépendante inventée
/// à côté), avec un type et une heure plausibles, seedés par zone (donc
/// stables d'un rechargement à l'autre). Voir README et le cahier des
/// charges backend pour la vraie source (`Report` model Django).
class MockReportRepository implements ReportRepository {
  const MockReportRepository();

  @override
  Future<List<ZoneReport>> fetchReports(List<Zone> zones) async {
    await Future<void>.delayed(const Duration(milliseconds: 350));
    final now = DateTime.now();
    final reports = <ZoneReport>[];

    for (final zone in zones) {
      final random = Random(zone.id.hashCode);
      for (var i = 0; i < zone.signalements; i++) {
        reports.add(
          ZoneReport(
            id: '${zone.id}-report-$i',
            zoneId: zone.id,
            kind: _kindFor(zone, random),
            time: now.subtract(Duration(minutes: 4 + random.nextInt(56))),
          ),
        );
      }
    }

    reports.sort((a, b) => b.time.compareTo(a.time));
    return reports;
  }

  ReportKind _kindFor(Zone zone, Random random) {
    if (zone.zoneInondable && zone.meteo != null) {
      // Zone inondable sous météo active : signalement d'inondation plus
      // probable, mais pas systématique.
      return random.nextDouble() < 0.6
          ? ReportKind.inondation
          : ReportKind.ralentissement;
    }
    final roll = random.nextDouble();
    if (roll < 0.55) return ReportKind.ralentissement;
    if (roll < 0.8) return ReportKind.bloquee;
    return ReportKind.accident;
  }
}
