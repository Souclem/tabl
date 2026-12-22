import 'dart:math' as math;

import 'endroits_de_loin.dart';
import 'iso_pays.dart' show EndroitTable;
import 'lieu_carte.dart';
import 'presentation_carte.dart';
import 'regroupement_tables.dart';

/// La carte des tables, comme sa maquette (artefact « Tabl · Carte des
/// tables », v12 et v13) : ce qu'elle montre à chaque instant, et où.
///
/// Une table est une note ou fait partie d'une bulle, jamais un point
/// seul. De près (niveau Quartier et plus), chaque table a son étiquette
/// (« ★ 4,7 », pointée vers elle : au-dessus, sinon en dessous, sinon à
/// côté, jamais coupée par le bord ni cachée sous ce qui flotte sur la
/// carte) ; celle qui n'a pas la place rejoint la bulle la plus proche.
/// Plus loin, une bulle par quartier (Ville) puis par ville (Pays), à sa
/// vraie place, et au nom de ce qu'elle réunit ([reunirDeLoin]) ; au
/// niveau Monde, des lumières (dessinées par la carte).
///
/// Une bulle réunit toujours au moins deux tables : seule, une table montre
/// sa note, même de loin (une bulle « 1 » obligeait à zoomer pour rien).
///
/// Tout se calcule ici, en points d'écran, sans carte : l'écran donne ce
/// que la carte regarde ([VueTables]), la carte pose ce qui est rendu.

// --- Les niveaux (zooms de Mapbox : ceux de la maquette, un cran plus
// bas) ----------------------------------------------------------------------

/// Où va la carte quand on touche… un pays (Monde), une ville (Pays), un
/// quartier (Ville).
/// Le monde entier : là où s'ouvre « Ma carte ».
const zoomMonde = 1.6;
const zoomPays = 5.4;
const zoomVille = 11.2;
const zoomQuartier = 13.4;

/// À partir de là, chaque table a son étiquette (niveau Quartier).
const zoomEtiquettes = 11.85;

/// À partir de là, les étiquettes sont plus grandes (niveau Rue).
const zoomGrandesEtiquettes = 13.9;

/// Au-delà, plus de lumières (niveau Monde) : des bulles.
const zoomLumieres = 3.6;

/// Les trois bandes de taille des bulles loin des tables, et celle de
/// près : 0 Monde, 1 Pays, 2 Ville, 3 Quartier et plus.
int bandeDeZoom(double z) => z < zoomLumieres
    ? 0
    : z < 9.6
    ? 1
    : z < zoomEtiquettes
    ? 2
    : 3;

/// Le diamètre d'une bulle de [n] tables dans sa bande, et la taille de
/// son nombre.
double tailleBulle(int bande, int n) => switch (bande) {
  0 => n < 10 ? 22 : (n < 100 ? 25 : 28),
  1 => n < 10 ? 26 : (n < 100 ? 29 : 33),
  2 => n < 10 ? 28 : (n < 40 ? 32 : (n < 150 ? 37 : 42)),
  _ => n < 10 ? 26 : (n < 40 ? 30 : 34),
};
double policeBulle(int bande) => const [11.0, 11.5, 12.5, 12.0][bande];

/// Une table en vogue : au moins autant de visites de mes amis ces
/// [joursVogue] derniers jours.
const visitesVogue = 5;
const joursVogue = 30;

/// Une table nouvelle le reste tant de jours (si je ne l'ai pas ouverte).
const joursNouveaute = 30;

// --- Ce qu'on donne ---------------------------------------------------------

/// Une table telle que la carte la montre.
class TableCarte {
  const TableCarte({
    required this.cle,
    required this.latitude,
    required this.longitude,
    required this.nom,
    this.note,
    this.valeurNote = 0,
    this.faite = false,
    this.nouvelle = false,
    this.enregistree = false,
    this.vue = false,
    this.enVogue = false,
    this.etendue = false,
    this.personnes = 0,
    this.ville = '',
    this.quartier,
    this.pays,
    this.grandeVille,
  });

  final String cle;
  final double latitude;
  final double longitude;
  final String nom;

  /// « 4,7 », prêt à afficher ; `null` : pas de note.
  final String? note;
  final double valeurNote;

  /// J'y suis allé : blanche (une perle le jour, une lumière la nuit).
  final bool faite;

  /// Arrivée depuis peu et jamais ouverte : la capsule « NEW ».
  final bool nouvelle;
  final bool enregistree;

  /// Ouverte aujourd'hui : « vu ».
  final bool vue;
  final bool enVogue;

  /// Du seul réseau étendu, où [personnes] sont allées.
  final bool etendue;
  final int personnes;
  final String ville;
  final String? quartier;

  /// Son pays (son nom dans les contours du monde), si on le connaît.
  final String? pays;

  /// La grande ville dont elle fait partie (Ixelles : Bruxelles).
  final GrandeVille? grandeVille;

  /// Elle garde son étiquette quand la place manque.
  bool get importante => enregistree || vue || nouvelle || enVogue;

  /// Son rang parmi les étiquettes : qui passe d'abord.
  double get priorite =>
      (vue ? 40 : 0) +
      (enregistree ? 30 : 0) +
      (nouvelle ? 24 : 0) +
      (enVogue ? 20 : 0) +
      valeurNote -
      (etendue ? 50 : 0);
}

/// La table telle que la carte la montre, d'après ce que la base en dit
/// et ce que le téléphone a retenu ([nouvelle], [vue]).
TableCarte tableDepuisLieu(
  LieuCarte lieu, {
  bool nouvelle = false,
  bool vue = false,
  EndroitTable? endroit,
  DateTime? maintenant,
}) {
  final note = noteLieu(lieu, maintenant: maintenant);
  final jour = maintenant ?? DateTime.now();
  final recentes = lieu.datesRessentis
      .where((d) => d != null && jour.difference(d).inDays <= joursVogue)
      .length;
  return TableCarte(
    cle: lieu.cle,
    latitude: lieu.latitude,
    longitude: lieu.longitude,
    nom: lieu.nom,
    note: note == null ? null : noteLisible(note.note),
    valeurNote: note?.note ?? 0,
    faite: lieu.visiteParMoi,
    nouvelle: nouvelle && !lieu.visiteParMoi,
    enregistree: lieu.estEnvie,
    vue: vue,
    enVogue: !lieu.duReseauEtendu && recentes >= visitesVogue,
    etendue: lieu.duReseauEtendu,
    personnes: lieu.duReseauEtendu ? lieu.etendus : lieu.amis,
    ville: lieu.ville,
    quartier: lieu.quartier,
    pays: endroit?.pays,
    grandeVille: endroit?.grandeVille,
  );
}

