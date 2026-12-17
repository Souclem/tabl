import 'dart:math' as math;

import 'noms_villes.dart';
import 'pays_du_monde.dart';
import 'regroupement_tables.dart';

/// Une grande ville du monde : son nom en français et son centre. Ses
/// communes sont autour (Ixelles, Anderlecht : Bruxelles).
typedef GrandeVille = ({String nom, double latitude, double longitude});

/// Un endroit de la carte vue de loin : une ville, ou un quartier de
/// [ville]. [poids] : ses tables (ou mes repas).
class EndroitCarte {
  EndroitCarte({
    required this.cle,
    required this.nom,
    required this.latitude,
    required this.longitude,
    required this.poids,
    this.grandeVille,
    this.pays,
    this._ville,
  });

  final String cle;
  final String nom;
  final double latitude;
  final double longitude;
  final int poids;

  /// La grande ville dont elle fait partie, si elle en a une.
  final GrandeVille? grandeVille;
  final String? pays;

  final EndroitCarte? _ville;

  /// La ville de ce quartier ; une ville, elle-même.
  EndroitCarte get ville => _ville ?? this;

  late final ({double x, double y}) merc = mercator(latitude, longitude);
}

/// La clé de la ville [nom] dans [villes] : celle où [ici] est vrai, sinon
/// une nouvelle. Deux villes du même nom, loin l'une de l'autre
/// ([memeVille]), en sont deux : Saint-Nicolas, près de Liège et en Flandre.
String cleDeVille<V>(String nom, Map<String, V> villes, bool Function(V) ici) {
  for (var n = 0; ; n++) {
    final cle = n == 0 ? nom : '$nom#$n';
    final ville = villes[cle];
    if (ville == null || ici(ville)) return cle;
  }
}

/// À moins d'une trentaine de kilomètres.
bool memeVille(double la1, double lo1, double la2, double lo2) =>
    (la1 - la2).abs() < 0.25 && (lo1 - lo2).abs() < 0.4;

/// Où se pose un groupe, et le nom qu'il porte (dans la langue de l'app).
typedef LieuNomme = ({
  String cle,
  String nom,
  double latitude,
  double longitude,
});

/// Des endroits trop proches pour avoir chacun leur repère : ils n'en font
/// qu'un, à [lieu].
class GroupeEndroits {
  GroupeEndroits._(EndroitCarte seul)
    : membres = [seul],
      poids = seul.poids,
      lieu = _lieuDe(seul),
      _merc = seul.merc;

  final List<EndroitCarte> membres;
  int poids;
  LieuNomme lieu;
  ({double x, double y}) _merc;

  ({double x, double y}) get merc => _merc;

  void _absorber(GroupeEndroits b) {
    membres.addAll(b.membres);
    poids += b.poids;
  }

  void _nommer(_Totaux totaux) {
    if (membres.length < 2) return;
    lieu = totaux.nommer(membres);
    _merc = mercator(lieu.latitude, lieu.longitude);
  }

  /// Le plus grand d'abord ; à égalité, toujours le même.
  static int _parPoids(GroupeEndroits a, GroupeEndroits b) {
    final n = b.poids.compareTo(a.poids);
    return n != 0 ? n : a.lieu.cle.compareTo(b.lieu.cle);
  }
}

/// Les groupes à montrer, du plus grand au plus petit, quand le monde fait
/// [monde] points de large. Deux groupes qui se toucheraient ([taille],
/// plus [ecart] entre eux) n'en font qu'un : un endroit ne se pousse jamais
/// à côté de sa vraie place. [sansPlace] : parmi eux, ceux dont le repère
/// n'a pas la place ; chacun rejoint son voisin le plus proche.
///
/// Un groupe porte le nom du plus petit endroit qui dit vrai de tout ce
/// qu'il réunit : le quartier, sinon la ville, sinon la grande ville
/// (« Bruxelles », pas « Anderlecht », quand mes tables y sont un peu
/// partout), sinon le pays.
List<GroupeEndroits> reunirDeLoin(
  Iterable<EndroitCarte> endroits, {
  required double monde,
  required double Function(GroupeEndroits) taille,
  double ecart = 0,
  List<GroupeEndroits> Function(List<GroupeEndroits>)? sansPlace,
}) {
  final totaux = _Totaux(endroits);
  var reste = [for (final e in endroits) GroupeEndroits._(e)]
    ..sort(GroupeEndroits._parPoids);
  double distance(GroupeEndroits a, GroupeEndroits b) {
    final dx = a.merc.x - b.merc.x, dy = a.merc.y - b.merc.y;
    return math.sqrt(dx * dx + dy * dy) * monde;
  }

  while (true) {
    final tailles = {for (final g in reste) g: taille(g)};
    final gardes = <GroupeEndroits>[];
    for (final b in reste) {
      GroupeEndroits? voisin;
      var pres = double.infinity;
      for (final g in gardes) {
        final d = distance(b, g);
        if (d < (tailles[b]! + tailles[g]!) / 2 + ecart && d < pres) {
          (voisin, pres) = (g, d);
        }
      }
      if (voisin == null) {
        gardes.add(b);
      } else {
        voisin._absorber(b);
        tailles[voisin] = taille(voisin);
      }
    }
    // Un groupe qui en a pris un autre a pu grandir, ou changer de nom et
    // de place : on regarde encore.
    if (gardes.length == reste.length) {
      final rejoints = <GroupeEndroits>{};
      for (final b in sansPlace?.call(gardes) ?? const <GroupeEndroits>[]) {
        // Deux qui se gênaient : une fois réunis, l'autre a sa place.
        if (gardes.length < 2 || rejoints.contains(b)) continue;
        gardes.remove(b);
        final voisin = gardes.reduce(
          (a, g) => distance(b, g) < distance(b, a) ? g : a,
        );
        rejoints.add(voisin.._absorber(b));
      }
      if (gardes.length == reste.length) return gardes;
    }
    for (final g in gardes) {
      g._nommer(totaux);
    }
    reste = gardes..sort(GroupeEndroits._parPoids);
  }
}

