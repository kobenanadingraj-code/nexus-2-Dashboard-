import 'package:flutter/material.dart';

import '../models/zone.dart';
import '../theme/app_theme.dart';

/// Couleur par sévérité — seuils partagés par la carte (city_map_pane.dart),
/// le tableau (zones_table_pane.dart) et le donut de répartition
/// (severity_distribution_chart.dart) : <50 fluide, 50-74 modéré,
/// >=75 critique. Centralisé ici pour ne pas dupliquer les seuils.
Color severityColor(Zone zone) {
  if (zone.isCritical) return AppColors.coral;
  if (zone.score >= 50) return AppColors.amber;
  return AppColors.teal;
}

/// Même seuils que [severityColor], mais à partir d'un score brut — utile
/// quand on n'a qu'un point de tendance (ex : dernier point d'une
/// sparkline) et pas l'objet [Zone] complet.
Color severityColorForScore(num score) {
  if (score >= 75) return AppColors.coral;
  if (score >= 50) return AppColors.amber;
  return AppColors.teal;
}