/// Une zone de l'écran, en points.
typedef Boite = ({double g, double h, double d, double b});

/// Ce que regarde la carte : son centre et son zoom (ceux de Mapbox), sa
/// taille, la marge de sa caméra, la zone où un repère a le droit d'être
/// ([sure] : ni sous la recherche, ni sous la liste) et ce qui flotte
/// dedans ([obstacles]).
class VueTables {
  const VueTables({
    required this.latitude,
    required this.longitude,
    required this.zoom,
    required this.largeur,
    required this.hauteur,
    required this.sure,
    this.obstacles = const [],
    this.margeHaut = 0,
    this.margeBas = 0,
    this.margeGauche = 0,
    this.margeDroite = 0,
  });

  final double latitude;
  final double longitude;
  final double zoom;
  final double largeur;
  final double hauteur;
  final Boite sure;
  final List<Boite> obstacles;
  final double margeHaut;
  final double margeBas;
  final double margeGauche;
  final double margeDroite;
}

// --- Ce qu'on rend -----------------------------------------------------------

/// Le côté de sa table où se pose une étiquette : au-dessus (la pointe en
/// bas), en dessous, à droite ou à gauche.
enum SensEtiquette { haut, bas, droite, gauche }

sealed class RepereTables {
  const RepereTables();

  /// Pour retrouver le même repère d'une fois à l'autre.
  String get id;

  /// Qui passe devant : le plus grand.
  double get ordre;
}

/// L'étiquette d'une table, posée sur elle : [dx] la fait glisser au-dessus
/// de sa pointe pour rester entière.
class EtiquetteTable extends RepereTables {
  const EtiquetteTable({
    required this.table,
    required this.sens,
    required this.dx,
    required this.grande,
    required this.choisie,
    required this.ordre,
    this.attenuee = false,
  });

  final TableCarte table;
  final SensEtiquette sens;
  final double dx;
  final bool grande;

  /// Touchée : elle montre aussi le nom.
  final bool choisie;

  /// Une autre est choisie : celle-ci passe au second plan.
  final bool attenuee;
  @override
  final double ordre;

  @override
  String get id => 't:${table.cle}';
}

/// Une bulle : plusieurs tables, jamais une seule. Toujours posée sur
/// [latitude], [longitude], jamais à côté ; son [nom] (une ville, un
/// quartier) en ([nomX], [nomY]) depuis le même point, coin haut gauche.
class BulleTables extends RepereTables {
  const BulleTables({
    required this.id,
    required this.latitude,
    required this.longitude,
    required this.tables,
    required this.faites,
    required this.nouvelles,
    required this.bande,
    required this.cles,
    this.nom,
    this.nomX = 0,
    this.nomY = 0,
    this.zoomOuverture,
    this.attenuee = false,
  }) : assert(tables > 1, 'une table seule montre sa note');

  @override
  final String id;
  final double latitude;
  final double longitude;
  final int tables;
  final int faites;
  final int nouvelles;
  final int bande;
  final List<String> cles;

  /// Prêt à afficher, dans la langue de l'app.
  final String? nom;
  final double nomX;
  final double nomY;

  /// Le zoom où elle s'ouvre (là où la carte va quand on la touche) ;
  /// `null` : ses tables sont à la même adresse, elle ne s'ouvre plus.
  final double? zoomOuverture;
  final bool attenuee;

  double get diametre => tailleBulle(bande, tables);

  @override
  double get ordre => 500 + math.min(tables, 999) / 1000;
}

/// Un pays où il y a des tables, au niveau Monde : on le touche pour y
/// aller (sa ville principale, [zoomPays]).
class CiblePays extends RepereTables {
  const CiblePays({
    required this.pays,
    required this.latitude,
    required this.longitude,
  });

  final String pays;
  final double latitude;
  final double longitude;

  @override
  String get id => 'p:$pays';
  @override
  double get ordre => 0;
}

// --- Le placement ------------------------------------------------------------

/// La largeur (en points) de l'étiquette d'une table, sans sa pointe :
/// mesurée par la carte, qui la dessine.
typedef LargeurEtiquette =
    double Function(
      TableCarte table, {
      required bool grande,
      required bool choisie,
    });

/// La largeur du nom d'une bulle (une ville, un quartier).
typedef LargeurNom = double Function(String nom);

/// Place les tables à chaque mouvement de la carte. Se souvient de ce
/// qu'il a fait la fois d'avant (le côté de chaque étiquette, le niveau
/// de regroupement), pour que rien n'hésite d'une image à l'autre.
class PlaceurTables {
  PlaceurTables(
    this.tables, {
    required this.largeurEtiquette,
    required this.largeurNom,
  }) {
    final points = [for (final t in tables) mercator(t.latitude, t.longitude)];
    _merc = points;
    // Des groupes plus larges jusqu'au niveau Quartier (moins de choses à
    // lire), plus serrés à partir de la Rue ; chaque table seule tout près.
    _quartier = RegroupementTables(points, rayon: 40, zoomMax: 13);
    _rue = RegroupementTables(points, rayon: 26, zoomMax: 15);
    _agreger();
    _paysCibles = _ciblesPays();
  }

  final List<TableCarte> tables;
  final LargeurEtiquette largeurEtiquette;
  final LargeurNom largeurNom;

  late final List<({double x, double y})> _merc;
  late final RegroupementTables _quartier;
  late final RegroupementTables _rue;

  /// Les villes (bande 1) et les quartiers (bande 2) où il y a des tables,
  /// par leur clé.
  late final Map<int, Map<String, _Agregat>> _parCle;
  late final List<CiblePays> _paysCibles;

  /// Les bulles de loin déjà réunies, par bande et par quart de zoom.
  final Map<(int, int), _VueDeLoin> _parPalier = {};

  /// Ce qui sépare au moins deux bulles, de loin (en points).
  static const _ecartBulles = 6.0;

  /// Le côté choisi pour chaque étiquette la fois d'avant.
  final Map<String, SensEtiquette> _sens = {};

  /// Le niveau de regroupement retenu (et pour quel zoom).
  int? _niveauRetenu;
  int? _niveauDemande;

