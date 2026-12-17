import 'dart:math' as math;

import '../restaurants/categories_lieu.dart';
import '../restaurants/distance.dart';
import '../souvenirs/emotion.dart';
import '../souvenirs/note_moment.dart';
import 'lieu_carte.dart';
import '../../l10n/textes.dart';
import 'presentation_filtres.dart' show libelleReseauEtendu;

import '../recherche_texte.dart';
import 'noms_villes.dart';

/// Ce que vaut chaque ressenti sur 5 : la note d'un moment
/// ([noteDuMoment] : 😞 1, 😕 2, 🙂 3, 😍 4, 🤩 5), pour que la note
/// d'un restaurant soit la moyenne de celles de ses publications.
/// Calculé ici, jamais en base : c'est une règle de lecture, pas une
/// donnée.
final Map<String, double> valeurRessentis = {
  for (final e in Emotion.values) e.emoji: noteDuMoment(e)!.toDouble(),
};

/// La moyenne des ressentis sur 5, `null` sans aucun ressenti reconnu.
double? noteSurCinq(Iterable<String> ressentis) {
  final valeurs = [for (final r in ressentis) ?valeurRessentis[r]];
  if (valeurs.isEmpty) return null;
  return valeurs.reduce((a, b) => a + b) / valeurs.length;
}

/// La note d'un lieu, la même partout (carte, liste, tri), et comme sur sa
/// fiche : « Note 2026 », la moyenne des ressentis de l'année ; aucun cette
/// année (ou des dates inconnues) : « Note », toutes années. `null` : pas de
/// note.
({double note, String titre})? noteLieu(
  LieuCarte lieu, {
  DateTime? maintenant,
}) => noteDesRessentis(
  lieu.ressentis,
  lieu.datesRessentis,
  maintenant: maintenant,
);

/// La même règle, sur des ressentis et le jour de chacun.
({double note, String titre})? noteDesRessentis(
  List<String> ressentis,
  List<DateTime?> dates, {
  DateTime? maintenant,
}) {
  final annee = (maintenant ?? DateTime.now()).year;
  final deLAnnee = noteSurCinq([
    for (final (i, ressenti) in ressentis.indexed)
      if (dates.elementAtOrNull(i)?.year == annee) ressenti,
  ]);
  if (deLAnnee != null) return (note: deLAnnee, titre: tr.noteYear(annee));
  final toutes = noteSurCinq(ressentis);
  return toutes == null ? null : (note: toutes, titre: tr.note);
}

/// "4,6".
String noteLisible(double note) => nombreDecimal(note, 1);

/// "aujourd'hui", "hier", "il y a 3 jours", "il y a 2 semaines", "il y
/// a 4 mois", "il y a 2 ans".
String ilYA(DateTime date, DateTime maintenant) {
  final jour = DateTime(date.year, date.month, date.day);
  final aujourdhui = DateTime(
    maintenant.year,
    maintenant.month,
    maintenant.day,
  );
  final jours = aujourdhui.difference(jour).inDays;
  if (jours <= 0) return tr.aujourdHuiVariante;
  if (jours == 1) return tr.hierMinuscule;
  if (jours < 14) return tr.ilYAJoursJours(jours);
  if (jours < 60) return tr.ilYAValeurSemaines(jours ~/ 7);
  if (jours < 365) return tr.ilYAValeurMois(jours ~/ 30);
  final ans = jours ~/ 365;
  return ans == 1 ? tr.ilYAUnAn : tr.ilYAAnsAns(ans);
}

/// « Vous y êtes allé une fois », « Vous y êtes allé 3 fois ».
String foisOuVousEtesAlle(int fois) =>
    fois <= 1 ? tr.vousYEtesAlleUne : tr.vousYEtesAlleFois(fois);

