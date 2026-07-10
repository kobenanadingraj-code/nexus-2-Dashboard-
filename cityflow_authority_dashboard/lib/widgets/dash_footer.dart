import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Équivalent de .dash-foot du HTML : statut du moteur IA affiché en
/// permanence (transparence assumée) + export CSV.
class DashFooter extends StatelessWidget {
  const DashFooter({super.key, required this.modeleActif, required this.onExport});

  final bool modeleActif;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: AppColors.surface2,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 10,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: modeleActif ? AppColors.teal : AppColors.coral,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                modeleActif
                    ? 'Modèle scikit-learn actif · fallback formule pondérée en secours si indisponible'
                    : 'Modèle indisponible · fallback formule pondérée actif',
                style: AppTheme.mono(fontSize: 11.5),
              ),
            ],
          ),
          OutlinedButton.icon(
            onPressed: onExport,
            icon: const Icon(Icons.file_download_outlined, size: 16),
            label: const Text('Exporter en CSV'),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface3,
              foregroundColor: AppColors.text,
              side: const BorderSide(color: AppColors.line),
              textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