  /// Au plus autant de bulles à l'écran au niveau Quartier ; on regroupe
  /// un cran plus tôt au-delà, on se sépare de nouveau en deçà de
  /// [_bullesMin] (l'écart évite d'hésiter).
  static const _bullesMax = 24;
  static const _bullesMin = 18;

  /// Une table importante peut cacher jusqu'à 4 tables ordinaires ; une
  /// ordinaire, une (deux de près).
  static const _budgetImportante = 4;
  static const _budget = 1;

  /// Ce qu'il faut montrer pour [vue]. [choisie] : la table en avant, avec
  /// son nom ; [estomper] : on l'a touchée, les autres passent au second
  /// plan (sinon elle est seulement la première de la liste).
  List<RepereTables> placer(
    VueTables vue, {
    String? choisie,
    bool estomper = true,
  }) {
    final z = vue.zoom;
    final bande = bandeDeZoom(z);
    final p = _Projection(vue);
    if (bande == 0) {
      return [
        for (final c in _paysCibles)
          if (p.dans(c.latitude, c.longitude, vue.sure, 12)) c,
      ];
    }
    if (bande < 3) return _loin(vue, p, bande, choisie, estomper);
    return _pres(vue, p, choisie, estomper);
  }

  // --- De loin : une bulle par ville, par quartier ---------------------------

  void _agreger() {
    final villes = <String, _Agregat>{};
    final quartiers = <String, _Agregat>{};
    for (final (i, t) in tables.indexed) {
      if (t.ville.isEmpty) continue;
      final cle = cleDeVille(t.ville, villes, (v) {
        final p = tables[v.indices.first];
        return memeVille(p.latitude, p.longitude, t.latitude, t.longitude);
      });
      final ville = (villes[cle] ??= _Agregat(cle, t.ville))..ajouter(i, t);
      final nom = (t.quartier?.isNotEmpty ?? false) ? t.quartier : null;
      final cleQuartier = nom == null ? cle : '$cle|$nom';
      (quartiers[cleQuartier] ??= _Agregat(
        cleQuartier,
        nom ?? t.ville,
        ville,
      )).ajouter(i, t);
    }
    _parCle = {1: villes, 2: quartiers};
  }

  /// Le repère d'un pays : sa ville où il y a le plus de tables.
  List<CiblePays> _ciblesPays() {
    final parPays = <String, _Agregat>{};
    for (final v in _parCle[1]!.values) {
      final pays = v.endroit.pays;
      if (pays == null) continue;
      final deja = parPays[pays];
      if (deja == null || v.indices.length > deja.indices.length) {
        parPays[pays] = v;
      }
    }
    return [
      for (final MapEntry(key: pays, value: ville) in parPays.entries)
        CiblePays(
          pays: pays,
          latitude: ville.endroit.latitude,
          longitude: ville.endroit.longitude,
        ),
    ];
  }

  /// Ce qu'il y a à montrer à ce zoom, du plus grand au plus petit, chaque
  /// bulle à sa vraie place et à son nom ([reunirDeLoin]) ; une table seule
  /// a son étiquette, ou rejoint la bulle la plus proche si sa note n'a pas
  /// la place.
  ///
  /// Cela ne dépend que du zoom, par quarts (arrondi vers le bas, là où
  /// tout est le plus serré) : faire glisser la carte n'y change rien.
  _VueDeLoin _vueDeLoin(int bande, int palier) {
    if (_parPalier[(bande, palier)] case final deja?) return deja;
    final monde = 512 * math.pow(2, palier / 4).toDouble();
    var etiquettes = <String, _Pose>{};
    final groupes = reunirDeLoin(
      [for (final a in _parCle[bande]!.values) a.endroit],
      monde: monde,
      taille: (g) => _coteDeLoin(bande, g),
      ecart: _ecartBulles,
      sansPlace: (groupes) {
        final (:posees, :restent) = _poserSeules(bande, groupes, monde);
        etiquettes = posees;
        return restent;
      },
    );
    return _parPalier[(bande, palier)] = (
      groupes: groupes,
      etiquettes: etiquettes,
    );
  }

  /// Où va l'étiquette de chaque table seule, entre les bulles et les
  /// autres étiquettes, sans tenir compte de l'écran ; et celles qui
  /// n'ont pas la place.
  ({Map<String, _Pose> posees, List<GroupeEndroits> restent}) _poserSeules(
    int bande,
    List<GroupeEndroits> groupes,
    double monde,
  ) {
    const partout = (
      g: double.negativeInfinity,
      h: double.negativeInfinity,
      d: double.infinity,
      b: double.infinity,
    );
    final occupees = [
      for (final g in groupes)
        if (g.poids > 1)
          _boiteBulle(
            g.merc.x * monde,
            g.merc.y * monde,
            _coteDeLoin(bande, g) / 2 + 3,
          ),
    ];
    final seules = [
      for (final g in groupes)
        if (g.poids == 1) (g, _tableSeule(bande, g)),
    ]..sort((a, b) => _rangTable(b.$2).compareTo(_rangTable(a.$2)));
    final posees = <String, _Pose>{};
    final restent = <GroupeEndroits>[];
    for (final (g, t) in seules) {
      final (:w, :hh) = _mesure(t);
      final pose = _placerEtiquette(
        g.merc.x * monde,
        g.merc.y * monde,
        w,
        hh,
        partout,
        occupees,
        (_) => 0,
        0,
        null,
      );
      if (pose == null) {
        restent.add(g);
        continue;
      }
      occupees.add(pose.boite);
      posees[t.cle] = (sens: pose.sens, dx: pose.dx);
    }
    return (posees: posees, restent: restent);
  }

  /// La table d'un groupe qui n'en a qu'une.
  TableCarte _tableSeule(int bande, GroupeEndroits g) =>
      tables[_dansLeGroupe(bande, g).single.indices.single];

  /// La place d'une étiquette.
  ({double w, double hh}) _mesure(
    TableCarte t, {
    bool grande = false,
    bool choisie = false,
  }) {
    final kv = t.enVogue ? 1.17 : 1.0;
    return (
      w: largeurEtiquette(t, grande: grande, choisie: choisie) * kv,
      hh: ((grande ? 29.0 : 26.0) + (t.nouvelle ? 11 : 0)) * kv,
    );
  }

