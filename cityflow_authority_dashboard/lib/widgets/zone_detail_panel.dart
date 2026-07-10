import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/score_trend_point.dart';
import '../models/zone.dart';
import '../models/zone_recommendation.dart';
import '../models/zone_report.dart';
import '../providers/dashboard_providers.dart';
import '../theme/app_theme.dart';
import '../utils/severity_color.dart';

/// Panneau "Détail de la zone" — drill-down sur la zone sélectionnée (tap
/// sur un marqueur de la carte ou une ligne du tableau, même
/// `selectedZoneIdProvider` que le popup carte).
///
/// Regroupe trois choses qu'une autorité regarde ensemble avant de décider
/// d'une action terrain : pourquoi le score est ce qu'il est, quels
/// signalements concrets l'expliquent, et comment il évolue.
class ZoneDetailPanel extends ConsumerWidget {
  const ZoneDetailPanel({super.key, required this.zones});

  final List<Zone> zones;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedId = ref.watch(selectedZoneIdProvider);
    Zone? zone;
    for (final z in zones) {
      if (z.id == selectedId) zone = z;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'DÉTAIL DE LA ZONE',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 12),
        if (zone == null)
          const _NoSelection()
        else
          _ZoneDetailContent(zone: zone),
      ],
    );
  }
}

class _NoSelection extends StatelessWidget {
  const _NoSelection();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        'Sélectionnez une zone sur la carte ou dans le tableau pour voir '
        'le détail (facteurs du score, signalements, tendance).',
        style: TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.4),
      ),
    );
  }
}

class _ZoneDetailContent extends ConsumerWidget {
  const _ZoneDetailContent({required this.zone});

  final Zone zone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final factors = zone.factors;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        border: Border.all(color: AppColors.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  zone.nom,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: AppColors.text,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: severityColor(zone).withOpacity(0.16),
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  '${zone.score}',
                  style: AppTheme.mono(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: severityColor(zone),
                    letterSpacing: 0,
                  ),
                ),
              ),
            ],
          ),
          if (zone.zoneInondable) ...[
            const SizedBox(height: 4),
            const Text(
              '💧 zone historiquement inondable',
              style: TextStyle(fontSize: 11.5, color: AppColors.blue),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Pourquoi ce score ?',
            style: AppTheme.mono(fontSize: 11, letterSpacing: 0.4),
          ),
          const SizedBox(height: 10),
          if (factors == null)
            const Text(
              'Facteurs non disponibles pour cette zone.',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            )
          else ...[
            _FactorBar(
              label: 'Historique',
              value: factors.historique,
              color: AppColors.blue,
            ),
            _FactorBar(
              label: 'Météo',
              value: factors.meteo,
              color: AppColors.amber,
            ),
            _FactorBar(
              label: 'Signalements',
              value: factors.signalements,
              color: AppColors.coral,
              isLast: true,
            ),
          ],
          const SizedBox(height: 18),
          Text(
            'Proposition de l\'IA',
            style: AppTheme.mono(fontSize: 11, letterSpacing: 0.4),
          ),
          const SizedBox(height: 8),
          _ZoneRecommendationSection(zone: zone),
          const SizedBox(height: 18),
          Row(
            children: [
              Text(
                'Tendance (3h)',
                style: AppTheme.mono(fontSize: 11, letterSpacing: 0.4),
              ),
              const SizedBox(width: 8),
              const _MiniSimulatedBadge(),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 70,
            child: _ZoneSparkline(zoneId: zone.id),
          ),
          const SizedBox(height: 18),
          Text(
            'Signalements récents',
            style: AppTheme.mono(fontSize: 11, letterSpacing: 0.4),
          ),
          const SizedBox(height: 8),
          _ZoneReportsList(zoneId: zone.id),
        ],
      ),
    );
  }
}

class _FactorBar extends StatelessWidget {
  const _FactorBar({
    required this.label,
    required this.value,
    required this.color,
    this.isLast = false,
  });

  final String label;
  final int value;
  final Color color;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label,
                  style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
              Text('$value%',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: Container(
              height: 6,
              color: AppColors.surface3,
              alignment: Alignment.centerLeft,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeOut,
                    width: constraints.maxWidth * (value.clamp(0, 100) / 100),
                    height: 6,
                    color: color,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Proposition de l'IA" dans le panneau détail — dérivée de la même
/// source que le panneau `RecommendationsPanel` (voir
/// `zoneRecommendationProvider`), jamais un second appel indépendant qui
/// pourrait afficher un texte différent pour la même zone.
class _ZoneRecommendationSection extends ConsumerWidget {
  const _ZoneRecommendationSection({required this.zone});

  final Zone zone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!zone.isCritical) {
      return const _RecommendationNotEligible();
    }

    final recoAsync = ref.watch(zoneRecommendationProvider(zone.id));

    return recoAsync.when(
      data: (reco) => reco == null
          ? const _RecommendationUnavailable()
          : _RecommendationCardCompact(recommendation: reco),
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox(
              width: 13,
              height: 13,
              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.blue),
            ),
            SizedBox(width: 8),
            Text(
              'Génération…',
              style: TextStyle(fontSize: 11.5, color: AppColors.muted),
            ),
          ],
        ),
      ),
      error: (error, stackTrace) => const _RecommendationUnavailable(),
    );
  }
}