/// À côté des visages : « 12 proches » ; du réseau étendu, des comptes qui
/// ne se montrent pas forcément : « 3 personnes ». Aucun proche : ce qui
/// vaut à l'adresse d'être là.
String quiYEstAlle(LieuCarte lieu) {
  if (lieu.duReseauEtendu) {
    return lieu.etendus == 1
        ? tr.n1Personne
        : tr.nombreMembresActifsPersonnes(lieu.etendus);
  }
  final proches = math.max(lieu.amis, lieu.visages.length);
  if (proches > 0) {
    return proches == 1 ? tr.n1Proche : tr.prochesProches(proches);
  }
  return lieu.visiteParMoi ? tr.vousYEtesAlle : tr.dansVosEnvies;
}

/// Le code couleur des adresses de l'Explorer (2026-12-07) : qui y est
/// allé, et si mes abonnements l'ont très bien noté. « J'y suis allé »
/// n'est pas une couleur mais un anneau ([anneauMoi]), qui se combine
/// avec chacune : très bien noté par mes abonnements et où je suis allé
/// se voient ensemble.
enum TeinteLieu {
  /// Mes abonnements y sont allés.
  cercle,

  /// Mes abonnements l'ont très bien noté ([noteTresBienNote] et plus).
  tresBienNote,

  /// Moi seul (mes adresses, mes envies) : aucun de mes abonnements.
  vous,

  /// Seul le réseau étendu y est allé : plus petite, plus discrète.
  etendu,
}

/// À partir de cette note (sur 5), mes abonnements l'ont très bien noté.
const noteTresBienNote = 4.5;

TeinteLieu teinteLieu(LieuCarte lieu) {
  if (lieu.duReseauEtendu) return TeinteLieu.etendu;
  if (lieu.amis == 0) return TeinteLieu.vous;
  if ((noteLieu(lieu)?.note ?? 0) >= noteTresBienNote) {
    return TeinteLieu.tresBienNote;
  }
  return TeinteLieu.cercle;
}

/// J'y suis allé, là où d'autres sont allés aussi : un anneau autour de
/// sa couleur.
bool anneauMoi(LieuCarte lieu) =>
    lieu.visiteParMoi && teinteLieu(lieu) != TeinteLieu.vous;

/// Sous le nom de l'adresse en avant : « Italien · Carré · 150 m » ; du
/// réseau étendu : « Réseau étendu · Italien · 150 m ».
String sousLeNom(LieuCarte lieu, {double? metres}) => [
  if (lieu.duReseauEtendu) ...[
    libelleReseauEtendu,
    ?cuisineOuLieu(lieu),
  ] else if (cuisineEtQuartier(lieu) case final ou when ou.isNotEmpty)
    ou,
  ?distanceSurTuile(metres),
].join(' · ');

/// Le même, plus court, sur une tuile : « Italien · 150 m », « Réseau
/// étendu · 150 m ».
String sousLeNomDUneTuile(LieuCarte lieu, {double? metres}) => [
  if (lieu.duReseauEtendu) libelleReseauEtendu else ?cuisineOuLieu(lieu),
  ?distanceSurTuile(metres),
].join(' · ');

/// La cuisine d'une adresse ("Japonais"), à défaut son quartier ou sa
/// ville.
String? cuisineOuLieu(LieuCarte lieu) {
  if (lieu.categories.isNotEmpty) {
    return libelleCategorie(lieu.categories.first);
  }
  final quartier = lieu.quartier?.trim();
  if (quartier != null && quartier.isNotEmpty) return quartier;
  return lieu.ville.isEmpty ? null : nomVilleLisible(lieu.ville);
}

/// Au-delà, la distance ne dit plus rien d'utile sur une tuile
/// (« 8 955 km ») : on la tait.
const double distanceMaxSurTuile = 50000;