  /// Qui se place d'abord, et passe devant.
  static double _rangTable(TableCarte t) =>
      (t.importante ? 600 : 100) + t.priorite;

  static int _palier(double zoom) => (zoom * 4).floor();

  Iterable<_Agregat> _dansLeGroupe(int bande, GroupeEndroits g) =>
      g.membres.map((e) => _parCle[bande]![e.cle]!);

  double _coteDeLoin(int bande, GroupeEndroits g) {
    if (g.poids == 1) return tailleBulle(bande, 1);
    var faites = 0, nouvelles = 0;
    for (final a in _dansLeGroupe(bande, g)) {
      faites += a.faites;
      nouvelles += a.nouvelles;
    }
    return _coteBulle(bande, g.poids, nouvelles, faites);
  }

  /// Où va la carte quand on touche une bulle de loin : là où elle se
  /// défait, si elle en réunit plusieurs ; sinon dans la ville.
  double _ouvertureDeLoin(GroupeEndroits b, int bande, double zoom) {
    final dedans = bande == 1 ? zoomVille : zoomQuartier;
    if (b.membres.length < 2) return dedans;
    for (
      var palier = _palier(zoom) + 1;
      bandeDeZoom(palier / 4) == bande;
      palier++
    ) {
      final reste = _vueDeLoin(
        bande,
        palier,
      ).groupes.where((r) => r.lieu.cle == b.lieu.cle).firstOrNull;
      if (reste == null || reste.poids < b.poids) {
        return math.min(math.max(palier / 4 + 0.4, zoom + 1), dedans);
      }
    }
    return dedans;
  }

  List<RepereTables> _loin(
    VueTables vue,
    _Projection p,
    int bande,
    String? choisie,
    bool estomper,
  ) {
    final boites = [...vue.obstacles];
    final places =
        <({GroupeEndroits bulle, double x, double y, Boite boite})>[];
    final seules = <({TableCarte table, double x, double y})>[];
    final (:groupes, :etiquettes) = _vueDeLoin(bande, _palier(vue.zoom));
    for (final b in groupes) {
      final pos = p.ecranMerc(b.merc.x, b.merc.y);
      if (!_bulleVisible(pos.x, pos.y, vue)) continue;
      if (b.poids == 1) {
        seules.add((table: _tableSeule(bande, b), x: pos.x, y: pos.y));
        continue;
      }
      final boite = _boiteBulle(pos.x, pos.y, _coteDeLoin(bande, b) / 2 + 3);
      boites.add(boite);
      places.add((bulle: b, x: pos.x, y: pos.y, boite: boite));
    }
    final poses = _etiquettesDeLoin(vue, seules, etiquettes, boites, choisie);
    final attenuer = estomper && poses.any((e) => e.table.cle == choisie);
    final reperes = <RepereTables>[
      for (final e in poses)
        EtiquetteTable(
          table: e.table,
          sens: e.sens,
          dx: e.dx,
          grande: false,
          choisie: e.table.cle == choisie,
          attenuee: attenuer && e.table.cle != choisie,
          ordre: e.table.cle == choisie ? 1000 : _rangTable(e.table),
        ),
    ];
    for (final q in places) {
      final lieu = q.bulle.lieu;
      final dedans = _dansLeGroupe(bande, q.bulle).toList();
      // Son nom : dessous, sinon à côté, sinon au-dessus.
      final l = largeurNom(lieu.nom);
      const h = 15.0;
      final bb = q.boite;
      final candidats = [
        (q.x - l / 2, bb.b - 2),
        (bb.d - l, bb.b - 2),
        (bb.g, bb.b - 2),
        (bb.d + 1, q.y - h / 2),
        (bb.g - 1 - l, q.y - h / 2),
        (q.x - l / 2, bb.h - h + 2),
        (bb.d - l, bb.h - h + 2),
        (bb.g, bb.h - h + 2),
      ];
      final autres = [
        for (final b in boites)
          if (b != bb) b,
      ];
      (double, double)? nom;
      for (final (lx, ly) in candidats) {
        final b = (g: lx - 2, h: ly, d: lx + l + 2, b: ly + h);
        if (!_dans(b, vue.sure) || _touche(autres, b)) continue;
        nom = (lx, ly);
        boites.add(b);
        break;
      }
      reperes.add(
        BulleTables(
          id: 'f$bande:${lieu.cle}',
          latitude: lieu.latitude,
          longitude: lieu.longitude,
          tables: q.bulle.poids,
          faites: dedans.fold(0, (n, a) => n + a.faites),
          nouvelles: dedans.fold(0, (n, a) => n + a.nouvelles),
          bande: bande,
          cles: [
            for (final a in dedans)
              for (final i in a.indices) tables[i].cle,
          ],
          nom: nom == null ? null : lieu.nom,
          nomX: nom == null ? 0 : nom.$1 - q.x,
          nomY: nom == null ? 0 : nom.$2 - q.y,
          zoomOuverture: _ouvertureDeLoin(q.bulle, bande, vue.zoom),
          attenuee: attenuer,
        ),
      );
    }
    return reperes;
  }

  /// Les étiquettes des tables [seules] à l'écran, là où [prevues] les pose ;
  /// au bord, de l'autre côté de leur table, et sinon elles sortent. Leurs
  /// boîtes s'ajoutent à [boites].
  List<({TableCarte table, SensEtiquette sens, double dx})> _etiquettesDeLoin(
    VueTables vue,
    List<({TableCarte table, double x, double y})> seules,
    Map<String, _Pose> prevues,
    List<Boite> boites,
    String? choisie,
  ) {
    final rendu = <({TableCarte table, SensEtiquette sens, double dx})>[];
    void poser(
      TableCarte t,
      ({Boite boite, double dx, SensEtiquette sens}) pose,
    ) {
      boites.add(pose.boite);
      _sens[t.cle] = pose.sens;
      rendu.add((table: t, sens: pose.sens, dx: pose.dx));
    }

    for (final s in seules) {
      if (s.table.cle != choisie) continue;
      final (:w, :hh) = _mesure(s.table, choisie: true);
      poser(s.table, _placerChoisie(s.x, s.y, w, hh, vue.sure));
    }
    // Celles qui gardent leur place d'abord : les autres s'arrangent.
    final ailleurs =
        <(({TableCarte table, double x, double y}), Boite, _Pose)>[];
    for (final s in seules) {
      if (s.table.cle == choisie) continue;
      final (:w, :hh) = _mesure(s.table);
      final pose = prevues[s.table.cle]!;
      final boite = _boiteEtiquette(s.x, s.y, w, hh, pose.sens, pose.dx);
      if (_dans(boite, vue.sure) && !_touche(boites, boite)) {
        poser(s.table, (boite: boite, dx: pose.dx, sens: pose.sens));
      } else {
        ailleurs.add((s, boite, pose));
      }
    }
    for (final (s, boite, pose) in ailleurs) {
      final (:w, :hh) = _mesure(s.table);
      final autre = _placerEtiquette(
        s.x,
        s.y,
        w,
        hh,
        vue.sure,
        boites,
        (_) => 0,
        0,
        _sens[s.table.cle],
      );
      if (autre != null) {
        poser(s.table, autre);
      } else if (_dans(boite, vue.sure)) {
        // Le nom de la table choisie passe devant elle.
        poser(s.table, (boite: boite, dx: pose.dx, sens: pose.sens));
      }
    }
    return rendu;
  }

