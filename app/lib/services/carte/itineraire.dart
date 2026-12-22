import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/textes.dart';

/// Le lien qui ouvre l'application de plans vers un restaurant : avec ses
/// coordonnées quand on les a, sinon avec son nom, son adresse et sa
/// [ville] (seul, « L'Anima » menait à un autre Anima : retour d'un
/// testeur, 2026-12-20). `null`
/// quand on ne sait rien pour y aller (le bouton Itinéraire est alors
/// masqué). [pourApple] : Plans (iPhone) ; sinon Google Maps. [aPied] :
/// le trajet à pied, sinon en voiture.
Uri? lienItineraire({
  double? latitude,
  double? longitude,
  String? nom,
  String? adresse,
  String? ville,
  bool pourApple = false,
  bool aPied = false,
}) {
  final destination =
      _coordonnees(latitude, longitude) ?? _nomEtAdresse(nom, adresse, ville);
  if (destination == null) return null;
  return pourApple
      ? Uri.https('maps.apple.com', '/', {
          'daddr': destination,
          'dirflg': aPied ? 'w' : 'd',
        })
      : Uri.https('www.google.com', '/maps/dir/', {
          'api': '1',
          'destination': destination,
          'travelmode': aPied ? 'walking' : 'driving',
        });
}

/// [lienItineraire] pour ce téléphone : Plans sur iPhone (et Mac),
/// Google Maps ailleurs.
Uri? lienItineraireIci({
  double? latitude,
  double? longitude,
  String? nom,
  String? adresse,
  String? ville,
  bool aPied = false,
}) => lienItineraire(
  latitude: latitude,
  longitude: longitude,
  nom: nom,
  adresse: adresse,
  ville: ville,
  aPied: aPied,
  pourApple:
      defaultTargetPlatform == TargetPlatform.iOS ||
      defaultTargetPlatform == TargetPlatform.macOS,
);

/// Par où passe une rue plutôt qu'à vol d'oiseau : un détour d'un tiers
/// environ, en ville.
const _detour = 1.3;

/// À pied : 4,8 km/h. En voiture, en ville : 25 km/h, plus deux minutes
/// pour se garer.
const _metresParMinuteAPied = 80.0;
const _metresParMinuteEnVoiture = 420.0;
const _minutesPourSeGarer = 2;

/// Combien de temps pour y aller, à pied et en voiture, à partir de la
/// distance à vol d'oiseau [metres] : une estimation (l'application de
/// plans donne la vraie). « 12 min », « 1 h 05 ».
({String aPied, String enVoiture}) dureesTrajet(double metres) {
  final route = metres * _detour;
  return (
    aPied: dureeLisible((route / _metresParMinuteAPied).ceil()),
    enVoiture: dureeLisible(
      (route / _metresParMinuteEnVoiture).ceil() + _minutesPourSeGarer,
    ),
  );
}

/// « 1 min », « 45 min », « 1 h », « 2 h 05 ».
String dureeLisible(int minutes) {
  final m = minutes < 1 ? 1 : minutes;
  if (m < 60) return tr.mMin(m);
  final reste = m % 60;
  return reste == 0
      ? tr.valeurH(m ~/ 60)
      : tr.valeurHValeur2H(m ~/ 60, reste.toString().padLeft(2, '0'));
}

String? _coordonnees(double? latitude, double? longitude) {
  if (latitude == null || longitude == null) return null;
  if (!latitude.isFinite || !longitude.isFinite) return null;
  if (latitude.abs() > 90 || longitude.abs() > 180) return null;
  return '$latitude,$longitude';
}

String? _nomEtAdresse(String? nom, String? adresse, String? ville) {
  final morceaux = [
    for (final m in [nom, adresse])
      if (m != null && m.trim().isNotEmpty) m.trim(),
  ];
  if (morceaux.isEmpty) return null;
  // La ville, si l'adresse ne la dit pas déjà.
  final v = ville?.trim() ?? '';
  final dejaDite = adresse?.toLowerCase().contains(v.toLowerCase()) ?? false;
  if (v.isNotEmpty && !dejaDite) morceaux.add(v);
  return morceaux.join(', ');
}

/// Ouvre [lien] dans l'application de plans ; `false` si le téléphone ne
/// peut pas.
Future<bool> ouvrirItineraire(Uri lien) =>
    launchUrl(lien, mode: LaunchMode.externalApplication);

/// Au-delà, on y va plutôt en voiture.
const _metresMaxAPied = 2000.0;

/// Le trajet proposé d'abord : à pied jusqu'à 2 km, en voiture au-delà ;
/// à pied quand on ne sait pas d'où je pars.
bool aPiedParDefaut(double? metres) =>
    metres == null || metres <= _metresMaxAPied;
