import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/zone_recommendation.dart';
import '../providers/dashboard_providers.dart';
import '../theme/app_theme.dart';

/// Panneau "Recommandations IA — zones critiques", affiché sous le tableau
/// des zones (voir dashboard_screen.dart).
///
/// **Restreint aux zones critiques** (score >= 75, voir
/// `recommendationsProvider` dans dashboard_providers.dart) — décision
/// produit pour qu'un agent puisse scanner le panneau d'un coup d'œil sans
/// avoir à ignorer mentalement des zones fluides/modérées sans action
/// requise. Le titre le dit explicitement pour que l'absence d'une zone
/// modérée ici ne soit pas lue comme un bug.
///
/// États gérés indépendamment de ceux des zones : une recommandation peut
/// échouer à se générer sans jamais bloquer l'affichage des données de
/// trafic (chargement, contenu, texte de repli si le générateur échoue).
///
/// Bandeau de responsabilité toujours visible en haut du panneau : ce sont
/// des suggestions, pas des directives automatiques — la décision
/// d'intervention reste humaine.
class RecommendationsPanel extends ConsumerWidget {
  const RecommendationsPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recosAsync = ref.watch(recommendationsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'RECOMMANDATIONS IA — ZONES CRITIQUES',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(width: 6),
            const Tooltip(
              message:
                  'Suggestions générées automatiquement, pas des directives. '
                  'La décision finale (déviation, fermeture, renfort...) '
                  'reste humaine. Limité aux zones critiques (score ≥ 75) '
                  'pour rester lisible en un coup d\'œil.',
              child: Icon(
                Icons.info_outline_rounded,
                size: 14,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const _DisclaimerBanner(),
        const SizedBox(height: 12),
        recosAsync.when(
          data: (recommendations) => recommendations.isEmpty
              ? const _RecommendationsEmpty()
              : Column(
                  children: [
                    for (final reco in recommendations)
                      _RecommendationCard(recommendation: reco),
                  ],
                ),
          loading: () => const _RecommendationsLoading(),
          error: (error, stackTrace) => _RecommendationsFallback(
            onRetry: () => ref.invalidate(recommendationsProvider),
          ),
        ),
      ],
    );
  }
}

/// État "aucune zone critique en ce moment" — distinct de l'erreur : c'est
/// une bonne nouvelle, pas un échec de génération, donc pas de bouton
/// "Réessayer" ni de ton alarmant.
class _RecommendationsEmpty extends StatelessWidget {
  const _RecommendationsEmpty();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        border: Border.all(color: AppColors.teal.withOpacity(0.35)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Row(
        children: [
          Icon(Icons.check_circle_outline_rounded,
              size: 15, color: AppColors.teal),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Aucune zone critique actuellement — pas de recommandation '
              'à générer.',
              style: TextStyle(fontSize: 12, color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}

/// Rappel de responsabilité — toujours visible, pas seulement dans un
/// tooltip au survol (peu fiable au tactile / sur Flutter Web), pour que
/// le message ne dépende pas d'un geste optionnel de l'utilisateur.
class _DisclaimerBanner extends StatelessWidget {
  const _DisclaimerBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.blue.withOpacity(0.12),
        border: Border.all(color: AppColors.blue.withOpacity(0.35)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, size: 14, color: AppColors.blue),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Recommandation, pas une directive automatique — la décision '
              "d'intervention reste à l'agent.",
              style: TextStyle(fontSize: 11.5, color: AppColors.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecommendationCard extends StatelessWidget {
  const _RecommendationCard({required this.recommendation});

  final ZoneRecommendation recommendation;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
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
              const Icon(Icons.auto_awesome_rounded,
                  size: 13, color: AppColors.teal),
              const SizedBox(width: 6),
              Text(
                recommendation.zoneNom,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                  color: AppColors.text,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            recommendation.texte,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.muted,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _RecommendationsLoading extends StatelessWidget {
  const _RecommendationsLoading();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      alignment: Alignment.centerLeft,
      child: const Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.blue,
            ),
          ),
          SizedBox(width: 10),
          Text(
            'Génération des recommandations IA…',
            style: TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

/// Texte de repli si le générateur échoue — jamais d'écran vide ni de
/// plantage silencieux, et un bouton pour relancer la génération.
class _RecommendationsFallback extends StatelessWidget {
  const _RecommendationsFallback({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        border: Border.all(color: AppColors.coral.withOpacity(0.35)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              size: 15, color: AppColors.coral),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              'Recommandations indisponibles pour le moment — analyse '
              'manuelle recommandée.',
              style: TextStyle(fontSize: 12, color: AppColors.text),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              'Réessayer',
              style: TextStyle(fontSize: 12, color: AppColors.blue),
            ),
          ),
        ],
      ),
    );
  }
}