  // --- De près : une étiquette par table, ou une bulle -----------------------

  List<NoeudTables> _niveau(int n) => n >= 16
      ? _rue.noeuds(16)
      : n >= 14
      ? _rue.noeuds(n)
      : _quartier.noeuds(n);

  List<RepereTables> _pres(
    VueTables vue,
    _Projection p,
    String? choisie,
    bool estomper,
  ) {
    final z = vue.zoom;
    final grande = z >= zoomGrandesEtiquettes;
    final sure = vue.sure;
    final demande = (z + 0.15).floor().clamp(0, 16);
    var niveau = demande;
    // Là où c'est très dense, les bulles se regroupent un cran plus tôt :
    // au niveau Quartier, jamais plus d'une vingtaine de bulles.
    if (!grande) {
      int compter(int n) {
        var c = 0;
        for (final nd in _niveau(n)) {
          final e = p.ecranMerc(nd.x, nd.y);
          if (e.x >= sure.g &&
              e.x <= sure.d &&
              e.y >= sure.h &&
              e.y <= sure.b) {
            c++;
          }
        }
        return c;
      }

      var l = (_niveauRetenu != null && _niveauDemande == demande)
          ? _niveauRetenu!
          : demande;
      while (l > 10 && compter(l) > _bullesMax) {
        l--;
      }
      while (l < demande && compter(l + 1) <= _bullesMin) {
        l++;
      }
      _niveauRetenu = l;
      _niveauDemande = demande;
      niveau = l;
    }

    final elements = <_Element>[];
    final noeuds = _niveau(niveau);
    for (final nd in noeuds) {
      final e = p.ecranMerc(nd.x, nd.y);
      if (e.x < -90 ||
          e.y < -90 ||
          e.x > vue.largeur + 90 ||
          e.y > vue.hauteur + 90) {
        continue;
      }
      elements.add(_Element(nd.tables, e.x, e.y, noeud: nd.groupe ? nd : null));
    }

    // Les bulles d'abord : elles ne bougent pas, une étiquette peut passer
    // de l'autre côté de sa table.
    double rang(_Element el) {
      if (el.groupe) return 800 + math.min(el.indices.length, 999) / 1000;
      final t = tables[el.indices.single];
      return t.cle == choisie ? 1000 : _rangTable(t);
    }

    elements.sort((a, b) => rang(b).compareTo(rang(a)));

    /// Sa place entre [occupees], sans regarder ce qu'elle cache.
    ({Boite boite, double dx, SensEtiquette sens})? placeEntre(
      _Element el,
      List<Boite> occupees,
    ) {
      final t = tables[el.indices.single];
      final (:w, :hh) = _mesure(t, grande: grande);
      return _placerEtiquette(
        el.x,
        el.y,
        w,
        hh,
        sure,
        occupees,
        (_) => 0,
        0,
        _sens[t.cle],
      );
    }

    // Une table que le bord, à lui seul, prive de son étiquette est en
    // train de sortir : elle s'en va, sans se changer un instant en bulle.
    bool encoreLa(_Element el) => placeEntre(el, const []) != null;

    _Resultat placerTout(List<_Element> travail) {
      final sol = [...vue.obstacles];
      final verres = <_Verre>[];
      final etiquettes = <_Etiquette>[];
      final attente = <_Attente>[];
      final ancres = <({double x, double y, int k, bool importante})>[];
      for (final (k, el) in travail.indexed) {
        if (!el.groupe) {
          ancres.add((
            x: el.x,
            y: el.y,
            k: k,
            importante: tables[el.indices.single].importante,
          ));
        }
      }
      for (final (k, el) in travail.indexed) {
        if (el.groupe) {
          final cote = _coteBulle(
            3,
            el.indices.length,
            el.nouvelles(tables),
            el.faites(tables),
          );
          if (!_bulleVisible(el.x, el.y, vue)) continue;
          final r = cote / 2 + 4;
          final b = _boiteBulle(el.x, el.y, r);
          // Une bulle est à sa place ou n'est pas : sans place, elle
          // rejoint sa voisine (fusionner).
          if (_touche(sol, b)) {
            attente.add(_Attente(el, boite: b));
            continue;
          }
          sol.add(b);
          verres.add(_Verre(el, b));
          continue;
        }
        final t = tables[el.indices.single];
        final estChoisie = t.cle == choisie;
        final (:w, :hh) = _mesure(t, grande: grande, choisie: estChoisie);
        if (estChoisie) {
          final q = _placerChoisie(el.x, el.y, w, hh, sure);
          _sens[t.cle] = q.sens;
          sol.add(q.boite);
          etiquettes.add(
            _Etiquette(
              el,
              t,
              q.sens,
              q.dx,
              q.boite,
              garde: true,
              importante: true,
            ),
          );
          continue;
        }
        final importante = t.importante;
        final pl = _placerEtiquette(
          el.x,
          el.y,
          w,
          hh,
          sure,
          sol,
          (b) {
            var c = 0;
            for (final a in ancres) {
              if (a.k == k) continue;
              if (a.x > b.g - 5 &&
                  a.x < b.d + 5 &&
                  a.y > b.h - 5 &&
                  a.y < b.b + 5) {
                c += a.importante ? 99 : 1;
              }
            }
            return c;
          },
          importante ? _budgetImportante : _budget + (grande ? 1 : 0),
          _sens[t.cle],
        );
        if (pl != null) {
          sol.add(pl.boite);
          etiquettes.add(
            _Etiquette(el, t, pl.sens, pl.dx, pl.boite, importante: importante),
          );
          continue;
        }
        attente.add(_Attente(el));
      }
      return _Resultat(sol, verres, etiquettes, attente);
    }

    // Une table dont la note n'a pas la place rejoint la bulle la plus
    // proche, ou forme une bulle avec sa voisine, ou avec l'étiquette
    // ordinaire la plus proche ([toutes] : même une importante).
    List<_Element>? fusionner(
      _Resultat res,
      List<_Element> travail,
      double f, {
      bool toutes = false,
    }) {
      final enAttente = [
        for (final o in res.attente)
          if (o.boite != null || encoreLa(o.el)) o,
      ];
      if (enAttente.isEmpty) return null;
      final utilises = <_Element>{};
      final retires = <_Element>{};
      final joints = <_Element, List<_Element>>{};
      final ajouts = <List<_Element>>[];
      for (final o in enAttente) {
        if (utilises.contains(o.el)) continue;
        final verre = o.boite;
        _Verre? meilleur;
        var bd = double.infinity;
        for (final g in res.verres) {
          final d = _distance(g.el.x, g.el.y, o.el.x, o.el.y);
          final assez = verre == null
              ? d < tailleBulle(3, g.el.indices.length) / 2 + 22 * f
              : _touche([g.boite], verre);
          if (assez && d < bd) {
            bd = d;
            meilleur = g;
          }
        }
        if (meilleur != null) {
          (joints[meilleur.el] ??= []).add(o.el);
          utilises.add(o.el);
          continue;
        }
        // Une bulle qui ne gêne qu'une étiquette choisie reste à sa place.
        if (verre != null) continue;
        _Attente? voisin;
        bd = double.infinity;
        for (final q in enAttente) {
          if (identical(q, o) || q.boite != null) continue;
          if (utilises.contains(q.el)) continue;
          final d = _distance(q.el.x, q.el.y, o.el.x, o.el.y);
          if (d < 34 * f && d < bd) {
            bd = d;
            voisin = q;
          }
        }
        if (voisin != null) {
          ajouts.add([o.el, voisin.el]);
          utilises
            ..add(o.el)
            ..add(voisin.el);
          continue;
        }
        _Etiquette? proche;
        bd = double.infinity;
        for (final l in res.etiquettes) {
          if (l.garde || retires.contains(l.el)) continue;
          if (l.importante && !toutes) continue;
          final d = _distance(l.el.x, l.el.y, o.el.x, o.el.y);
          if (d < 30 * f && d < bd) {
            bd = d;
            proche = l;
          }
        }
        if (proche != null) {
          ajouts.add([o.el, proche.el]);
          retires.add(proche.el);
          utilises.add(o.el);
        }
      }
      if (utilises.isEmpty) return null;
      final sortie = <_Element>[
        for (final el in travail)
          if (!utilises.contains(el) && !retires.contains(el))
            joints.containsKey(el) ? _Element.fusion([el, ...joints[el]!]) : el,
        for (final a in ajouts) _Element.fusion(a),
      ]..sort((a, b) => rang(b).compareTo(rang(a)));
      return sortie;
    }

    // On réunit tout près d'abord, puis un peu plus loin s'il le faut.
    var travail = elements;
    var res = placerTout(travail);
    var portee = 1.0;
    for (var passe = 0; passe < 10 && res.attente.isNotEmpty; passe++) {
      var nouveau = fusionner(res, travail, portee);
      if (nouveau == null && portee == 1) {
        nouveau = fusionner(res, travail, portee = 2.6);
      }
      nouveau ??= fusionner(res, travail, portee, toutes: true);
      if (nouveau == null) break;
      travail = nouveau;
      res = placerTout(travail);
    }

    // Sans voisine à rejoindre, une table garde sa note : là où elle gêne
    // le moins, sinon derrière l'étiquette de la table choisie.
    for (final o in res.attente) {
      if (o.boite != null) continue;
      final pose = placeEntre(o.el, res.sol) ?? placeEntre(o.el, const []);
      if (pose == null) continue;
      res.sol.add(pose.boite);
      res.etiquettes.add(
        _Etiquette(
          o.el,
          tables[o.el.indices.single],
          pose.sens,
          pose.dx,
          pose.boite,
        ),
      );
    }

    final attenuer = estomper && choisie != null;
    final reperes = <RepereTables>[];
    final verres = [
      ...res.verres,
      for (final o in res.attente)
        if (o.boite case final b?) _Verre(o.el, b),
    ];
    for (final g in verres) {
      final el = g.el;
      final ancre = el.ancre(_merc);
      final pos = depuisMercator(ancre.x, ancre.y);
      reperes.add(
        BulleTables(
          id: 'g:${el.cle(tables)}',
          latitude: pos.latitude,
          longitude: pos.longitude,
          tables: el.indices.length,
          faites: el.faites(tables),
          nouvelles: el.nouvelles(tables),
          bande: 3,
          cles: [for (final i in el.indices) tables[i].cle],
          zoomOuverture: _ouverture(el, z),
          attenuee: attenuer,
        ),
      );
    }
    for (final l in res.etiquettes) {
      reperes.add(
        EtiquetteTable(
          table: l.table,
          sens: l.sens,
          dx: l.dx,
          grande: grande,
          choisie: l.garde,
          attenuee: attenuer && !l.garde,
          ordre: l.garde ? 1000 : rang(l.el),
        ),
      );
      _sens[l.table.cle] = l.sens;
    }
    return reperes;
  }

