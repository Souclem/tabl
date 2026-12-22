import 'services/restaurants/annuaire_restaurants.dart';

/// Ce dont l'annuaire Google a besoin, dans `app/.env` (ignoré par git),
/// comme le token Mapbox :
///
/// ```
/// GOOGLE_PLACES_CLE=AIza…
/// ```
///
/// puis `flutter run --dart-define-from-file=.env`. Le monde des
/// restaurants (Foursquare ou Google) ne se choisit pas ici : c'est
/// l'interrupteur de la base, pour toute l'app ([SourceAnnuaire]).
/// La clé Google est embarquée dans l'app : la restreindre à « Places
/// API (New) » et à l'app iOS `be.tabl.app` dans la console Google.
class ConfigAnnuaire {
  const ConfigAnnuaire._();

  static const String cleGoogle = String.fromEnvironment('GOOGLE_PLACES_CLE');

  /// Vide : Google. Pour essayer sans clé, le faux serveur
  /// (`scripts/faux_google_places.py`) : `GOOGLE_PLACES_URL=
  /// http://127.0.0.1:8798/v1` (et n'importe quelle `GOOGLE_PLACES_CLE`).
  static const String adresseGoogle = String.fromEnvironment(
    'GOOGLE_PLACES_URL',
  );
}