class _RecommendationCardCompact extends StatelessWidget {
  const _RecommendationCardCompact({required this.recommendation});

  final ZoneRecommendation recommendation;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.blue.withOpacity(0.08),
        border: Border.all(color: AppColors.blue.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.auto_awesome_rounded,
                  size: 12, color: AppColors.blue),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  recommendation.texte,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.text,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Suggestion, pas une directive — décision réservée à l\'agent.',
            style: TextStyle(
              fontSize: 10,
              fontStyle: FontStyle.italic,
              color: AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

/// Zone non critique sélectionnée : pas d'appel généré (voir
/// `_isEligibleForRecommendation` dans dashboard_providers.dart), donc pas
/// de zone vide silencieuse — l'agent doit comprendre pourquoi il n'y a
/// rien ici plutôt que de croire à un bug.
class _RecommendationNotEligible extends StatelessWidget {
  const _RecommendationNotEligible();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Pas de recommandation générée — réservée aux zones critiques '
      '(score ≥ 75).',
      style: TextStyle(fontSize: 11.5, color: AppColors.muted),
    );
  }
}

class _RecommendationUnavailable extends StatelessWidget {
  const _RecommendationUnavailable();

  @override
  Widget build(BuildContext context) {
    return const Text(
      'Recommandation indisponible pour le moment.',
      style: TextStyle(fontSize: 11.5, color: AppColors.muted),
    );
  }
}

class _MiniSimulatedBadge extends StatelessWidget {
  const _MiniSimulatedBadge();

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message:
          'Historique généré localement (marche seedée, déterministe) — '
          'pas de vraie donnée tant que le backend n\'expose pas '
          'd\'endpoint historique par zone.',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: AppColors.amber.withOpacity(0.14),
          border: Border.all(color: AppColors.amber.withOpacity(0.4)),
          borderRadius: BorderRadius.circular(100),
        ),
        child: const Text(
          'simulé',
          style: TextStyle(
            fontSize: 9,
            fontWeight: FontWeight.w600,
            color: AppColors.amber,
          ),
        ),
      ),
    );
  }
}

class _ZoneSparkline extends ConsumerWidget {
  const _ZoneSparkline({required this.zoneId});

  final String zoneId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trendAsync = ref.watch(zoneTrendProvider(zoneId));

    return trendAsync.when(
      data: (points) {
        if (points.isEmpty) {
          return const Center(
            child: Text(
              'Pas assez de données',
              style: TextStyle(fontSize: 11, color: AppColors.muted),
            ),
          );
        }
        return _SparklineChart(points: points);
      },
      loading: () => const Center(
        child: SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.blue),
        ),
      ),
      error: (error, stackTrace) => const Center(
        child: Text(
          'Tendance indisponible',
          style: TextStyle(fontSize: 11, color: AppColors.muted),
        ),
      ),
    );
  }
}

class _SparklineChart extends StatelessWidget {
  const _SparklineChart({required this.points});

  final List<ScoreTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final spots = [
      for (var i = 0; i < points.length; i++)
        FlSpot(i.toDouble(), points[i].score),
    ];
    final last = points.last.score;

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: 100,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(show: false),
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
            color: severityColorForScore(last),
            barWidth: 2,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: severityColorForScore(last).withOpacity(0.12),
            ),
          ),
        ],
      ),
    );
  }
}

class _ZoneReportsList extends ConsumerWidget {
  const _ZoneReportsList({required this.zoneId});

  final String zoneId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportsAsync = ref.watch(zoneReportsProvider(zoneId));

    return reportsAsync.when(
      data: (reports) {
        if (reports.isEmpty) {
          return const Text(
            'Aucun signalement actif sur cette zone.',
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          );
        }
        return Column(
          children: [
            for (final report in reports.take(6)) _ReportRow(report: report),
            if (reports.length > 6)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '+ ${reports.length - 6} autre(s) signalement(s)',
                  style:
                      const TextStyle(fontSize: 11, color: AppColors.muted),
                ),
              ),
          ],
        );
      },
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: SizedBox(
          width: 14,
          height: 14,
          child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.blue),
        ),
      ),
      error: (error, stackTrace) => const Text(
        'Signalements indisponibles pour le moment.',
        style: TextStyle(fontSize: 12, color: AppColors.muted),
      ),
    );
  }
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({required this.report});

  final ZoneReport report;

  @override
  Widget build(BuildContext context) {
    final minutesAgo = DateTime.now().difference(report.time).inMinutes;
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(report.kind.emoji, style: const TextStyle(fontSize: 13)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              report.kind.label,
              style: const TextStyle(fontSize: 12, color: AppColors.text),
            ),
          ),
          Text(
            'il y a ${minutesAgo}min',
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