/// La zone qui montre tous [lieux] (une liste sur la carte), jamais plus
/// serrée qu'un quartier : un seul restaurant ne se montre pas au
/// zoom maximal. `null` : aucun lieu.
ZoneCarte? zoneDesLieux(Iterable<LieuCarte> lieux) {
  if (lieux.isEmpty) return null;
  final lats = lieux.map((l) => l.latitude);
  final lons = lieux.map((l) => l.longitude);
  const demiMin = 0.008;
  final (sud, nord) = (lats.reduce(math.min), lats.reduce(math.max));
  final (ouest, est) = (lons.reduce(math.min), lons.reduce(math.max));
  // Ce qui manque de chaque côté pour atteindre un quartier.
  final enPlusH = math.max(0.0, demiMin - (nord - sud) / 2);
  final enPlusL = math.max(0.0, demiMin - (est - ouest) / 2);
  return ZoneCarte(
    sud: sud - enPlusH,
    ouest: ouest - enPlusL,
    nord: nord + enPlusH,
    est: est + enPlusL,
  );
}

/// Le zoom de Mapbox qui montre toute [zone] dans [largeur] × [hauteur]
/// points, sans dépasser [zoomMax] : la vue de départ d'une carte, posée
/// d'emblée (un cadrage demandé ensuite était écrasé par sa vue initiale).
double zoomPourVoir(
  ZoneCarte zone, {
  required double largeur,
  required double hauteur,
  double zoomMax = 14,
}) {
  // Mapbox : le monde fait 512 points de large au zoom 0.
  const tuile = 512.0;
  double y(double latitude) {
    final l = latitude.clamp(-85.0, 85.0) * math.pi / 180;
    return math.log(math.tan(math.pi / 4 + l / 2));
  }

  final partLargeur = ((zone.est - zone.ouest) / 360).clamp(1e-9, 1.0);
  final partHauteur = ((y(zone.nord) - y(zone.sud)) / (2 * math.pi)).clamp(
    1e-9,
    1.0,
  );
  final zoom = math.min(
    math.log(largeur / tuile / partLargeur) / math.ln2,
    math.log(hauteur / tuile / partHauteur) / math.ln2,
  );
  return zoom.clamp(0.0, zoomMax).toDouble();
}

/// La zone où se rendre après une recherche : [zone] telle quelle si au
/// moins un lieu s'y trouve. Sinon, la même, centrée sur le même point,
/// élargie juste assez pour montrer les [minimum] lieux les plus proches
/// à moins de [rayonMaxMetres] — une rue où personne n'est allé montre
/// les adresses du quartier. Rien dans ce rayon : [zone] telle quelle
/// (mieux vaut « rien ici » qu'une carte de tout le pays).
ZoneCarte zoneAvecDesLieux(
  ZoneCarte zone,
  List<LieuCarte> lieux, {
  int minimum = 3,
  double rayonMaxMetres = 25000,
}) {
  if (lieux.any((l) => zone.contient(l.latitude, l.longitude))) return zone;
  final latitude = (zone.sud + zone.nord) / 2;
  final longitude = (zone.ouest + zone.est) / 2;
  final proches =
      [
          for (final l in lieux)
            (
              lieu: l,
              metres: distanceEnMetres(
                latitude,
                longitude,
                l.latitude,
                l.longitude,
              ),
            ),
        ].where((p) => p.metres <= rayonMaxMetres).toList()
        ..sort((a, b) => a.metres.compareTo(b.metres));
  if (proches.isEmpty) return zone;
  // Un peu de marge : les lieux ne tombent pas pile au bord de l'écran.
  const marge = 1.25;
  var demiHauteur = (zone.nord - zone.sud) / 2;
  var demiLargeur = (zone.est - zone.ouest) / 2;
  for (final p in proches.take(minimum)) {
    demiHauteur = math.max(
      demiHauteur,
      (p.lieu.latitude - latitude).abs() * marge,
    );
    demiLargeur = math.max(
      demiLargeur,
      (p.lieu.longitude - longitude).abs() * marge,
    );
  }
  return ZoneCarte(
    sud: latitude - demiHauteur,
    nord: latitude + demiHauteur,
    ouest: longitude - demiLargeur,
    est: longitude + demiLargeur,
  );
}

