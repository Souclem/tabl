import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../l10n/textes.dart';

/// La carte des tables de l'Explorer : à chaque mouvement de la carte, ce
/// qu'il faut y poser ([PresentateurTables] le place, ceci le traduit pour
/// la carte), et ce que la carte doit savoir pour le dessiner
/// ([configuration]).
class TablesExplorer {
  TablesExplorer({PresentateurTables? presentateur})
    : presentateur = presentateur ?? PresentateurTables() {
    this.presentateur.addListener(_tablesChangees);
  }

  final PresentateurTables presentateur;

  /// Ce que la carte montre en ce moment.
  final calque = ValueNotifier<CalqueTables>(CalqueTables.vide);

  /// Mes restaurants en étoiles (vue Moi), tels que le ciel les dessine, et
  /// la caméra qu'il suit.
  final vueCamera = ValueNotifier<CameraCarte?>(null);
  NuitEtoilee get ciel {
    final c = presentateur.ciel;
    if (!identical(c, _cielDe)) {
      _cielDe = c;
      _ciel = _enNuit(c);
    }
    return _ciel;
  }

  CielDeMoi? _cielDe;
  NuitEtoilee _ciel = NuitEtoilee.vide;

  /// Il fait nuit sur la carte ; elle montre la Terre entière.
  final nuitTombee = ValueNotifier<bool>(false);
  final terreEntiere = ValueNotifier<bool>(false);

  /// Ce que regarde la carte, et la zone où un repère a le droit d'être
  /// (ni sous la recherche, ni sous la liste) : en haut, en bas.
  CameraCarte? _camera;
  double _hautLibre = 0;
  double _basLibre = 0;
  String? _choisie;
  bool _touchee = false;

  /// Les repères posés, pour retrouver une bulle touchée.
  List<RepereTables> _reperes = const [];

  bool? _sombre;
  StyleCarte? _style;
  String? _langue;
  String? _styleJson;
  PaletteFond? _fond;

  Timer? _attente;
  DateTime _dernierPlacement = DateTime(2000);

  /// Pas plus d'un placement toutes les [_intervalle] pendant que la carte
  /// bouge ; le dernier mouvement est toujours placé.
  static const _intervalle = Duration(milliseconds: 60);

  void dispose() {
    _attente?.cancel();
    presentateur.removeListener(_tablesChangees);
    presentateur.dispose();
    calque.dispose();
    vueCamera.dispose();
    nuitTombee.dispose();
    terreEntiere.dispose();
  }

  /// Le style de la carte et ce qu'elle doit savoir pour la dessiner.
  CarteTables configuration({
    required StyleCarte style,
    required bool sombre,
    required String langue,
    required ValueChanged<String> onTapBulle,
    ValueChanged<double>? onEloigner,
    VoidCallback? onEloignerFini,
  }) {
    if (style != _style || sombre != _sombre || langue != _langue) {
      final fond = style.palette(sombre: sombre);
      _style = style;
      _sombre = sombre;
      _langue = langue;
      _fond = fond;
      _styleJson = styleCarteTables(fond, langue: langue);
      // Mesurées dans les couleurs de la nuit ou du jour : les mêmes
      // largeurs, mais on repart propre.
      presentateur.mesures(_largeur, largeurNomBulle);
      _placerBientot();
    }
    return CarteTables(
      style: _styleJson!,
      fond: _fond!,
      calque: calque,
      texteVu: tr.carteTableVue,
      texteNouveau: tr.carteTableNouvelle,
      lumieres: presentateur.lumieres,
      nuit: presentateur.constellation && !presentateur.ciel.estVide
          ? nuit
          : null,
      pays: presentateur.paysAllumes,
      onCamera: camera,
      onTapBulle: onTapBulle,
      onEloigner: onEloigner,
      onEloignerFini: onEloignerFini,
    );
  }

  double _largeur(
    TableCarte table, {
    required bool grande,
    required bool choisie,
  }) => largeurEtiquette(
    _etiquette(table, grande: grande, choisie: choisie),
    sombre: _sombre ?? false,
    texteVu: tr.carteTableVue,
  );

  /// La carte a bougé.
  void camera(CameraCarte camera) {
    _camera = camera;
    vueCamera.value = camera;
    _placerBientot();
  }

  /// La place libre en haut (la recherche) et en bas (la liste).
  void zoneLibre({required double haut, required double bas}) {
    if (haut == _hautLibre && bas == _basLibre) return;
    _hautLibre = haut;
    _basLibre = bas;
    _placerBientot();
  }

  /// La table en avant : son nom en plus. [touchee] (sur la carte ou dans
  /// la liste) : les autres s'estompent ; sinon elle est seulement la
  /// première de la liste, et la carte garde toutes ses couleurs.
  void choisir(String? cle, {required bool touchee}) {
    if (cle == _choisie && touchee == _touchee) return;
    _choisie = cle;
    _touchee = touchee;
    _placerBientot();
  }

  /// Le zoom de la carte, s'il est connu.
  double? get zoom => _camera?.zoom;

  static const _zoomTerreVue = 2.3;

  /// Quand la nuit tombe, pour la carte comme pour le ciel.
  static const NuitCarte nuit = (pleine: zoomNuitPleine, finie: zoomNuitFinie);

  /// La galaxie touchée.
  AmasDuCiel? galaxie(String id) {
    for (final n in presentateur.ciel.niveaux) {
      for (final a in n.amas) {
        if (a.cle == id) return a;
      }
    }
    return null;
  }

