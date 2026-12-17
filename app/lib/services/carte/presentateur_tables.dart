import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'carte_des_tables.dart';
import 'ciel_de_moi.dart';
import 'endroits_de_loin.dart';
import 'filtres_carte.dart';
import 'iso_pays.dart';
import 'lieu_carte.dart';
import 'nouveautes_carte.dart';

/// Ce que la carte des tables montre de l'Explorer : ses tables (les lieux
/// du mode, avec ce que le téléphone a retenu : nouvelles, vues), leur
/// place à chaque mouvement ([placer]), leurs lumières et leurs pays.
///
/// L'écran lui donne les lieux et ce que regarde la carte ; il rend ce
/// qu'il faut poser. Tout se vérifie ici, sans carte.
class PresentateurTables extends ChangeNotifier {
  PresentateurTables({
    NouveautesCarte? nouveautes,
    this.endroitsDe = endroitsDesPoints,
    DateTime Function()? maintenant,
  }) : _nouveautes = nouveautes ?? NouveautesCarte(maintenant: maintenant),
       _maintenant = maintenant ?? DateTime.now;

  final NouveautesCarte _nouveautes;
  final DateTime Function() _maintenant;

  /// Le pays et la grande ville de chaque point, par sa clé (calculés hors
  /// de l'interface).
  final Future<Map<String, EndroitTable>> Function(
    Map<String, ({double latitude, double longitude})> points,
  )
  endroitsDe;

  List<LieuCarte> _lieux = const [];
  ModeExplorer _mode = ModeExplorer.cercle;
  final Map<String, EndroitTable> _endroits = {};
  final Set<String> _endroitsDemandes = {};
  bool _nouveautesLues = false;

  List<TableCarte> _tables = const [];
  PlaceurTables? _placeur;
  LargeurEtiquette? _largeur;
  LargeurNom? _largeurNom;

  /// Les tables telles que la carte les montre.
  List<TableCarte> get tables => _tables;

  /// Vue Amis, de loin : un point par table, d'où part la lumière
  /// (GeoJSON).
  String get lumieres => _lumieres;
  String _lumieres = _vide;

  /// Vue Moi, de loin : mes restaurants en étoiles ([cielDeMoi]).
  CielDeMoi get ciel => _ciel;
  CielDeMoi _ciel = CielDeMoi.vide;

  /// La vue Moi, où la nuit tombe quand on s'éloigne.
  bool get moi => _mode == ModeExplorer.mesAdresses;

  /// La vue Amis filtrée sur une seule personne, sans autre filtre.
  bool _personneSeule = false;

  /// Les restaurants d'une seule personne, moi ou une autre : de loin, ils
  /// deviennent sa Constellation.
  bool get constellation => moi || _personneSeule;

  /// Les codes ISO des pays où il y a des tables : leur contour.
  List<String> get paysAllumes => _paysAllumes;
  List<String> _paysAllumes = const [];

  /// La carte mesure ses étiquettes et ses noms : il faut le savoir avant
  /// de placer quoi que ce soit.
  void mesures(LargeurEtiquette largeur, LargeurNom largeurNom) {
    _largeur = largeur;
    _largeurNom = largeurNom;
    _placeur = null;
  }

  /// Les lieux du mode ont changé. [sansFiltre] : la vue Amis telle quelle,
  /// où se découvrent les tables qui arrivent.
  Future<void> lieux(
    List<LieuCarte> lieux, {
    required ModeExplorer mode,
    required bool sansFiltre,
    bool personneSeule = false,
  }) async {
    _lieux = lieux;
    _mode = mode;
    _personneSeule = personneSeule && mode == ModeExplorer.cercle;
    if (!_nouveautesLues) {
      await _nouveautes.charger();
      _nouveautesLues = true;
    }
    if (mode == ModeExplorer.cercle && sansFiltre) {
      _nouveautes.connaitre({
        for (final l in lieux)
          if (!l.duReseauEtendu) l.cle: l.arriveeLe,
      });
    }
    _recomposer();
    _demanderEndroits();
  }

