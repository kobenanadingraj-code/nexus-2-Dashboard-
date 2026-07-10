import 'package:latlong2/latlong.dart';

/// Tendance d'évolution du score — équivalent de .trend-up / .trend-flat.
enum Tendance { hausse, stable }

extension TendanceUi on Tendance {
  String get arrow => this == Tendance.hausse ? '▲' : '→';
}

/// Décomposition du score — équivalent du panneau "Pourquoi ce score ?" de
/// l'app citoyenne (historique / météo / signalements, en %, somme ~100).
///
/// ⚠️ Repose sur une hypothèse à confirmer avec le backend : le cahier des
/// charges CityFlow précise que `predict_congestion()` retourne un champ
/// `facteurs` avec des **libellés qualitatifs** (ex: "forte pluie active"),
/// pas nécessairement des pourcentages numériques. Tant que ce n'est pas
/// confirmé, ces valeurs sont mock — voir le cahier des charges backend
/// livré séparément.
class ScoreFactors {
  const ScoreFactors({
    required this.historique,
    required this.meteo,
    required this.signalements,
  });

  final int historique;
  final int meteo;
  final int signalements;
}

/// Zone critique de congestion — équivalent d'une ligne du tableau
/// #dashTable et d'un marqueur de la carte (schématique puis réelle) dans
/// le HTML.
class Zone {
  const Zone({
    required this.id,
    required this.nom,
    required this.score,
    required this.signalements,
    required this.tendance,
    required this.position,
    this.meteo,
    this.zoneInondable = false,
    this.factors,
  });

  final String id;
  final String nom;
  final int score;
  final int signalements;
  final String? meteo;
  final Tendance tendance;
  final bool zoneInondable;

  /// Décomposition du score, si disponible — voir ScoreFactors. Null tant
  /// que la zone n'a pas de facteurs (ex: réponse backend sans ce champ).
  final ScoreFactors? factors;

  /// Coordonnées GPS approximatives (placées à l'œil sur Cocody, Plateau,
  /// l'Autoroute du Nord, Bingerville, le pont Houphouët-Boigny) — pas des
  /// relevés exacts issus d'un vrai `RoadSegment` en base. Reprises telles
  /// quelles du fichier de comparaison carte réelle vs schématique fourni.
  final LatLng position;

  /// Couleur du marqueur : rouge (corail) si score >= 75, sinon ambre.
  bool get isCritical => score >= 75;

  /// ⚠️ Mapping PROVISOIRE, non validé contre le vrai schéma JSON du
  /// backend Nexus (aucune doc/Swagger accessible au moment de l'écriture).
  /// Essaie plusieurs noms de champs plausibles (nom/name, lat/latitude,
  /// tendance/trend...) pour limiter la casse si le format diffère
  /// légèrement, mais NE PAS considérer ce mapping comme fiable tant qu'il
  /// n'a pas été testé contre une vraie réponse du backend. Voir README.
  factory Zone.fromJson(Map<String, dynamic> json) {
    final lat = (json['lat'] ?? json['latitude']) as num?;
    final lng = (json['lng'] ?? json['lon'] ?? json['longitude']) as num?;
    if (lat == null || lng == null) {
      throw FormatException(
        'Zone.fromJson: coordonnées manquantes dans $json '
        '(attendu lat/lng ou latitude/longitude)',
      );
    }
    final trend = (json['tendance'] ?? json['trend'] ?? json['trend_direction'])
        ?.toString()
        .toLowerCase();
    return Zone(
      id: (json['id'] ?? json['segmentId'] ?? json['segment_id']).toString(),
      nom: (json['nom'] ?? json['name'] ?? json['label'] ?? 'Zone').toString(),
      score: ((json['score'] ?? json['score_t15'] ?? json['congestionScore'])
              as num)
          .round(),
      signalements:
          ((json['signalements'] ?? json['reportsCount'] ?? json['reports'] ?? 0)
                  as num)
              .round(),
      meteo: (json['meteo'] ?? json['weather'])?.toString(),
      tendance: (trend == 'hausse' || trend == 'up' || trend == 'rising')
          ? Tendance.hausse
          : Tendance.stable,
      position: LatLng(lat.toDouble(), lng.toDouble()),
      zoneInondable:
          (json['zoneInondable'] ?? json['floodZone'] ?? json['flood'] ?? false)
              as bool,
      factors: _tryParseFactors(json['facteurs'] ?? json['factors']),
    );
  }

  /// Tentative de parsing tolérante : si `facteurs`/`factors` n'est pas un
  /// objet avec des valeurs numériques historique/meteo/signalements
  /// (ex: libellés qualitatifs comme prévu par le cahier des charges
  /// backend), on renvoie null plutôt que de planter — l'UI gère déjà
  /// l'absence de facteurs.
  static ScoreFactors? _tryParseFactors(dynamic raw) {
    if (raw is! Map) return null;
    final historique = raw['historique'] ?? raw['history'];
    final meteo = raw['meteo'] ?? raw['weather'];
    final signalements = raw['signalements'] ?? raw['reports'];
    if (historique is! num || meteo is! num || signalements is! num) {
      return null;
    }
    return ScoreFactors(
      historique: historique.round(),
      meteo: meteo.round(),
      signalements: signalements.round(),
    );
  }
}