  /// Le repère touché : une bulle, un pays.
  RepereTables? repere(String id) {
    for (final r in _reperes) {
      if (r.id == id) return r;
    }
    return null;
  }

  void _tablesChangees() => _placerBientot();

  void _placerBientot() {
    if (_attente?.isActive ?? false) return;
    final depuis = DateTime.now().difference(_dernierPlacement);
    if (depuis >= _intervalle) {
      _placer();
    } else {
      _attente = Timer(_intervalle - depuis, _placer);
    }
  }

  void _placer() {
    final c = _camera;
    if (c == null || _sombre == null) return;
    _dernierPlacement = DateTime.now();
    final ciel = presentateur.constellation && !presentateur.ciel.estVide;
    nuitTombee.value = ciel && c.zoom < (zoomNuitPleine + zoomNuitFinie) / 2;
    terreEntiere.value = ciel && c.zoom < _zoomTerreVue;
    if (ciel && c.zoom < zoomPremieresEtoiles) {
      // La place est aux étoiles : on touche leurs galaxies.
      _reperes = const [];
      calque.value = CalqueTables(
        cibles: [
          for (final a in presentateur.ciel.amasAu(c.zoom))
            CibleCarte(id: a.cle, latitude: a.latitude, longitude: a.longitude),
        ],
      );
      return;
    }
    final vue = VueTables(
      latitude: c.latitude,
      longitude: c.longitude,
      zoom: c.zoom,
      largeur: c.largeur,
      hauteur: c.hauteur,
      sure: (
        g: 6,
        h: _hautLibre + 4,
        d: c.largeur - 6,
        b: c.hauteur - _basLibre - 4,
      ),
      margeHaut: c.margeHaut,
      margeBas: c.margeBas,
      margeGauche: c.margeGauche,
      margeDroite: c.margeDroite,
    );
    final reperes = presentateur.placer(
      vue,
      choisie: _choisie,
      estomper: _touchee,
    );
    _reperes = reperes;
    calque.value = calqueDesReperes(reperes);
  }
}

NuitEtoilee _enNuit(CielDeMoi c) => NuitEtoilee(
  niveaux: [
    for (final n in c.niveaux)
      (
        amas: [
          for (final a in n.amas)
            AmasNuit(
              cle: a.cle,
              nom: a.nom,
              detail: [
                tr.nbTablesCiel(a.tables),
                if (a.pays > 1)
                  tr.nbPaysCiel(a.pays)
                else if (a.villes > 1)
                  tr.nbVilles(a.villes),
              ].join(' · '),
              tables: a.tables,
              parent: a.parent,
              principal: a.principal,
              rayon: a.rayon,
              rang: a.rang,
              latitude: a.latitude,
              longitude: a.longitude,
            ),
        ],
        liens: n.liens,
      ),
  ],
  etoiles: [
    for (final e in c.etoiles)
      EtoileNuit(
        repas: e.table.repas,
        rang: e.rang,
        amas: e.amas,
        latitude: e.table.latitude,
        longitude: e.table.longitude,
      ),
  ],
);

/// Les repères du placement, tels que la carte les dessine.
CalqueTables calqueDesReperes(List<RepereTables> reperes) {
  final etiquettes = <EtiquetteCarte>[];
  final bulles = <BulleCarte>[];
  final cibles = <CibleCarte>[];
  for (final r in reperes) {
    switch (r) {
      case EtiquetteTable():
        etiquettes.add(
          _etiquette(
            r.table,
            grande: r.grande,
            choisie: r.choisie,
            sens: r.sens,
            dx: r.dx,
            attenuee: r.attenuee,
            ordre: r.ordre,
          ),
        );
      case BulleTables():
        bulles.add(
          BulleCarte(
            id: r.id,
            latitude: r.latitude,
            longitude: r.longitude,
            tables: r.tables,
            faites: r.faites,
            nouvelles: r.nouvelles,
            diametre: r.diametre,
            police: policeBulle(r.bande),
            nom: r.nom,
            nomX: r.nomX,
            nomY: r.nomY,
            attenuee: r.attenuee,
            ordre: r.ordre,
          ),
        );
      case CiblePays():
        cibles.add(
          CibleCarte(id: r.id, latitude: r.latitude, longitude: r.longitude),
        );
    }
  }
  return CalqueTables(etiquettes: etiquettes, bulles: bulles, cibles: cibles);
}

/// L'étiquette d'une table : sa note, sinon le nombre de personnes qui y
/// sont allées ; son nom quand elle est choisie.
EtiquetteCarte _etiquette(
  TableCarte t, {
  required bool grande,
  required bool choisie,
  SensEtiquette sens = SensEtiquette.haut,
  double dx = 0,
  bool attenuee = false,
  double ordre = 0,
}) {
  final note = t.note;
  final personnes = note == null && t.personnes > 0;
  return EtiquetteCarte(
    cle: t.cle,
    latitude: t.latitude,
    longitude: t.longitude,
    texte: note ?? (personnes ? nombreLisible(t.personnes) : '–'),
    personnes: personnes,
    nom: choisie ? t.nom : null,
    sens: switch (sens) {
      SensEtiquette.haut => SensPointe.haut,
      SensEtiquette.bas => SensPointe.bas,
      SensEtiquette.droite => SensPointe.droite,
      SensEtiquette.gauche => SensPointe.gauche,
    },
    dx: dx,
    faite: t.faite,
    nouvelle: t.nouvelle,
    enregistree: t.enregistree,
    vue: t.vue,
    vogue: t.enVogue,
    etendue: t.etendue,
    grande: grande,
    attenuee: attenuee,
    ordre: ordre,
  );
}