  /// Le zoom où une bulle s'ouvre : le premier niveau où ses tables ne
  /// sont plus ensemble ; `null` si elles le restent jusqu'au bout (la
  /// même adresse).
  double? _ouverture(_Element el, double z) {
    final premiere = el.indices.first;
    final debut = math.max(z.floor() + 1, 0);
    for (var n = debut; n <= 16; n++) {
      for (final nd in _niveau(n)) {
        if (!nd.tables.contains(premiere)) continue;
        if (nd.tables.length < el.indices.length ||
            !el.indices.every(nd.tables.contains)) {
          return (math.min(n.toDouble(), 14.2) + 0.2).clamp(z + 0.8, 16.5);
        }
        break;
      }
    }
    // Ensemble jusqu'au bout : la carte s'approche encore, si elle peut.
    return z < 16 ? math.min(z + 1.4, 16.5) : null;
  }
}

// --- Les pièces du placement -------------------------------------------------

/// Les tables d'un endroit, vues de loin : une ville, ou un quartier de
/// [ville].
class _Agregat {
  _Agregat(this.cle, this.nom, [this.ville]);

  final String cle;
  final String nom;
  final _Agregat? ville;
  final List<int> indices = [];
  final Map<String?, int> _pays = {};
  final Map<GrandeVille?, int> _grandes = {};
  double _la = 0;
  double _lo = 0;
  int faites = 0;
  int nouvelles = 0;