/// "50 m", "1,4 km" ; `null` si on ne sait pas ou si c'est trop loin.
String? distanceSurTuile(double? metres) =>
    metres == null || metres > distanceMaxSurTuile
    ? null
    : distanceLisible(metres);

/// Une adresse dans la recherche de l'Explorer : "4 proches y
/// retournent · Italien · Liège", "1 proche · Japonais · Namur".
String resumeRecherche(LieuCarte lieu) {
  final qui = switch ((lieu.amisQuiReviennent, lieu.amis)) {
    (1, _) => tr.n1ProcheYRetourne,
    (final n, _) when n > 1 => tr.nProchesYRetournent(n),
    (_, 1) => tr.n1Proche,
    (_, final n) when n > 1 => tr.prochesProches(n),
    _ when lieu.visiteParMoi => tr.vousYEtesAlle,
    _ when lieu.duReseauEtendu => libelleReseauEtendu,
    _ => null,
  };
  return [
    ?qui,
    if (lieu.categories.isNotEmpty) libelleCategorie(lieu.categories.first),
    if (lieu.ville.isNotEmpty) nomVilleLisible(lieu.ville),
  ].join(' · ');
}

/// "Italien · Hors-Château" : la cuisine et le quartier (ou la ville).
String cuisineEtQuartier(LieuCarte lieu) {
  final quartier = lieu.quartier?.trim();
  return [
    if (lieu.categories.isNotEmpty) libelleCategorie(lieu.categories.first),
    if (quartier != null && quartier.isNotEmpty)
      quartier
    else if (lieu.ville.isNotEmpty)
      nomVilleLisible(lieu.ville),
  ].join(' · ');
}

/// Les façons de trier les adresses du cercle, chacune avec ce qu'elle
/// fait (le menu « Trié par » le dit sous son nom).
enum TriCercle {
  recents,
  ilsYRetournent,
  mieuxNotes,
  plusProches,
  plusConnus;

  String get libelle => switch (this) {
    recents => tr.recents,
    ilsYRetournent => tr.ilsYRetournent,
    mieuxNotes => tr.mieuxNotes,
    plusProches => tr.plusProches,
    plusConnus => tr.lesPlusConnus,
  };

  String get description => switch (this) {
    recents => tr.lesDernieresVisitesDeVos,
    ilsYRetournent => tr.laOuLePlusDe,
    mieuxNotes => tr.lesMieuxNoteesParVos,
    plusProches => tr.duPlusProcheAuPlus,
    plusConnus => tr.laOuLePlusDeProches,
  };
}

/// [lieux] dans l'ordre de [tri]. Sans [position], « Plus proches »
/// garde l'ordre reçu. À égalité, l'ordre reçu (les plus connus
/// d'abord) départage.
List<LieuCarte> trierLieux(
  List<LieuCarte> lieux,
  TriCercle tri, {
  ({double latitude, double longitude})? position,
}) {
  final rang = {for (var i = 0; i < lieux.length; i++) lieux[i].cle: i};
  int ordreRecu(LieuCarte a, LieuCarte b) =>
      rang[a.cle]!.compareTo(rang[b.cle]!);
  int puis(int ecart, LieuCarte a, LieuCarte b) =>
      ecart != 0 ? ecart : ordreRecu(a, b);
  final ancien = DateTime(1900);
  final copie = [...lieux];
  switch (tri) {
    case TriCercle.recents:
      copie.sort(
        (a, b) => puis(
          (b.derniereVisite ?? ancien).compareTo(a.derniereVisite ?? ancien),
          a,
          b,
        ),
      );
    case TriCercle.ilsYRetournent:
      copie.sort(
        (a, b) => puis(
          b.amisQuiReviennent != a.amisQuiReviennent
              ? b.amisQuiReviennent.compareTo(a.amisQuiReviennent)
              : b.visites.compareTo(a.visites),
          a,
          b,
        ),
      );
    case TriCercle.mieuxNotes:
      copie.sort((a, b) {
        final na = noteLieu(a)?.note ?? 0;
        final nb = noteLieu(b)?.note ?? 0;
        if (na != nb) return nb.compareTo(na);
        return puis(b.ressentis.length.compareTo(a.ressentis.length), a, b);
      });
    case TriCercle.plusProches:
      final p = position;
      if (p != null) {
        double d(LieuCarte l) =>
            distanceEnMetres(p.latitude, p.longitude, l.latitude, l.longitude);
        copie.sort((a, b) => puis(d(a).compareTo(d(b)), a, b));
      }
    case TriCercle.plusConnus:
      copie.sort(
        (a, b) => puis(
          b.amis != a.amis
              ? b.amis.compareTo(a.amis)
              : b.visites.compareTo(a.visites),
          a,
          b,
        ),
      );
  }
  return copie;
}

