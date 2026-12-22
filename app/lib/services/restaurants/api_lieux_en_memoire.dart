import 'dart:async';

import '../carte/lieu_carte.dart';
import 'annuaire_restaurants.dart';
import 'lieu_restaurant.dart';
import 'reperage_publication.dart' show normaliserNom;

/// Une [ApiLieux] qui ne redemande pas ce qu'elle vient de demander :
/// chaque appel à Google se paie. Une même recherche (même texte, à
/// quelques centaines de mètres près), les mêmes alentours (à vingt
/// mètres près) ou la même zone de carte sont servis de mémoire, avec la
/// distance recalculée depuis le point demandé.
///
/// En mémoire seulement, jamais sur le disque, [duree] au plus et
/// [taille] réponses au plus : les conditions de Google ne permettent de
/// garder durablement que l'identifiant d'un lieu (`lieux_google`), et sa
/// position 30 jours ; ceci n'est qu'une mémoire de travail, le temps
/// d'une session. Deux demandes pareilles en même temps ne font qu'un
/// appel ; une erreur n'est pas gardée.
class ApiLieuxEnMemoire implements ApiLieux {
  ApiLieuxEnMemoire(
    this._api, {
    this.duree = const Duration(minutes: 30),
    this.taille = 300,
    DateTime Function()? maintenant,
  }) : _maintenant = maintenant ?? DateTime.now;

  final ApiLieux _api;
  final Duration duree;
  final int taille;
  final DateTime Function() _maintenant;

  /// De la moins à la plus récemment servie (une table Dart garde l'ordre
  /// d'entrée).
  final _reponses =
      <String, ({DateTime le, Future<List<LieuRestaurant>> reponse})>{};

  /// Les appels vraiment faits à [_api] (pour les mesures).
  int appels = 0;

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) {
    final cle =
        'r|${normaliserNom(texte)}|${_arrondi(latitude, 0.005)}|'
        '${_arrondi(longitude, 0.005)}';
    return _aDistance(
      _memoire(
        cle,
        () => _api.rechercher(texte, latitude: latitude, longitude: longitude),
      ),
      latitude,
      longitude,
    );
  }

  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) {
    final cle =
        'p|${_arrondi(latitude, 0.0002)}|${_arrondi(longitude, 0.0002)}|'
        '$rayonM|$limite';
    return _aDistance(
      _memoire(
        cle,
        () => _api.lieuxProches(
          latitude: latitude,
          longitude: longitude,
          rayonM: rayonM,
          limite: limite,
        ),
      ),
      latitude,
      longitude,
    );
  }

  @override
  Future<List<LieuRestaurant>> lieuxDansZone(ZoneCarte zone) {
    final cle =
        'z|${_arrondi(zone.sud, 0.001)}|${_arrondi(zone.ouest, 0.001)}|'
        '${_arrondi(zone.nord, 0.001)}|${_arrondi(zone.est, 0.001)}';
    return _memoire(cle, () => _api.lieuxDansZone(zone));
  }

  Future<List<LieuRestaurant>> _memoire(
    String cle,
    Future<List<LieuRestaurant>> Function() appel,
  ) {
    final maintenant = _maintenant();
    final deja = _reponses.remove(cle);
    if (deja != null && maintenant.difference(deja.le) < duree) {
      _reponses[cle] = deja;
      return deja.reponse;
    }
    appels++;
    final reponse = appel();
    _reponses[cle] = (le: maintenant, reponse: reponse);
    while (_reponses.length > taille) {
      _reponses.remove(_reponses.keys.first);
    }
    // Une erreur n'est pas gardée : la prochaine demande réessaie.
    unawaited(
      reponse.then<void>(
        (_) {},
        onError: (Object _) {
          if (identical(_reponses[cle]?.reponse, reponse)) {
            _reponses.remove(cle);
          }
        },
      ),
    );
    return reponse;
  }

  static Future<List<LieuRestaurant>> _aDistance(
    Future<List<LieuRestaurant>> reponse,
    double? latitude,
    double? longitude,
  ) async {
    final lieux = await reponse;
    if (latitude == null || longitude == null) return lieux;
    return [for (final l in lieux) l.aDistanceDe(latitude, longitude)];
  }

  static String _arrondi(double? valeur, double pas) =>
      valeur == null ? '-' : (valeur / pas).round().toString();
}