  void ajouter(int i, TableCarte t) {
    indices.add(i);
    _la += t.latitude;
    _lo += t.longitude;
    _pays[t.pays] = (_pays[t.pays] ?? 0) + 1;
    _grandes[t.grandeVille] = (_grandes[t.grandeVille] ?? 0) + 1;
    if (t.faite) faites++;
    if (t.nouvelle && !t.faite) nouvelles++;
  }

  /// Une fois toutes ses tables là : au milieu d'elles, dans le pays et la
  /// grande ville de la plupart (ceux de sa ville, pour un quartier).
  late final EndroitCarte endroit = EndroitCarte(
    cle: cle,
    nom: nom,
    latitude: _la / indices.length,
    longitude: _lo / indices.length,
    poids: indices.length,
    ville: ville?.endroit,
    pays: ville == null ? _plupart(_pays) : ville!.endroit.pays,
    grandeVille: ville == null
        ? _plupart(_grandes)
        : ville!.endroit.grandeVille,
  );

  static T _plupart<T>(Map<T, int> combien) =>
      combien.entries.reduce((a, b) => b.value > a.value ? b : a).key;
}

/// De loin : les groupes à montrer, et où va l'étiquette de chaque table
/// seule (par sa clé).
typedef _VueDeLoin = ({
  List<GroupeEndroits> groupes,
  Map<String, _Pose> etiquettes,
});

/// De quel côté de sa table, et de combien elle glisse au-dessus.
typedef _Pose = ({SensEtiquette sens, double dx});

Boite _boiteBulle(double x, double y, double r) =>
    (g: x - r, h: y - r, d: x + r, b: y + r);

/// Une bulle et sa pastille de nouveautés : la place qu'elles prennent.
double _coteBulle(int bande, int n, int nouvelles, int faites) =>
    tailleBulle(bande, n) + (nouvelles > 0 && faites < n ? 16 : 0);

/// Une table seule ou un groupe, à l'écran.
class _Element {
  _Element(this.indices, this.x, this.y, {this.noeud});

  /// Des éléments réunis en une bulle (au poids de leurs tables).
  factory _Element.fusion(List<_Element> elements) {
    var x = 0.0, y = 0.0, n = 0;
    final indices = <int>[];
    for (final el in elements) {
      final c = el.indices.length;
      x += el.x * c;
      y += el.y * c;
      n += c;
      indices.addAll(el.indices);
    }
    indices.sort();
    return _Element(indices, x / n, y / n);
  }

  final List<int> indices;
  final double x;
  final double y;
  final NoeudTables? noeud;

  bool get groupe => indices.length > 1;

  String cle(List<TableCarte> tables) =>
      indices.map((i) => tables[i].cle).join(',').hashCode.toRadixString(36);

  int faites(List<TableCarte> tables) =>
      indices.where((i) => tables[i].faite).length;
  int nouvelles(List<TableCarte> tables) =>
      indices.where((i) => tables[i].nouvelle && !tables[i].faite).length;

  /// Le milieu de ses tables (Web Mercator).
  ({double x, double y}) ancre(List<({double x, double y})> merc) {
    if (noeud case final nd?) return (x: nd.x, y: nd.y);
    var sx = 0.0, sy = 0.0;
    for (final i in indices) {
      sx += merc[i].x;
      sy += merc[i].y;
    }
    return (x: sx / indices.length, y: sy / indices.length);
  }
}

class _Verre {
  _Verre(this.el, this.boite);
  final _Element el;
  final Boite boite;
}

class _Etiquette {
  _Etiquette(
    this.el,
    this.table,
    this.sens,
    this.dx,
    this.boite, {
    this.garde = false,
    this.importante = false,
  });
  final _Element el;
  final TableCarte table;
  final SensEtiquette sens;
  final double dx;
  final Boite boite;

  /// La table choisie : elle garde sa place quoi qu'il arrive.
  final bool garde;
  final bool importante;
}

/// Ce qui n'a pas eu la place : une étiquette, ou une bulle ([boite]).
class _Attente {
  _Attente(this.el, {this.boite});
  final _Element el;
  final Boite? boite;
}

class _Resultat {
  _Resultat(this.sol, this.verres, this.etiquettes, this.attente);
  final List<Boite> sol;
  final List<_Verre> verres;
  final List<_Etiquette> etiquettes;
  final List<_Attente> attente;
}

/// D'abord au-dessus de sa pointe, sinon en dessous (la pointe montre
/// toujours l'adresse) ; l'étiquette glisse au-dessus de sa pointe pour
/// rester entière ; à défaut, à droite ou à gauche de sa table. Parmi les
/// places libres, celle qui cache le moins d'autres tables ; [avant] (le
/// côté de la fois d'avant) est préféré, pour ne pas hésiter.
({Boite boite, double dx, SensEtiquette sens})? _placerEtiquette(
  double x,
  double y,
  double w,
  double hh,
  Boite sure,
  List<Boite> occupees,
  int Function(Boite) cout,
  int budget,
  SensEtiquette? avant,
) {
  final m = math.max(0.0, w / 2 - 16);
  final plancher = avant != null ? -0.25 : 0.0;
  ({Boite boite, double dx, SensEtiquette sens, double c})? meilleur;
  bool envisager(Boite b, SensEtiquette sens, double d, double extra) {
    if (!_dans(b, sure)) return false;
    if (_touche(occupees, b)) return false;
    final cv = cout(b);
    if (cv > budget) return false;
    final c = cv + extra + (sens == avant ? -0.25 : 0);
    if (meilleur == null || c < meilleur!.c) {
      meilleur = (boite: b, dx: d, sens: sens, c: c);
    }
    return meilleur!.c <= plancher;
  }

  ({Boite boite, double dx, SensEtiquette sens})? rendu() => meilleur == null
      ? null
      : (boite: meilleur!.boite, dx: meilleur!.dx, sens: meilleur!.sens);

  for (final bas in const [false, true]) {
    final sens = bas ? SensEtiquette.bas : SensEtiquette.haut;
    final base = _boiteEtiquette(x, y, w, hh, sens);
    if (base.h < sure.h || base.b > sure.b) continue;
    final candidats = <double>[
      0,
      if (base.g < sure.g) sure.g - base.g,
      if (base.d > sure.d) sure.d - base.d,
      m * 0.5,
      -m * 0.5,
      m,
      -m,
    ];
    for (final d in candidats) {
      if (d.abs() > m + 0.01) continue;
      if (envisager(
        (g: base.g + d, h: base.h, d: base.d + d, b: base.b),
        sens,
        d,
        (bas ? 0.6 : 0) + d.abs() / (m + 1) * 0.3,
      )) {
        return rendu();
      }
    }
  }
  // À droite ou à gauche de sa table, la pointe tournée vers elle (surtout
  // utile au bord de l'écran).
  for (final (sens, extra) in const [
    (SensEtiquette.droite, 0.9),
    (SensEtiquette.gauche, 0.95),
  ]) {
    if (envisager(_boiteEtiquette(x, y, w, hh, sens), sens, 0, extra)) break;
  }
  return rendu();
}