/// Une ville où mon cercle a des adresses : son centre, sa zone, et
/// combien elle en compte.
class VilleCercle {
  const VilleCercle({
    required this.nom,
    required this.compte,
    required this.zone,
  });

  final String nom;
  final int compte;
  final ZoneCarte zone;

  double get latitude => (zone.sud + zone.nord) / 2;
  double get longitude => (zone.ouest + zone.est) / 2;
}

/// Les villes de [lieux], de la plus fournie à la moins fournie (à
/// égalité, par ordre alphabétique). La casse et les espaces ne
/// séparent pas deux villes (« liège » et « Liège »).
List<VilleCercle> villesDuCercle(Iterable<LieuCarte> lieux) {
  final parVille = <String, List<LieuCarte>>{};
  final noms = <String, String>{};
  for (final l in lieux) {
    final nom = l.ville.trim();
    if (nom.isEmpty) continue;
    final cle = normaliserPourRecherche(nom);
    parVille.putIfAbsent(cle, () => []).add(l);
    noms.putIfAbsent(cle, () => nom);
  }
  final villes = [
    for (final MapEntry(key: cle, value: ici) in parVille.entries)
      VilleCercle(
        nom: nomVilleLisible(noms[cle]!),
        compte: ici.length,
        zone: ZoneCarte(
          sud: ici.map((l) => l.latitude).reduce(math.min),
          ouest: ici.map((l) => l.longitude).reduce(math.min),
          nord: ici.map((l) => l.latitude).reduce(math.max),
          est: ici.map((l) => l.longitude).reduce(math.max),
        ),
      ),
  ];
  villes.sort(
    (a, b) => a.compte != b.compte
        ? b.compte.compareTo(a.compte)
        : a.nom.compareTo(b.nom),
  );
  return villes;
}

/// La ville la plus proche de ce qu'on regarde, si elle est à moins de
/// [maxKm] ; `null` sinon (on regarde trop loin, ou nulle part).
VilleCercle? villeRegardee(
  List<VilleCercle> villes,
  double latitude,
  double longitude, {
  double maxKm = 25,
}) {
  VilleCercle? meilleure;
  var meilleureDistance = maxKm * 1000;
  for (final v in villes) {
    final d = distanceEnMetres(latitude, longitude, v.latitude, v.longitude);
    if (d < meilleureDistance) {
      meilleure = v;
      meilleureDistance = d;
    }
  }
  return meilleure;
}

/// "12 adresses connues par vos proches", "1 adresse…", ou "Aucune
/// adresse de vos proches ici".
String adressesDuCercle(int nombre) => switch (nombre) {
  0 => tr.aucuneAdresseDeVosProchesIci,
  1 => tr.n1AdresseConnueParVos,
  _ => tr.nombreAdressesConnuesParVos(nombre),
};
