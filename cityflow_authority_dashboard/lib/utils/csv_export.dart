// ignore_for_file: deprecated_member_use
import 'dart:html' as html;

import '../models/zone.dart';

/// Export CSV fonctionnel (vraie génération + téléchargement de fichier),
/// équivalent de exportCsv() dans le HTML d'origine. Utilise dart:html,
/// donc CE PROJET EST WEB-ONLY (flutter run -d chrome / flutter build web).
///
/// dart:html est marqué deprecated au profit de package:web + dart:js_interop,
/// mais reste fonctionnel et suffisant pour ce MVP. Migrer si le projet
/// grandit au-delà de la démo jury.
void exportZonesToCsv(List<Zone> zones) {
  final rows = <List<String>>[
    ['Zone', 'Score_T15', 'Signalements', 'Meteo', 'Tendance'],
    for (final z in zones)
      [
        z.nom,
        '${z.score}',
        '${z.signalements}',
        z.meteo ?? '-',
        z.tendance == Tendance.hausse ? 'hausse' : 'stable',
      ],
  ];

  final csv = rows.map((r) => r.join(',')).join('\n');
  final blob = html.Blob([csv], 'text/csv;charset=utf-8;');
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)
    ..download = 'cityflow_zones_critiques.csv'
    ..style.display = 'none';
  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  html.Url.revokeObjectUrl(url);
}