/// La place que prend une étiquette (sa pointe comprise) d'un côté de sa
/// table, glissée de [dx].
Boite _boiteEtiquette(
  double x,
  double y,
  double w,
  double hh,
  SensEtiquette sens, [
  double dx = 0,
]) {
  final g = x - w / 2 - 3 + dx, d = x + w / 2 + 3 + dx, hy = hh / 2 + 2;
  return switch (sens) {
    SensEtiquette.haut => (g: g, h: y - hh - 10, d: d, b: y + 1),
    SensEtiquette.bas => (g: g, h: y - 1, d: d, b: y + hh + 10),
    SensEtiquette.droite => (g: x - 1, h: y - hy, d: x + w + 8, b: y + hy),
    SensEtiquette.gauche => (g: x - w - 8, h: y - hy, d: x + 1, b: y + hy),
  };
}

/// La table choisie : sa note s'ouvre au-dessus, sinon en dessous, sinon à
/// côté ; jamais coupée par le bord.
({Boite boite, double dx, SensEtiquette sens}) _placerChoisie(
  double x,
  double y,
  double w,
  double hh,
  Boite sure,
) {
  final m = math.max(0.0, w / 2 - 16);
  final l = x - w / 2 - 3, r = x + w / 2 + 3, hy = hh / 2 + 3;
  var sens = SensEtiquette.haut;
  var d = 0.0;
  if (l < sure.g) {
    d = sure.g - l;
  } else if (r > sure.d) {
    d = sure.d - r;
  }
  if (d.abs() > m) {
    sens = d > 0 ? SensEtiquette.droite : SensEtiquette.gauche;
    d = 0;
  } else if (y - hh - 13 < sure.h) {
    sens = SensEtiquette.bas;
  }
  final Boite boite = switch (sens) {
    SensEtiquette.haut => (g: l + d, h: y - hh - 13, d: r + d, b: y + 1),
    SensEtiquette.bas => (g: l + d, h: y - 1, d: r + d, b: y + hh + 13),
    SensEtiquette.droite => (g: x - 1, h: y - hy, d: x + w + 9, b: y + hy),
    SensEtiquette.gauche => (g: x - w - 9, h: y - hy, d: x + 1, b: y + hy),
  };
  return (boite: boite, dx: d, sens: sens);
}

bool _touche(List<Boite> boites, Boite b) {
  for (final q in boites) {
    if (b.g < q.d && b.d > q.g && b.h < q.b && b.b > q.h) return true;
  }
  return false;
}

bool _dans(Boite b, Boite sure) =>
    b.g >= sure.g && b.d <= sure.d && b.h >= sure.h && b.b <= sure.b;

double _distance(double ax, double ay, double bx, double by) {
  final dx = ax - bx, dy = ay - by;
  return math.sqrt(dx * dx + dy * dy);
}

/// Une bulle est à l'écran tant que son milieu n'est ni sous la recherche
/// ni sous la liste ; sur les côtés, elle sort avec la carte.
bool _bulleVisible(double x, double y, VueTables vue) =>
    x > -22 && x < vue.largeur + 22 && y >= vue.sure.h && y <= vue.sure.b;

/// Web Mercator à l'échelle de Mapbox (512 points le monde au zoom 0).
class _Projection {
  _Projection(VueTables v)
    : _monde = 512 * math.pow(2, v.zoom).toDouble(),
      _centre = mercator(v.latitude, v.longitude),
      _cx = v.margeGauche + (v.largeur - v.margeGauche - v.margeDroite) / 2,
      _cy = v.margeHaut + (v.hauteur - v.margeHaut - v.margeBas) / 2;

  final double _monde;
  final ({double x, double y}) _centre;
  final double _cx;
  final double _cy;

  ({double x, double y}) ecranMerc(double mx, double my) {
    var dx = mx - _centre.x;
    // Le plus court chemin autour du monde.
    if (dx > 0.5) dx -= 1;
    if (dx < -0.5) dx += 1;
    return (x: _cx + dx * _monde, y: _cy + (my - _centre.y) * _monde);
  }

  ({double x, double y}) ecran(double latitude, double longitude) {
    final m = mercator(latitude, longitude);
    return ecranMerc(m.x, m.y);
  }

  bool dans(double latitude, double longitude, Boite sure, double marge) {
    final e = ecran(latitude, longitude);
    return e.x >= sure.g - marge &&
        e.x <= sure.d + marge &&
        e.y >= sure.h - marge &&
        e.y <= sure.b + marge;
  }
}

/// Le centre de [points] (mes tables) : où regarder le monde. Au milieu
/// de l'Europe quand il n'y en a aucune.
({double latitude, double longitude}) centreDesTables(
  List<({double latitude, double longitude})> points,
) {
  if (points.isEmpty) return (latitude: 47.0, longitude: 8.0);
  var la = 0.0, lo = 0.0;
  for (final p in points) {
    la += p.latitude;
    lo += p.longitude;
  }
  return (
    latitude: (la / points.length).clamp(-45.0, 60.0),
    longitude: lo / points.length,
  );
}
