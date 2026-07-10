import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/zone.dart';
import '../providers/dashboard_providers.dart';
import '../theme/app_theme.dart';
import '../utils/severity_color.dart';

/// Copie triée par score croissant, pour l'ordre de dessin des marqueurs
/// (voir commentaire dans le MarkerLayer plus bas).
List<Zone> _sortedForDrawing(List<Zone> zones) {
  return [...zones]..sort((a, b) => a.score.compareTo(b.score));
}

/// Équivalent de la carte réelle du fichier
/// CityFlow_carte_reelle_vs_schematique.html : flutter_map + tuiles CartoDB
/// "Dark Matter" (gratuites, sans clé API), remplace la carte schématique
/// (CustomPainter) utilisée précédemment.
///
/// Note d'honnêteté reprise du fichier de référence : les coordonnées des
/// zones sont approximatives (placées à l'œil), pas des relevés GPS exacts
/// issus d'un `RoadSegment` en base. Voir README.md. Affiche désormais
/// aussi les zones fluides, tout en gardant les zones critiques visuellement
/// prioritaires (marqueurs plus grands, dessinés par-dessus).
class CityMapPane extends ConsumerWidget {
  const CityMapPane({super.key, required this.zones});

  final List<Zone> zones;

  static const _mapHeight = 340.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedId = ref.watch(selectedZoneIdProvider);
    Zone? selectedZone;
    for (final z in zones) {
      if (z.id == selectedId) selectedZone = z;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'CARTE DES ZONES SURVEILLÉES — ABIDJAN',
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(
            height: _mapHeight,
            child: Stack(
              children: [
                Container(color: AppColors.surface3),
                FlutterMap(
                  options: MapOptions(
                    initialCenter: abidjanCenter,
                    initialZoom: abidjanInitialZoom,
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.pinchZoom |
                          InteractiveFlag.drag |
                          InteractiveFlag.doubleTapZoom,
                    ),
                    onTap: (_, __) =>
                        ref.read(selectedZoneIdProvider.notifier).state =
                            null,
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
                      userAgentPackageName:
                          'com.cityflow.authority_dashboard',
                      maxZoom: 19,
                    ),
                    MarkerLayer(
                      // Dessinées par score croissant : les zones critiques
                      // (score le plus élevé) sont peintes en dernier, donc
                      // toujours visibles par-dessus les autres si des
                      // marqueurs se chevauchent — la priorité visuelle leur
                      // reste acquise même avec des zones fluides affichées.
                      markers: [
                        for (final zone in _sortedForDrawing(zones))
                          Marker(
                            point: zone.position,
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            child: Center(
                              child: _ZoneMarker(
                                zone: zone,
                                selected: zone.id == selectedId,
                                onTap: () {
                                  ref
                                      .read(selectedZoneIdProvider.notifier)
                                      .state = zone.id == selectedId
                                      ? null
                                      : zone.id;
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                    RichAttributionWidget(
                      alignment: AttributionAlignment.bottomRight,
                      popupInitialDisplayDuration: Duration.zero,
                      attributions: [
                        TextSourceAttribution(
                          '© OpenStreetMap contributors © CARTO',
                        ),
                      ],
                    ),
                  ],
                ),
                if (selectedZone != null)
                  Positioned(
                    top: 10,
                    left: 10,
                    right: 10,
                    child: _ZonePopupCard(zone: selectedZone),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        const _MapLegend(),
      ],
    );
  }
}

class _ZoneMarker extends StatelessWidget {
  const _ZoneMarker({
    required this.zone,
    required this.selected,
    required this.onTap,
  });

  final Zone zone;
  final bool selected;
  final VoidCallback onTap;

  /// Taille de base par sévérité : les zones critiques restent visuellement
  /// prioritaires (marqueur plus grand) même parmi des zones fluides.
  double get _baseSize {
    if (zone.isCritical) return 30;
    if (zone.score >= 50) return 26;
    return 22;
  }

  @override
  Widget build(BuildContext context) {
    final color = severityColor(zone);
    final size = selected ? _baseSize + 6 : _baseSize;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.bg, width: 2),
          boxShadow: selected
              ? [BoxShadow(color: color.withOpacity(0.6), blurRadius: 8)]
              : null,
        ),
        alignment: Alignment.center,
        child: Text(
          '${zone.score}',
          style: AppTheme.mono(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.bg,
            letterSpacing: 0,
          ),
        ),
      ),
    );
  }
}

/// Équivalent du popup Leaflet (marker.bindPopup) : nom, score prédit,
/// mention "zone inondable" le cas échéant.
class _ZonePopupCard extends ConsumerWidget {
  const _ZonePopupCard({required this.zone});

  final Zone zone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
        boxShadow: const [
          BoxShadow(color: Color(0x59000000), blurRadius: 12),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  zone.nom,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontSize: 13.5),
                ),
                const SizedBox(height: 2),
                Text(
                  'score prédit T+15min : ${zone.score}',
                  style: const TextStyle(fontSize: 12, color: AppColors.text),
                ),
                if (zone.zoneInondable)
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Text(
                      'zone inondable',
                      style: TextStyle(fontSize: 11.5, color: AppColors.blue),
                    ),
                  ),
              ],
            ),
          ),
          InkWell(
            onTap: () => ref.read(selectedZoneIdProvider.notifier).state = null,
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(Icons.close_rounded, size: 16, color: AppColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapLegend extends StatelessWidget {
  const _MapLegend();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 6,
      children: const [
        _LegendItem(color: AppColors.teal, label: 'Fluide (<50)'),
        _LegendItem(color: AppColors.amber, label: 'Modéré (50-74)'),
        _LegendItem(color: AppColors.coral, label: 'Critique (≥75)'),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.muted)),
      ],
    );
  }
}
