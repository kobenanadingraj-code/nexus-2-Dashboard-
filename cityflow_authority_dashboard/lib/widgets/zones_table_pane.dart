import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/zone.dart';
import '../providers/dashboard_providers.dart';
import '../theme/app_theme.dart';
import '../utils/severity_color.dart';

/// Équivalent de .table-pane / #dashTable du HTML : toutes les zones
/// surveillées (plus seulement les critiques, voir README), avec recherche
/// par nom, filtre par sévérité et tri — utile dès que le nombre de zones
/// suivies dépasse ce qui tient sur un écran. Le filtre "Toutes" + tri par
/// défaut "Score ↓" reproduit exactement le comportement d'avant (zones
/// critiques en tête), donc rien ne change tant que l'autorité ne touche
/// pas les contrôles.
///
/// Chaque ligne est tap-able : sélectionne la zone dans
/// `selectedZoneIdProvider`, ce qui ouvre son détail dans le panneau
/// "Détail de la zone" (voir zone_detail_panel.dart) — même mécanisme que
/// le clic sur un marqueur de la carte.
class ZonesTablePane extends ConsumerWidget {
  const ZonesTablePane({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filteredAsync = ref.watch(filteredSortedZonesProvider);
    final totalCount = ref.watch(zonesProvider).value?.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'ZONES SURVEILLÉES — T+15MIN',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            if (totalCount != null) ...[
              const SizedBox(width: 8),
              Text(
                filteredAsync.maybeWhen(
                  data: (zones) => zones.length == totalCount
                      ? '($totalCount)'
                      : '(${zones.length}/$totalCount)',
                  orElse: () => '',
                ),
                style: const TextStyle(fontSize: 11, color: AppColors.muted),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        const _TableControls(),
        const SizedBox(height: 10),
        filteredAsync.when(
          data: (zones) => zones.isEmpty
              ? const _TableEmpty()
              : _ZonesTable(zones: zones),
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: SizedBox(
                width: 16,
                height: 16,
                child:
                    CircularProgressIndicator(strokeWidth: 2, color: AppColors.blue),
              ),
            ),
          ),
          error: (error, stackTrace) => const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text(
              'Zones indisponibles pour le moment.',
              style: TextStyle(fontSize: 12, color: AppColors.muted),
            ),
          ),
        ),
      ],
    );
  }
}

class _TableControls extends ConsumerWidget {
  const _TableControls();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final severityFilter = ref.watch(zoneSeverityFilterProvider);
    final sort = ref.watch(zoneSortProvider);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 200,
          child: TextField(
            onChanged: (value) =>
                ref.read(zoneSearchQueryProvider.notifier).state = value,
            style: const TextStyle(fontSize: 12.5, color: AppColors.text),
            decoration: InputDecoration(
              isDense: true,
              hintText: 'Rechercher une zone…',
              hintStyle: const TextStyle(fontSize: 12, color: AppColors.muted),
              prefixIcon: const Icon(Icons.search_rounded,
                  size: 16, color: AppColors.muted),
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 32, minHeight: 16),
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              filled: true,
              fillColor: AppColors.surface3,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        for (final filter in ZoneSeverityFilter.values)
          _FilterChip(
            label: filter.label,
            selected: severityFilter == filter,
            onTap: () =>
                ref.read(zoneSeverityFilterProvider.notifier).state = filter,
          ),
        const SizedBox(width: 4),
        Container(height: 18, width: 1, color: AppColors.line),
        const SizedBox(width: 4),
        DropdownButtonHideUnderline(
          child: DropdownButton<ZoneSort>(
            value: sort,
            isDense: true,
            style: const TextStyle(fontSize: 12, color: AppColors.text),
            dropdownColor: AppColors.surface2,
            icon: const Icon(Icons.expand_more_rounded,
                size: 16, color: AppColors.muted),
            items: [
              for (final s in ZoneSort.values)
                DropdownMenuItem(value: s, child: Text(s.label)),
            ],
            onChanged: (value) {
              if (value != null) {
                ref.read(zoneSortProvider.notifier).state = value;
              }
            },
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(100),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.blue.withOpacity(0.18) : AppColors.surface3,
          border: Border.all(
            color: selected ? AppColors.blue.withOpacity(0.5) : AppColors.line,
          ),
          borderRadius: BorderRadius.circular(100),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? AppColors.blue : AppColors.muted,
          ),
        ),
      ),
    );
  }
}

class _TableEmpty extends StatelessWidget {
  const _TableEmpty();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 20),
      child: Text(
        'Aucune zone ne correspond à la recherche/au filtre.',
        style: TextStyle(fontSize: 12, color: AppColors.muted),
      ),
    );
  }
}

class _ZonesTable extends ConsumerWidget {
  const _ZonesTable({required this.zones});

  final List<Zone> zones;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedId = ref.watch(selectedZoneIdProvider);

    return Table(
      columnWidths: const {
        0: FlexColumnWidth(2.2),
        1: FlexColumnWidth(0.8),
        2: FlexColumnWidth(0.8),
        3: FlexColumnWidth(1.2),
        4: FlexColumnWidth(0.7),
      },
      children: [
        _headerRow(),
        for (final zone in zones)
          _dataRow(
            context: context,
            ref: ref,
            zone: zone,
            selected: zone.id == selectedId,
          ),
      ],
    );
  }

  TableRow _headerRow() {
    return TableRow(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      children: [
        _headerCell('ZONE'),
        _headerCell('SCORE'),
        _headerCell('SIGNAL.'),
        _headerCell('MÉTÉO'),
        _headerCell('TEND.'),
      ],
    );
  }

  Widget _headerCell(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Text(label, style: AppTheme.mono(fontSize: 11, letterSpacing: 0.6)),
    );
  }

  TableRow _dataRow({
    required BuildContext context,
    required WidgetRef ref,
    required Zone zone,
    required bool selected,
  }) {
    final isHot = zone.isCritical;
    return TableRow(
      decoration: BoxDecoration(
        color: selected
            ? AppColors.blue.withOpacity(0.14)
            : isHot
                ? AppColors.coral.withOpacity(0.07)
                : null,
        border: const Border(bottom: BorderSide(color: AppColors.line)),
      ),
      children: [
        for (final cellIndex in const [0, 1, 2, 3, 4])
          TableRowInkWell(
            onTap: () => ref.read(selectedZoneIdProvider.notifier).state =
                selected ? null : zone.id,
            child: _cellForIndex(cellIndex, zone),
          ),
      ],
    );
  }

  Widget _cellForIndex(int index, Zone zone) {
    switch (index) {
      case 0:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                zone.nom,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                  color: AppColors.text,
                ),
              ),
              if (zone.zoneInondable)
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Text(
                    '💧 zone inondable',
                    style: TextStyle(fontSize: 10.5, color: AppColors.blue),
                  ),
                ),
            ],
          ),
        );
      case 1:
        return _cell(
          AppTheme.mono(fontSize: 12.5, color: severityColor(zone), letterSpacing: 0)
              .copyWith(fontWeight: FontWeight.w700),
          '${zone.score}',
        );
      case 2:
        return _cell(
          const TextStyle(fontSize: 12.5, color: AppColors.text),
          '${zone.signalements}',
        );
      case 3:
        return _cell(
          const TextStyle(fontSize: 12.5, color: AppColors.text),
          zone.meteo ?? '—',
        );
      default:
        return _cell(
          TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: zone.tendance == Tendance.hausse
                ? AppColors.coral
                : AppColors.muted,
          ),
          zone.tendance.arrow,
        );
    }
  }

  Widget _cell(TextStyle style, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      child: Text(text, style: style),
    );
  }
}