/// « Presque tout » : le nom d'une seule commune suffit.
const _presqueTout = 0.9;

/// En dessous, aucune ville ne domine : le nom du pays, s'il est là en
/// entier.
const _domine = 0.7;

/// Tout ce qu'il y a dans chaque ville, chaque grande ville et chaque
/// pays : un groupe n'en prend le nom que s'il en réunit l'essentiel
/// (Ixelles et Etterbeek, à côté de Bruxelles, restent « Ixelles »).
class _Totaux {
  _Totaux(Iterable<EndroitCarte> endroits) {
    for (final e in endroits) {
      _ajouter(_villes, e.ville.cle, e.poids);
      _ajouter(_grandes, _cleGrande(e), e.poids);
      _ajouter(_pays, e.pays, e.poids);
      _nommees.putIfAbsent((_cleGrande(e), e.ville.nom), () => e.ville);
    }
  }

  final Map<String?, int> _villes = {};
  final Map<String?, int> _grandes = {};
  final Map<String?, int> _pays = {};

  /// La ville qui porte le nom de sa grande ville, où j'ai des tables :
  /// « Bruxelles » se pose au milieu des siennes.
  final Map<(String, String), EndroitCarte> _nommees = {};

  static void _ajouter(Map<String?, int> totaux, String? cle, int poids) =>
      totaux[cle] = (totaux[cle] ?? 0) + poids;

  /// Sans grande ville autour, une ville est la sienne.
  static String _cleGrande(EndroitCarte e) => switch (e.grandeVille) {
    final g? => '+${g.nom} ${g.latitude} ${g.longitude}',
    null => e.ville.cle,
  };

  LieuNomme nommer(List<EndroitCarte> membres) {
    final tout = _somme(membres);
    final (grande, nGrande) = _premier(membres, _cleGrande);
    if (nGrande < _domine * tout) {
      final (pays, nPays) = _premier(membres, (e) => e.pays);
      if (pays != null &&
          nPays >= _presqueTout * tout &&
          nPays >= _presqueTout * _pays[pays]!) {
        return _lieuDuPays(pays, [
          for (final e in membres)
            if (e.pays == pays) e,
        ]);
      }
    }
    final deLaGrande = [
      for (final e in membres)
        if (_cleGrande(e) == grande) e,
    ];
    final (ville, nVille) = _premier(deLaGrande, (e) => e.ville.cle);
    final g = deLaGrande.first.grandeVille;
    if (g != null &&
        nVille < _presqueTout * nGrande &&
        2 * nGrande > _grandes[grande]!) {
      return switch (_nommees[(grande!, g.nom)]) {
        final ici? => _lieuDe(ici),
        null => (
          cle: grande,
          nom: nomVilleLisible(g.nom),
          latitude: g.latitude,
          longitude: g.longitude,
        ),
      };
    }
    final deLaVille = [
      for (final e in deLaGrande)
        if (e.ville.cle == ville) e,
    ];
    final quartier = deLaVille.reduce((a, b) => b.poids > a.poids ? b : a);
    return quartier.poids < _presqueTout * nVille &&
            2 * nVille > _villes[ville]!
        ? _lieuDe(quartier.ville)
        : _lieuDe(quartier);
  }

  /// Un pays se pose sur la ville la plus proche du milieu de ses tables :
  /// jamais en mer, entre deux îles.
  static LieuNomme _lieuDuPays(String pays, List<EndroitCarte> villes) {
    final tout = _somme(villes);
    var x = 0.0, y = 0.0;
    for (final v in villes) {
      x += v.merc.x * v.poids / tout;
      y += v.merc.y * v.poids / tout;
    }
    double loin(EndroitCarte v) =>
        (v.merc.x - x) * (v.merc.x - x) + (v.merc.y - y) * (v.merc.y - y);
    final milieu = villes.reduce((a, b) => loin(b) < loin(a) ? b : a);
    return (
      cle: '=$pays',
      nom: nomDuPays(pays),
      latitude: milieu.latitude,
      longitude: milieu.longitude,
    );
  }

  static int _somme(Iterable<EndroitCarte> endroits) =>
      endroits.fold(0, (n, e) => n + e.poids);

  /// Ce qui revient le plus ; à égalité, le premier venu (les membres
  /// arrivent du plus grand au plus petit).
  static (String?, int) _premier(
    List<EndroitCarte> endroits,
    String? Function(EndroitCarte) cle,
  ) {
    final totaux = <String?, int>{};
    for (final e in endroits) {
      _ajouter(totaux, cle(e), e.poids);
    }
    final premier = totaux.entries.reduce((a, b) => b.value > a.value ? b : a);
    return (premier.key, premier.value);
  }
}

LieuNomme _lieuDe(EndroitCarte e) => (
  cle: e.cle,
  nom: nomVilleLisible(e.nom),
  latitude: e.latitude,
  longitude: e.longitude,
);
