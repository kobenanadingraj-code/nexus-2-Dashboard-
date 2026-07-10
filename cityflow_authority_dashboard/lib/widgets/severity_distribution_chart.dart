import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/zone.dart';
import '../theme/app_theme.dart';

/// Donut de répartition des zones par sévérité (Fluide/Modéré/Critique).
///
/// Données **réelles** (dérivées de la liste de zones déjà chargée) — pas
/// de donnée simulée ici, contrairement à TrendChart. Complète le tableau
/// détaillé par une lecture d'ensemble immédiate.
class SeverityDistributionChart extends StatelessWidget {
  const SeverityDistributionChart({super.key, required this.zones});

  final List<Zone> zones;

  @override
  Widget build(BuildContext context) {
    final fluide = zones.where((z) => z.score < 50).length;
    final modere = zones.where((z) => z.score >= 50 && z.score < 75).length;
    final critique = zones.where((z) => z.score >= 75).length;
    final total = zones.length;

    final severities = [
      _Severity('Fluide', fluide, AppColors.teal),
      _Severity('Modéré', modere, AppColors.amber),
      _Severity('Critique', critique, AppColors.coral),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'RÉPARTITION DES ZONES',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(
              width: 120,
              height: 120,
              child: total == 0
                  ? const Center(
                      child: Text(
                        'Aucune zone',
                        style: TextStyle(fontSize: 11, color: AppColors.muted),
                      ),
                    )
                  : PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 30,
                        sections: [
                          for (final s in severities)
                            if (s.count > 0)
                              PieChartSectionData(
                                value: s.count.toDouble(),
                                color: s.color,
                                title: '${s.count}',
                                radius: 24,
                                titleStyle: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.bg,
                                ),
                              ),
                        ],
                      ),
                    ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final s in severities)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Container(
                            width: 9,
                            height: 9,
                            decoration: BoxDecoration(
                              color: s.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${s.label} — ${s.count}/$total',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Severity {
  const _Severity(this.label, this.count, this.color);

  final String label;
  final int count;
  final Color color;
}
