import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../providers/dashboard_providers.dart';
import '../theme/app_theme.dart';

/// Équivalent de .kpis / .kpi du HTML.
class KpiRow extends StatelessWidget {
  const KpiRow({super.key, required this.kpis});

  final DashboardKpis kpis;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _Kpi(
              value: '${kpis.zonesCritiques}',
              label: 'Zones critiques actives',
              color: AppColors.amber,
            ),
          ),
          _VDivider(),
          Expanded(
            child: _Kpi(
              value: '${kpis.signalementsEnCours}',
              label: 'Signalements en cours',
              color: AppColors.text,
            ),
          ),
          _VDivider(),
          Expanded(
            child: _Kpi(
              value: kpis.modeleActif ? 'Actif' : 'Indisponible',
              label: 'Modèle IA (scikit-learn)',
              color: kpis.modeleActif ? AppColors.teal : AppColors.coral,
            ),
          ),
        ],
      ),
    );
  }
}

class _VDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 1,
      height: 64,
      child: ColoredBox(color: AppColors.line),
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi({required this.value, required this.label, required this.color});

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: GoogleFonts.spaceGrotesk(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(fontSize: 11.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
