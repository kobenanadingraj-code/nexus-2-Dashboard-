import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/zone.dart';
import '../providers/dashboard_providers.dart';
import '../theme/app_theme.dart';
import '../utils/csv_export.dart';
import '../widgets/city_map_pane.dart';
import '../widgets/dash_footer.dart';
import '../widgets/kpi_row.dart';
import '../widgets/recommendations_panel.dart';
import '../widgets/severity_distribution_chart.dart';
import '../widgets/trend_chart.dart';
import '../widgets/zone_detail_panel.dart';
import '../widgets/zones_table_pane.dart';

/// Dashboard autorité — occupe tout l'écran (topbar + KPIs fixes, contenu
/// scrollable au milieu, footer fixe en bas), comme un vrai tableau de bord
/// applicatif plutôt qu'une carte centrée dans une page de mockup.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final zonesAsync = ref.watch(zonesProvider);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            const _TopBar(),
            Expanded(
              child: zonesAsync.when(
                data: (zones) => _DashboardBody(zones: zones),
                loading: () => const _DashboardLoading(),
                error: (error, stackTrace) => _DashboardError(
                  error: error,
                  onRetry: () => ref.invalidate(zonesProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardBody extends ConsumerWidget {
  const _DashboardBody({required this.zones});

  final List<Zone> zones;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kpis = ref.watch(kpisProvider).value ??
        DashboardKpis(
          zonesCritiques: zones.where((z) => z.isCritical).length,
          signalementsEnCours:
              zones.fold<int>(0, (sum, z) => sum + z.signalements),
          modeleActif: true,
        );

    return Column(
      children: [
        KpiRow(kpis: kpis),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DecoratedBox(
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppColors.line)),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth > 860;
                      final distribution = Padding(
                        padding: const EdgeInsets.all(18),
                        child: SeverityDistributionChart(zones: zones),
                      );
                      final trend = const Padding(
                        padding: EdgeInsets.all(18),
                        child: TrendChart(),
                      );
                      if (wide) {
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: DecoratedBox(
                                  decoration: const BoxDecoration(
                                    border: Border(
                                      right: BorderSide(color: AppColors.line),
                                    ),
                                  ),
                                  child: distribution,
                                ),
                              ),
                              Expanded(flex: 2, child: trend),
                            ],
                          ),
                        );
                      }
                      return Column(
                        children: [
                          DecoratedBox(
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: AppColors.line),
                              ),
                            ),
                            child: distribution,
                          ),
                          trend,
                        ],
                      );
                    },
                  ),
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final wide = constraints.maxWidth > 860;
                    final veryWide = constraints.maxWidth > 1280;
                    final mapPane = Padding(
                      padding: const EdgeInsets.all(18),
                      child: CityMapPane(zones: zones),
                    );
                    final tablePane = const Padding(
                      padding: EdgeInsets.all(18),
                      child: ZonesTablePane(),
                    );
                    final detailPane = Padding(
                      padding: const EdgeInsets.all(18),
                      child: ZoneDetailPanel(zones: zones),
                    );
                    if (veryWide) {
                      // Écran large : carte, tableau et détail côte à côte —
                      // sélectionner une zone n'occulte jamais la carte ni
                      // le tableau (les trois restent visibles ensemble).
                      return IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: 9,
                              child: DecoratedBox(
                                decoration: const BoxDecoration(
                                  border: Border(
                                    right: BorderSide(color: AppColors.line),
                                  ),
                                ),
                                child: mapPane,
                              ),
                            ),
                            Expanded(
                              flex: 8,
                              child: DecoratedBox(
                                decoration: const BoxDecoration(
                                  border: Border(
                                    right: BorderSide(color: AppColors.line),
                                  ),
                                ),
                                child: tablePane,
                              ),
                            ),
                            Expanded(flex: 7, child: detailPane),
                          ],
                        ),
                      );
                    }
                    if (wide) {
                      // Écran moyen : carte + tableau côte à côte, détail en
                      // dessous sur toute la largeur (pas assez de place
                      // pour 3 colonnes lisibles).
                      return Column(
                        children: [
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  flex: 11,
                                  child: DecoratedBox(
                                    decoration: const BoxDecoration(
                                      border: Border(
                                        right:
                                            BorderSide(color: AppColors.line),
                                      ),
                                    ),
                                    child: mapPane,
                                  ),
                                ),
                                Expanded(flex: 10, child: tablePane),
                              ],
                            ),
                          ),
                          DecoratedBox(
                            decoration: const BoxDecoration(
                              border: Border(
                                top: BorderSide(color: AppColors.line),
                              ),
                            ),
                            child: detailPane,
                          ),
                        ],
                      );
                    }
                    return Column(
                      children: [
                        DecoratedBox(
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: AppColors.line),
                            ),
                          ),
                          child: mapPane,
                        ),
                        DecoratedBox(
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: AppColors.line),
                            ),
                          ),
                          child: tablePane,
                        ),
                        detailPane,
                      ],
                    );
                  },
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: AppColors.line)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: RecommendationsPanel(),
                  ),
                ),
              ],
            ),
          ),
        ),
        DashFooter(
          modeleActif: kpis.modeleActif,
          onExport: () => exportZonesToCsv(zones),
        ),
      ],
    );
  }
}

/// État de chargement — placeholder réaliste (le mock simule 400ms de
/// latence justement pour que cet état soit visible et testé, plutôt que
/// masqué par des données instantanées).
class _DashboardLoading extends StatelessWidget {
  const _DashboardLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColors.teal,
            ),
          ),
          SizedBox(height: 14),
          Text(
            'Chargement des zones critiques…',
            style: TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// État d'erreur — indispensable dès qu'on dépend d'un appel réseau réel
/// (backend endormi, timeout, JSON inattendu...) : jamais d'écran blanc
/// silencieux, toujours un message + un bouton pour relancer.
class _DashboardError extends StatelessWidget {
  const _DashboardError({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420),
        padding: const EdgeInsets.all(24),
        margin: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.surface2,
          border: Border.all(color: AppColors.coral.withOpacity(0.4)),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.error_outline_rounded, color: AppColors.coral, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Échec du chargement des zones critiques',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                      color: AppColors.text,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '$error',
              style: const TextStyle(fontSize: 12, color: AppColors.muted),
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 16),
              label: const Text('Réessayer'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.text,
                side: const BorderSide(color: AppColors.line),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: const BoxDecoration(
        color: AppColors.surface2,
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  gradient: AppColors.flowGradient,
                  borderRadius: BorderRadius.circular(7),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'CityFlow AI — Console',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.surface3,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
              'Autorité · Direction des Transports',
              style: AppTheme.mono(fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }
}
