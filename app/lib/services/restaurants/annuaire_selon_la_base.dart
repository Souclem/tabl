import 'dart:async';

import 'package:flutter/widgets.dart';

import '../carte/lieu_carte.dart';
import 'annuaire_restaurants.dart';
import 'lieu_restaurant.dart';
import 'recherche_lieu_service.dart';

/// L'interrupteur de la base : le monde des restaurants choisi pour toute
/// l'app (table `annuaire_actif`, migration `20261208010000_mondes_separes`).
/// Seul le propriétaire le bascule ; la base ne montre que ce monde-là.
abstract interface class InterrupteurAnnuaire {
  /// Le monde en cours ; `null` quand la base ne répond pas.
  Future<SourceAnnuaire?> lire();
}

/// Le dernier monde connu, gardé sur le téléphone : l'app s'y ouvre sans
/// attendre la base, même sans réseau.
abstract interface class MemoireAnnuaire {
  Future<SourceAnnuaire?> lire();
  Future<void> retenir(SourceAnnuaire source);
}

/// L'annuaire du monde que la base a choisi : il cherche et enregistre
/// par celui-là ([creer] : `annuaireRestaurants`), et change avec
/// l'interrupteur.
///
/// Au lancement, le dernier monde connu sur ce téléphone (Foursquare la
/// première fois), sans rien attendre ; puis l'interrupteur, relu à
/// chaque retour de l'app au premier plan. Un autre monde : l'annuaire
/// en change et le téléphone le retient.
class AnnuaireSelonLaBase
    with WidgetsBindingObserver
    implements AnnuaireRestaurants {
  AnnuaireSelonLaBase._(
    this._creer,
    this._interrupteur,
    this._memoire,
    SourceAnnuaire depart,
  ) : _actuel = _creer(depart);

  /// Ouvre l'annuaire et suit l'interrupteur.
  static Future<AnnuaireSelonLaBase> ouvrir({
    required InterrupteurAnnuaire interrupteur,
    required MemoireAnnuaire memoire,
    required AnnuaireRestaurants Function(SourceAnnuaire source) creer,
  }) async {
    final depart = await memoire.lire() ?? SourceAnnuaire.foursquare;
    final annuaire = AnnuaireSelonLaBase._(
      creer,
      interrupteur,
      memoire,
      depart,
    );
    WidgetsBinding.instance.addObserver(annuaire);
    unawaited(annuaire.relire());
    return annuaire;
  }

  final AnnuaireRestaurants Function(SourceAnnuaire source) _creer;
  final InterrupteurAnnuaire _interrupteur;
  final MemoireAnnuaire _memoire;
  AnnuaireRestaurants _actuel;

  /// Relit l'interrupteur : un autre monde, on y passe ; sans réponse,
  /// rien ne change.
  Future<void> relire() async {
    final source = await _interrupteur.lire();
    if (source == null) return;
    if (source != _actuel.source) _actuel = _creer(source);
    await _memoire.retenir(source);
  }

  /// Ne suit plus l'interrupteur (un test).
  void arreter() => WidgetsBinding.instance.removeObserver(this);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(relire());
  }

  @override
  SourceAnnuaire get source => _actuel.source;

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) => _actuel.rechercher(texte, latitude: latitude, longitude: longitude);

  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) => _actuel.lieuxProches(
    latitude: latitude,
    longitude: longitude,
    rayonM: rayonM,
    limite: limite,
  );

  @override
  Future<LieuxDeZone> lieuxDansZone(ZoneCarte zone, {required int zoom}) =>
      _actuel.lieuxDansZone(zone, zoom: zoom);

  @override
  Future<List<LieuRestaurant>> mesLieuxPersonnels() =>
      _actuel.mesLieuxPersonnels();

  @override
  Future<String> idPour(LieuRestaurant lieu) => _actuel.idPour(lieu);
}
