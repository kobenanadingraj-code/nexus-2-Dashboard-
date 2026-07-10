import 'package:latlong2/latlong.dart';

import '../models/zone.dart';
import 'zone_repository.dart';

/// Implémentation par défaut — mêmes données que le mockup HTML d'origine
/// (`CityFlow_AI_UIUX_MVP.html` / `CityFlow_carte_reelle_vs_schematique.html`).
///
/// Simule une latence réseau réaliste (400ms) pour que les états de
/// chargement de l'UI (spinner, etc.) soient exercés dans des conditions
/// proches d'un vrai appel HTTP, plutôt que de masquer artificiellement ce
/// qui se passera une fois branché sur le backend réel.
class MockZoneRepository implements ZoneRepository {
  const MockZoneRepository();

  static const List<Zone> _zones = [
    Zone(
      id: 'latrille',
      nom: 'Bd Latrille',
      score: 82,
      signalements: 4,
      meteo: 'Pluie forte',
      tendance: Tendance.hausse,
      position: LatLng(5.3695, -3.9935),
      zoneInondable: true,
      factors: ScoreFactors(historique: 45, meteo: 35, signalements: 20),
    ),
    Zone(
      id: 'autoroute-nord',
      nom: 'Autoroute du Nord',
      score: 76,
      signalements: 2,
      tendance: Tendance.stable,
      position: LatLng(5.4150, -4.0050),
      factors: ScoreFactors(historique: 80, meteo: 0, signalements: 20),
    ),
    Zone(
      id: 'pont-hb',
      nom: 'Pont H-Boigny',
      score: 71,
      signalements: 3,
      tendance: Tendance.stable,
      position: LatLng(5.3090, -4.0110),
      factors: ScoreFactors(historique: 75, meteo: 0, signalements: 25),
    ),
    Zone(
      id: 'bingerville',
      nom: 'Route de Bingerville',
      score: 65,
      signalements: 1,
      meteo: 'Pluie légère',
      tendance: Tendance.stable,
      position: LatLng(5.3550, -3.9000),
      factors: ScoreFactors(historique: 70, meteo: 20, signalements: 10),
    ),
    Zone(
      id: 'indenie',
      nom: 'Carrefour Indénié',
      score: 58,
      signalements: 2,
      tendance: Tendance.stable,
      position: LatLng(5.3390, -4.0010),
      factors: ScoreFactors(historique: 82, meteo: 0, signalements: 18),
    ),
    // Zones fluides — ajoutées pour que la carte et le dashboard montrent
    // aussi les axes qui roulent bien, pas seulement les points chauds.
    // Coordonnées approximatives (mêmes réserves que les autres zones —
    // voir README).
    Zone(
      id: 'bd-republique',
      nom: 'Boulevard de la République',
      score: 22,
      signalements: 0,
      tendance: Tendance.stable,
      position: LatLng(5.3200, -4.0230),
      factors: ScoreFactors(historique: 100, meteo: 0, signalements: 0),
    ),
    Zone(
      id: 'riviera-palmeraie',
      nom: 'Riviera Palmeraie',
      score: 15,
      signalements: 0,
      tendance: Tendance.stable,
      position: LatLng(5.3800, -3.9600),
      factors: ScoreFactors(historique: 100, meteo: 0, signalements: 0),
    ),
  ];

  @override
  Future<List<Zone>> fetchZones() async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    // Trié par score décroissant : les zones critiques restent toujours en
    // tête de liste (tableau, priorité de traitement), même si la carte et
    // le dashboard affichent désormais aussi les zones fluides.
    final sorted = [..._zones]..sort((a, b) => b.score.compareTo(a.score));
    return sorted;
  }
}
