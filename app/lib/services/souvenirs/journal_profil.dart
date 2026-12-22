import 'presentation_souvenir.dart';
import 'souvenir_feed.dart';

import '../../l10n/textes.dart';
import '../carte/noms_villes.dart';
import 'date_souvenir.dart';

/// Sous le nom du restaurant d'un moment agrandi : "Liège · 16 octobre
/// 2026 · Dîner".
String detailsMoment(SouvenirFeed s) => [
  if (s.ville.isNotEmpty) nomVilleLisible(s.ville),
  DateSouvenir(
    annee: s.dateVisite.year,
    mois: s.dateVisite.month,
    jour: s.jourConnu ? s.dateVisite.day : null,
  ).libelle,
  ?libelleMomentRepas(s.moment),
].join(' · ');

/// "Forno Rosso, 16 octobre" — ce que lit un lecteur d'écran sur sa
/// tuile.
String libelleTuileMoment(SouvenirFeed s) =>
    '${s.restaurantNom}, '
    '${dateLisibleSouvenir(s.dateVisite, jourConnu: s.jourConnu)}';

/// "avec Arthur et toi" ; `null` si personne n'est tagué.
String? avecQuiMoment(SouvenirFeed s) => s.presents.isEmpty
    ? null
    : tr.avecValeur(
        listeDeNoms([
          for (final p in s.presents) p.estMoi ? tr.toiMinuscule : p.pseudo,
        ]),
      );

/// L'album d'un profil, comme celui de l'iPhone : tous les moments en une
/// seule grille de trois colonnes, du plus récent au plus ancien, et pour
/// chaque rangée de trois la période qu'elle couvre — affichée en haut de
/// l'écran quand la rangée passe dessous.
class AlbumProfil {
  const AlbumProfil({required this.souvenirs, required this.periodes});

  /// Du plus récent au plus ancien.
  final List<SouvenirFeed> souvenirs;

  /// Une par rangée de trois : "Octobre 2026", "Juin – août 2026",
  /// "Décembre 2025 – janvier 2026".
  final List<String> periodes;
}

/// Nombre de colonnes de l'album.
const colonnesAlbum = 3;

AlbumProfil albumProfil(List<SouvenirFeed> souvenirs) {
  final tries = parDateDecroissante(souvenirs);
  return AlbumProfil(
    souvenirs: tries,
    periodes: [
      for (var i = 0; i < tries.length; i += colonnesAlbum)
        periode([
          for (final s in tries.skip(i).take(colonnesAlbum)) s.dateVisite,
        ]),
    ],
  );
}

/// La période couverte par [dates] (au moins une), de la plus ancienne à
/// la plus récente : "Octobre 2026" dans un seul mois, "Juin – août 2026"
/// sur plusieurs, "Décembre 2025 – janvier 2026" à cheval sur deux ans.
String periode(List<DateTime> dates) {
  final debut = dates.reduce((a, b) => a.isBefore(b) ? a : b);
  final fin = dates.reduce((a, b) => a.isAfter(b) ? a : b);
  String mois(DateTime d) => tr.dateMoisAnnee(nomDuMois(d.month), d.year);
  if (debut.year != fin.year) return '${majuscule(mois(debut))} – ${mois(fin)}';
  if (debut.month == fin.month) return majuscule(mois(fin));
  return '${majuscule(nomDuMois(debut.month))} – ${mois(fin)}';
}

/// Plusieurs photos à faire défiler derrière celle de la grille.
bool aPlusieursPhotos(SouvenirFeed s) =>
    [?s.photoUrl, ...s.autresPhotosUrls].length > 1;

/// Ce que deux personnes ont vécu ensemble à table, vu depuis le profil
/// de l'autre.
class DuoProfils {
  const DuoProfils({
    required this.depuis,
    required this.resume,
    required this.souvenirs,
  });

  /// "À table ensemble depuis mars 2025".
  final String depuis;

  /// "7 moments ensemble, dans 5 adresses. Le dernier : Forno Rosso, le
  /// 16 octobre."
  final String resume;

  /// Ses moments où je suis tagué, et les miens où il l'est, du plus
  /// récent au plus ancien.
  final List<SouvenirFeed> souvenirs;
}

/// `null` si on n'a encore partagé aucun moment.
DuoProfils? duoAvec({
  required List<SouvenirFeed> sesMoments,
  required List<SouvenirFeed> mesMomentsAvecLui,
}) {
  final parId = <String, SouvenirFeed>{
    for (final s in sesMoments)
      if (s.presents.any((p) => p.estMoi)) s.id: s,
    for (final s in mesMomentsAvecLui) s.id: s,
  };
  if (parId.isEmpty) return null;
  final ensemble = parDateDecroissante(parId.values);
  final premier = ensemble.last.dateVisite;
  // Un moment publié sans restaurant compte parmi les moments, jamais
  // parmi les adresses (2026-12-22).
  final avecLieu = [
    for (final s in ensemble)
      if (s.restaurantNom.isNotEmpty) s,
  ];
  final adresses = {for (final s in avecLieu) cleRestaurant(s)}.length;
  final dernier = avecLieu.firstOrNull;
  return DuoProfils(
    depuis: tr.aTableEnsembleDepuisValeur(
      nomDuMois(premier.month),
      premier.year,
    ),
    resume: dernier == null
        ? tr.resumeDuoSansLieu(tr.nbMoments(ensemble.length))
        : dernier.jourConnu
        ? tr.resumeDuoJour(
            tr.nbMoments(ensemble.length),
            tr.nbAdresses(adresses),
            dernier.restaurantNom,
            dernier.dateVisite.day,
            nomDuMois(dernier.dateVisite.month),
          )
        : tr.resumeDuoMois(
            tr.nbMoments(ensemble.length),
            tr.nbAdresses(adresses),
            dernier.restaurantNom,
            nomDuMois(dernier.dateVisite.month),
          ),
    souvenirs: ensemble,
  );
}

/// Identifie un restaurant, même entré à la main sans identifiant.
String cleRestaurant(SouvenirFeed s) =>
    s.restaurantId ?? '${s.restaurantNom}|${s.ville}';

/// Du plus récent au plus ancien ; à date égale, l'ordre reçu est gardé
/// (`sort` seul ne le garantit pas).
List<SouvenirFeed> parDateDecroissante(Iterable<SouvenirFeed> souvenirs) {
  final liste = souvenirs.toList();
  final rang = {for (var i = 0; i < liste.length; i++) liste[i].id: i};
  return liste..sort((a, b) {
    final ecart = b.dateVisite.compareTo(a.dateVisite);
    return ecart != 0 ? ecart : rang[a.id]!.compareTo(rang[b.id]!);
  });
}
