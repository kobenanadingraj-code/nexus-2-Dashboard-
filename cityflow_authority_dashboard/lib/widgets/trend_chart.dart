import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/score_trend_point.dart';
import '../providers/dashboard_providers.dart';
import '../theme/app_theme.dart';

/// Graphe de tendance du score moyen de congestion sur les dernières
/// heures. Badge "Historique simulé" **toujours visible** (pas seulement
/// au survol) : voir MockTrendRepository pour le détail de la génération.
class TrendChart extends ConsumerWidget {
  const TrendChart({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trendAsync = ref.watch(trendProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'TENDANCE — SCORE MOYEN',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(width: 8),
            const _SimulatedBadge(),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 150,
          child: trendAsync.when(
            data: (points) =>
                points.isEmpty ? const _TrendEmpty() : _TrendLineChart(points: points),
            loading: () => const Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.blue,
                ),
              ),
            ),
            error: (error, stackTrace) => const _TrendFallback(),
          ),
        ),
      ],
    );
  }
}

class _SimulatedBadge extends StatelessWidget {
  const _SimulatedBadge();

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message:
          'Historique généré localement (marche seedée, déterministe) — '
          'pas de vraie donnée tant que le backend n\'expose pas '
          'd\'endpoint historique.',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.amber.withOpacity(0.14),
          border: Border.all(color: AppColors.amber.withOpacity(0.4)),
          borderRadius: BorderRadius.circular(100),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.science_outlined, size: 11, color: AppColors.amber),
            SizedBox(width: 4),
            Text(
              'Historique simulé',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppColors.amber,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendLineChart extends StatelessWidget {
  const _TrendLineChart({required this.points});

  final List<ScoreTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final spots = [
      for (var i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].score),
    ];

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: 100,
        gridData: FlGridData(
          drawVerticalLine: false,
          horizontalInterval: 25,
          getDrawingHorizontalLine: (value) => const FlLine(
            color: AppColors.line,
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 25,
              reservedSize: 28,
              getTitlesWidget: (value, meta) => Text(
                '${value.toInt()}',
                style: const TextStyle(fontSize: 10, color: AppColors.muted),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              interval: (points.length / 4).ceilToDouble(),
              getTitlesWidget: (value, meta) {
                final i = value.toInt();
                if (i < 0 || i >= points.length) return const SizedBox.shrink();
                final t = points[i].time;
                final label =
                    '${t.hour.toString().padLeft(2, '0')}h${t.minute.toString().padLeft(2, '0')}';
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    label,
                    style: const TextStyle(fontSize: 9, color: AppColors.muted),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipColor: (spot) => AppColors.surface3,
            getTooltipItems: (touchedSpots) => touchedSpots
                .map(
                  (s) => LineTooltipItem(
                    '${s.y.round()}',
                    const TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.blue,
            barWidth: 2.5,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.blue.withOpacity(0.12),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendEmpty extends StatelessWidget {
  const _TrendEmpty();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Pas assez de données pour une tendance',
        style: TextStyle(fontSize: 12, color: AppColors.muted),
      ),
    );
  }
}

class _TrendFallback extends StatelessWidget {
  const _TrendFallback();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'Tendance indisponible pour le moment',
        style: TextStyle(fontSize: 12, color: AppColors.muted),
      ),
    );
  }
}
