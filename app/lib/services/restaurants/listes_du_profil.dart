import 'package:flutter/foundation.dart';

import '../carte/pays_du_monde.dart';
import '../souvenirs/couverture_profil.dart';
import '../souvenirs/restaurants_profil.dart';
import 'liste_restaurants.dart';
import 'presentation_listes.dart';
import 'type_cuisine.dart';
import '../stockage/photos_legeres.dart';

/// Ce que montre l'onglet Listes d'un profil : son « Enregistrement » et
/// ses listes ; sur mon profil, à part, celles que j'ai épinglées, puis les
/// listes publiques des personnes que je suis ; enfin les listes toutes
/// faites (ses villes, ses cuisines), et leurs images.
///
/// Les listes se lisent avec le profil ; leurs images, seulement à
/// l'ouverture de l'onglet ([ouvrir]) : la plupart des visites d'un profil
/// n'y vont pas.
class ListesDuProfil extends ChangeNotifier {
  ListesDuProfil({
    required this._service,
    required this.profilId,
    required this.estMonProfil,
  });

  final ListeService _service;
  final String profilId;
  final bool estMonProfil;

  /// Les siennes, faites maison ; `null` : pas encore lues.
  List<ListeRestaurants>? get listes => _listes;
  List<ListeRestaurants>? _listes;

  /// Sur mon profil : les listes des autres que j'ai épinglées, à part des
  /// miennes (jamais mélangées, choix du propriétaire, 2026-12-17).
  List<ListeRestaurants> get epinglees => _epinglees;
  List<ListeRestaurants> _epinglees = const [];

  /// Sur mon profil : les listes publiques des personnes que je suis, sauf
  /// celles déjà épinglées (elles sont dans [epinglees]).
  List<ListeRestaurants> get deMesAbonnements => _deMesAbonnements;
  List<ListeRestaurants> _deMesAbonnements = const [];

  /// Ses listes par ville ou par cuisine qu'il a touchées (rangées,
  /// complétées, privées, supprimées).
  List<ListeRestaurants> _parRegle = const [];

  /// Chez un autre : les règles des listes qu'il a rendues privées ou
  /// supprimées, à ne pas recalculer.
  Set<RegleListe> _masquees = const {};

  /// Ses listes par ville, puis par cuisine, telles qu'elles se montrent
  /// (la règle, puis ce que son auteur y a changé).
  List<ListeParRegle> get parVille => listesParRegle(
    GenreRegle.ville,
    [
      for (final v
          in _villes ??
              const <({String ville, List<RestaurantDuProfil> restaurants})>[])
        (
          valeur: v.ville,
          restaurants: [for (final r in v.restaurants) ?restaurantDeListe(r)],
        ),
    ],
    enregistrees: _parRegle,
    masquees: _masquees,
  );
  List<ListeParRegle> get parCuisine => listesParRegle(
    GenreRegle.cuisine,
    [
      for (final c in _cuisines)
        (
          valeur: c.type.name,
          restaurants: [for (final r in c.restaurants) ?restaurantDeListe(r)],
        ),
    ],
    enregistrees: _parRegle,
    masquees: _masquees,
  );

  /// Le pays de chacune de ses villes (son nom français, comme les
  /// contours du monde) : chercher « Belgique » trouve ses villes belges.
  final _pays = <String, PaysVisite>{};

  /// Le pays de [ville] ; `null` : pas encore connu.
  String? paysDeLaVille(String ville) => _pays[ville]?.nom;

  /// Le code de son pays (son drapeau) ; `null` : pas encore connu.
  String? codePaysDeLaVille(String ville) => _pays[ville]?.code;

  /// Les contours des pays sont lus (le profil les charge pour son
  /// bilan) : chaque ville prend le pays d'un de ses restaurants.
  void paysConnus(PaysDe paysDe) {
    for (final v
        in _villes ??
            const <({String ville, List<RestaurantDuProfil> restaurants})>[]) {
      if (_pays.containsKey(v.ville)) continue;
      for (final r in v.restaurants) {
        final (lat, lon) = (r.latitude, r.longitude);
        if (lat == null || lon == null) continue;
        final pays = paysDe(lat, lon);
        if (pays != null) _pays[v.ville] = pays;
        break;
      }
    }
    _prevenir();
  }

  /// Mes listes par ville ou par cuisine supprimées, à rétablir.
  List<ListeRestaurants> get supprimees =>
      estMonProfil ? listesSupprimees(_parRegle) : const [];

  /// Les adresses que j'ai enregistrées ; vide sur le profil d'un autre.
  List<RestaurantDeListe> get enregistrement => _enregistrement;
  List<RestaurantDeListe> _enregistrement = const [];

  /// Ses villes et ses cuisines, de ses visites ; `null` : pas encore lues.
  List<({String ville, List<RestaurantDuProfil> restaurants})>? get villes =>
      _villes;
  List<({String ville, List<RestaurantDuProfil> restaurants})>? _villes;
  List<({TypeCuisine type, List<RestaurantDuProfil> restaurants})>
  get cuisines => _cuisines;
  List<({TypeCuisine type, List<RestaurantDuProfil> restaurants})> _cuisines =
      const [];

