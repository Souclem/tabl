import 'dart:math' as math;

import '../restaurants/categories_lieu.dart';
import '../restaurants/distance.dart';
import '../souvenirs/emotion.dart';
import '../souvenirs/note_moment.dart';
import 'lieu_carte.dart';
import 'presentation_filtres.dart' show libelleReseauEtendu;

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

/// "4,6".
String noteLisible(double note) => note.toStringAsFixed(1).replaceAll('.', ',');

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
  if (jours <= 0) return 'aujourd\'hui';
  if (jours == 1) return 'hier';
  if (jours < 14) return 'il y a $jours jours';
  if (jours < 60) return 'il y a ${jours ~/ 7} semaines';
  if (jours < 365) return 'il y a ${jours ~/ 30} mois';
  final ans = jours ~/ 365;
  return ans == 1 ? 'il y a un an' : 'il y a $ans ans';
}

/// « Vous y êtes allé une fois », « Vous y êtes allé 3 fois ».
String foisOuVousEtesAlle(int fois) =>
    fois <= 1 ? 'Vous y êtes allé une fois' : 'Vous y êtes allé $fois fois';

/// "Emma la connaît", "Emma et Martin la connaissent", "Emma, Martin +2
/// la connaissent".
///
/// Du réseau étendu : les comptes qui ne se montrent pas restent un
/// nombre (« 3 personnes de votre réseau étendu la connaissent »).
String quiLaConnait(LieuCarte lieu) {
  final noms = [for (final v in lieu.visages) v.pseudo];
  final etendu = lieu.duReseauEtendu;
  final total = math.max(etendu ? lieu.etendus : lieu.amis, noms.length);
  if (noms.isEmpty) {
    if (etendu) {
      return total == 1
          ? 'Une personne de votre réseau étendu la connaît'
          : '$total personnes de votre réseau étendu la connaissent';
    }
    return total == 1
        ? 'Un proche la connaît'
        : '$total proches la connaissent';
  }
  if (total == 1) return '${noms.first} la connaît';
  if (total == 2 && noms.length >= 2) {
    return '${noms[0]} et ${noms[1]} la connaissent';
  }
  final deux = noms.take(2).join(', ');
  final autres = total - math.min(2, noms.length);
  return autres > 0 ? '$deux +$autres la connaissent' : '$deux la connaissent';
}

/// La phrase en accent qui dit pourquoi ce lieu compte : que le cercle y
/// revient, qu'il a été un coup de cœur, ou qu'on y est passé tout
/// récemment. `null` : rien de plus à dire que « qui la connaît ».
///
/// Rien pour le réseau étendu : « qui la connaît » dit d'où elle vient.
String? signalLieu(LieuCarte lieu, DateTime maintenant) {
  if (lieu.duReseauEtendu) return null;
  final revenants = lieu.amisQuiReviennent;
  if (revenants >= 2) return '$revenants de vos proches y retournent';
  if (revenants == 1) return 'Votre cercle revient ici';
  if (lieu.coupsDeCoeur >= 2) return '${lieu.coupsDeCoeur} coups de cœur';
  if (lieu.coupsDeCoeur == 1) return 'Un coup de cœur dans votre cercle';
  final derniere = lieu.derniereVisite;
  if (derniere != null && maintenant.difference(derniere).inDays < 14) {
    return 'Dernière visite ${ilYA(derniere, maintenant)}';
  }
  return null;
}

/// Ce que dit la couleur d'une tuile de l'Explorer.
enum TeinteLieu {
  /// Mon cercle y est allé.
  cercle,

  /// Mes proches y retournent.
  retour,

  /// J'y suis allé moi aussi : ça prime.
  vous,

  /// Seul le réseau étendu y est allé : plus discrète.
  etendu,
}

TeinteLieu teinteLieu(LieuCarte lieu) => lieu.visiteParMoi
    ? TeinteLieu.vous
    : lieu.leCercleRevient
    ? TeinteLieu.retour
    : lieu.duReseauEtendu
    ? TeinteLieu.etendu
    : TeinteLieu.cercle;

/// Le nombre de proches au-delà des visages montrés : "+4", jamais plus
/// de "+10" ([nombreux] : au-delà, la pastille prend l'accent). `null` : tous
/// les visages sont là.
///
/// Du réseau étendu sans aucun visage : rien (la phrase dit combien).
({String texte, bool nombreux})? autresQueLesVisages(LieuCarte lieu) {
  if (lieu.duReseauEtendu && lieu.visages.isEmpty) return null;
  final autres =
      (lieu.duReseauEtendu ? lieu.etendus : lieu.amis) - lieu.visages.length;
  if (autres <= 0) return null;
  return (texte: '+${math.min(autres, 10)}', nombreux: autres > 10);
}

/// Sous le nom d'une tuile : « Réseau étendu » pour une adresse qui n'en
/// vient que de là, sinon [cuisineOuLieu].
String? detailTuile(LieuCarte lieu) =>
    lieu.duReseauEtendu ? libelleReseauEtendu : cuisineOuLieu(lieu);

/// La cuisine d'une adresse ("Japonais"), à défaut son quartier ou sa
/// ville.
String? cuisineOuLieu(LieuCarte lieu) {
  if (lieu.categories.isNotEmpty) {
    return libelleCategorie(lieu.categories.first);
  }
  final quartier = lieu.quartier?.trim();
  if (quartier != null && quartier.isNotEmpty) return quartier;
  return lieu.ville.isEmpty ? null : lieu.ville;
}

/// Au-delà, la distance ne dit plus rien d'utile sur une tuile
/// (« 8 955 km ») : on la tait.
const double distanceMaxSurTuile = 50000;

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
    (1, _) => '1 proche y retourne',
    (final n, _) when n > 1 => '$n proches y retournent',
    (_, 1) => '1 proche',
    (_, final n) when n > 1 => '$n proches',
    _ when lieu.visiteParMoi => 'Vous y êtes allé',
    _ when lieu.duReseauEtendu => libelleReseauEtendu,
    _ => null,
  };
  return [
    ?qui,
    if (lieu.categories.isNotEmpty) libelleCategorie(lieu.categories.first),
    if (lieu.ville.isNotEmpty) lieu.ville,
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
      lieu.ville,
  ].join(' · ');
}

/// Les façons de trier les adresses du cercle, chacune avec ce qu'elle
/// fait (le menu « Trié par » le dit sous son nom).
enum TriCercle {
  recents('Récents', 'Les dernières visites de vos proches'),
  ilsYRetournent('Ils y retournent', 'Là où le plus de proches retournent'),
  mieuxNotes('Mieux notés', 'Les mieux notées par vos proches d’abord'),
  plusProches('Plus proches', 'Du plus proche au plus loin de vous'),
  plusConnus('Les plus connus', 'Là où le plus de proches sont allés');

  const TriCercle(this.libelle, this.description);

  final String libelle;
  final String description;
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
        final na = noteSurCinq(a.ressentis) ?? 0;
        final nb = noteSurCinq(b.ressentis) ?? 0;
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
        nom: noms[cle]!,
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
  0 => 'Aucune adresse de vos proches ici',
  1 => '1 adresse connue par vos proches',
  _ => '$nombre adresses connues par vos proches',
};
