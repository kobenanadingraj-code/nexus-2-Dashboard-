/// Type de signalement — mêmes valeurs que l'app citoyenne
/// (cityflow_citizen_app/lib/models/report_type.dart) pour rester cohérent
/// entre les deux apps si elles finissent par partager un backend commun.
enum ReportKind { ralentissement, accident, bloquee, inondation }

extension ReportKindUi on ReportKind {
  String get label {
    switch (this) {
      case ReportKind.ralentissement:
        return 'Ralentissement';
      case ReportKind.accident:
        return 'Accident';
      case ReportKind.bloquee:
        return 'Route bloquée';
      case ReportKind.inondation:
        return 'Inondation';
    }
  }

  String get emoji {
    switch (this) {
      case ReportKind.ralentissement:
        return '🚧';
      case ReportKind.accident:
        return '⚠️';
      case ReportKind.bloquee:
        return '⛔';
      case ReportKind.inondation:
        return '💧';
    }
  }
}

/// Signalement individuel sur une zone — détail derrière le simple compte
/// affiché dans le tableau (`zone.signalements`). Voir
/// MockReportRepository : générés de façon cohérente avec ce compte, pas
/// une donnée indépendante inventée séparément.
class ZoneReport {
  const ZoneReport({
    required this.id,
    required this.zoneId,
    required this.kind,
    required this.time,
  });

  final String id;
  final String zoneId;
  final ReportKind kind;
  final DateTime time;
}