  bool get charge => _listes != null && _villes != null;

  /// Par auteur de liste : ce que je vois de ses adresses.
  final _adresses = <String, Map<String, AdresseDeListe>>{};

  /// Les photos choisies des couvertures : chemin → adresse.
  Map<String, String> get photosChoisies => _choisies;
  Map<String, String> _choisies = const {};

  bool _ouvert = false;
  bool _fini = false;

  /// Ce que je vois des adresses de [auteurId] (son profil, ou l'auteur
  /// d'une liste enregistrée).
  Map<String, AdresseDeListe> adressesDe(String auteurId) =>
      _adresses[auteurId] ?? const {};

  /// Trois photos au plus ; vide : aucune que je puisse voir.
  /// Sur la carte d'une liste : petite, les miniatures.
  List<String> couverture(ListeRestaurants liste) => couvertureDe(
    liste,
    adressesDe(liste.auteurId),
    choisies: _choisies,
    petite: true,
  );

  Future<void> charger() async {
    try {
      final (siennes, enregistrees, adresses, masquees, suivies) = await (
        _service.listesDe(profilId),
        estMonProfil
            ? _service.listesEnregistrees()
            : Future.value(const <ListeRestaurants>[]),
        estMonProfil
            ? _service.enregistrement()
            : Future.value(const <RestaurantDeListe>[]),
        estMonProfil
            ? Future.value(const <RegleListe>{})
            : _service.listesMasquees(profilId),
        estMonProfil
            ? _service.listesDeMesAbonnements()
            : Future.value(const <ListeRestaurants>[]),
      ).wait;
      _listes = [
        for (final l in siennes)
          if (l.regle == null) l,
      ];
      _epinglees = enregistrees;
      _parRegle = [
        for (final l in siennes)
          if (l.regle != null) l,
      ];
      _masquees = masquees;
      _enregistrement = adresses;
      final epinglees = {for (final l in enregistrees) l.id};
      _deMesAbonnements = [
        for (final l in suivies)
          if (!epinglees.contains(l.id)) l,
      ];
    } catch (e) {
      debugPrint('ListesDuProfil: $e');
      _listes ??= const [];
    }
    _prevenir();
    if (_ouvert) await _lireImages();
  }

  /// Ses visites sont lues : ses villes et ses cuisines en viennent.
  Future<void> visitesLues(List<VisiteProfil> visites) async {
    _villes = guidesParVille(visites);
    _cuisines = listesParCuisine(visites);
    _prevenir();
    if (_ouvert) await _lireImages();
  }

  /// L'onglet s'ouvre : c'est le moment de chercher les images.
  Future<void> ouvrir() async {
    if (_ouvert) return;
    _ouvert = true;
    await _lireImages();
  }

  Future<void> _lireImages() async {
    if (!charge) return;
    await _lireAdresses();
  }

  Future<void> _lireAdresses() async {
    final parAuteur = <String, Set<String>>{
      profilId: {
        for (final v in _villes!)
          for (final r in v.restaurants) ?r.restaurantId,
        for (final r in _enregistrement) r.restaurantId,
        // Ce qu'il a ajouté à la main dans ses listes par règle.
        for (final l in _parRegle)
          for (final r in l.restaurants) r.restaurantId,
      },
    };
    for (final l in [..._listes!, ..._epinglees, ..._deMesAbonnements]) {
      (parAuteur[l.auteurId] ??= {}).addAll([
        for (final r in l.restaurants) r.restaurantId,
      ]);
    }
    parAuteur.removeWhere((_, ids) => ids.isEmpty);
    try {
      final (lues, choisies) = await (
        Future.wait([
          for (final MapEntry(key: auteur, value: ids) in parAuteur.entries)
            _service.adresses(auteur, ids).then((a) => (auteur, a)),
        ]),
        _service.photos(
          avecVignettes([
            for (final l in [
              ..._listes!,
              ..._epinglees,
              ..._parRegle,
              ..._deMesAbonnements,
            ])
              ...l.couverture,
          ]),
        ),
      ).wait;
      for (final (auteur, adresses) in lues) {
        _adresses[auteur] = adresses;
      }
      _choisies = choisies;
    } catch (e) {
      // Sans elles, les listes se lisent quand même.
      debugPrint('ListesDuProfil: adresses : $e');
    }
    _prevenir();
  }

  void _prevenir() {
    if (!_fini) notifyListeners();
  }

  @override
  void dispose() {
    _fini = true;
    super.dispose();
  }
}

/// Ce restaurant d'un profil, pour une liste ; `null` sans identifiant (il
/// n'ouvrirait aucune fiche).
RestaurantDeListe? restaurantDeListe(RestaurantDuProfil r) =>
    r.restaurantId == null
    ? null
    : RestaurantDeListe(
        restaurantId: r.restaurantId!,
        nom: r.nom,
        ville: r.ville,
        latitude: r.latitude,
        longitude: r.longitude,
        categories: r.categories,
      );