  /// J'ai ouvert une table (touchée sur la carte ou dans la liste) : elle
  /// n'est plus nouvelle, et « vu » pendant vingt-quatre heures.
  void ouvrir(String cle) {
    if (_nouveautes.ouvrir(cle)) _recomposer();
  }

  void _recomposer() {
    final maintenant = _maintenant();
    _tables = [
      for (final l in _lieux)
        tableDepuisLieu(
          l,
          nouvelle: _nouveautes.nouvelle(l.cle),
          vue: _nouveautes.vueRecemment(l.cle),
          endroit: _endroits[l.cle],
          maintenant: maintenant,
        ),
    ];
    _placeur = null;
    _lumieres = constellation ? _vide : _enPoints();
    _ciel = constellation ? cielDeMoi(_mesVilles()) : CielDeMoi.vide;
    _paysAllumes = ({for (final t in _tables) ?isoDesPays[t.pays]}.toList()
      ..sort());
    notifyListeners();
  }

  Future<void> _demanderEndroits() async {
    final manquants = {
      for (final l in _lieux)
        if (_endroitsDemandes.add(l.cle))
          l.cle: (latitude: l.latitude, longitude: l.longitude),
    };
    if (manquants.isEmpty) return;
    try {
      _endroits.addAll(await endroitsDe(manquants));
      _recomposer();
    } catch (e) {
      debugPrint('PresentateurTables : endroits : $e');
    }
  }

  /// Ce qu'il faut poser sur la carte pour [vue] ; [choisie] : la table
  /// en avant, son nom en plus ; [estomper] : on l'a touchée, les autres
  /// passent au second plan.
  List<RepereTables> placer(
    VueTables vue, {
    String? choisie,
    bool estomper = true,
  }) {
    final largeur = _largeur, largeurNom = _largeurNom;
    if (largeur == null || largeurNom == null) return const [];
    final placeur = _placeur ??= PlaceurTables(
      _tables,
      largeurEtiquette: largeur,
      largeurNom: largeurNom,
    );
    return placeur.placer(vue, choisie: choisie, estomper: estomper);
  }

  String _enPoints() => jsonEncode({
    'type': 'FeatureCollection',
    'features': [
      for (final t in _tables)
        {
          'type': 'Feature',
          'geometry': {
            'type': 'Point',
            'coordinates': [t.longitude, t.latitude],
          },
          'properties': const <String, Object>{},
        },
    ],
  });

  /// Les villes où j'ai mangé : leur centre, mes repas et leurs tables.
  /// Filtrée sur une personne, la base ne compte que ses visites à elle.
  int _repas(LieuCarte l) => _personneSeule ? l.visites : l.mesVisites;

  List<VilleDuCiel> _mesVilles() {
    final villes = <String, List<LieuCarte>>{};
    for (final l in _lieux) {
      final a = _personneSeule ? !l.duReseauEtendu : l.visiteParMoi;
      if (!a || l.ville.isEmpty) continue;
      final cle = cleDeVille(
        l.ville,
        villes,
        (v) => memeVille(
          v.first.latitude,
          v.first.longitude,
          l.latitude,
          l.longitude,
        ),
      );
      (villes[cle] ??= []).add(l);
    }
    double milieu(List<LieuCarte> lieux, double Function(LieuCarte) de) =>
        lieux.fold(0.0, (n, l) => n + de(l)) / lieux.length;
    return [
      for (final MapEntry(key: cle, value: lieux) in villes.entries)
        (
          ville: EndroitCarte(
            cle: cle,
            nom: lieux.first.ville,
            latitude: milieu(lieux, (l) => l.latitude),
            longitude: milieu(lieux, (l) => l.longitude),
            poids: lieux.fold(0, (n, l) => n + math.max(1, _repas(l))),
            pays: _endroits[lieux.first.cle]?.pays,
            grandeVille: _endroits[lieux.first.cle]?.grandeVille,
          ),
          tables: [
            for (final l in lieux)
              (
                cle: l.cle,
                latitude: l.latitude,
                longitude: l.longitude,
                repas: math.max(1, _repas(l)),
                premiere: _personneSeule
                    ? l.derniereVisite
                    : l.maPremiereVisite,
              ),
          ],
        ),
    ];
  }

  static const _vide = '{"type":"FeatureCollection","features":[]}';
}
