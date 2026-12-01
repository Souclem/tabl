import '../souvenirs/journal_profil.dart';
import '../souvenirs/note_moment.dart';
import '../souvenirs/presentation_finalisation.dart';
import '../souvenirs/presentation_souvenir.dart';
import '../souvenirs/souvenir_feed.dart';
import 'presentation_carte.dart';

/// Un proche, sur la fiche d'un restaurant.
typedef ProcheFiche = ({
  String id,
  String pseudo,
  String? photoUrl,
  int fois,

  /// Sa dernière visite ici, et le ressenti qu'il en a gardé.
  DateTime derniere,
  String? emoji,
});

/// Le haut du menu : « Végétarien · Liège », l'adresse et la ville, tirés
/// du sous-titre « Végétarien · Rue Hors-Château 76, Liège ».
typedef LieuFiche = ({String genre, String adresse, String ville});

LieuFiche lieuFiche(String sousTitre) {
  final parties = sousTitre.split(' · ');
  final adresse = parties.last.trim();
  final morceaux = adresse.split(',');
  final ville = morceaux.length > 1 ? morceaux.last.trim() : '';
  final cuisine = parties.length > 1 ? parties.first.trim() : '';
  return (
    genre: [
      if (cuisine.isNotEmpty) cuisine,
      if (ville.isNotEmpty) ville,
    ].join(' · '),
    adresse: adresse,
    ville: ville,
  );
}

/// La note en tête du menu : « Note 2026 », « 4,6 », et à droite
/// « Toutes années 4,3 · 20 avis » (ou « 20 avis » seul quand tous les
/// avis sont de l'année).
typedef NoteFiche = ({String titre, String note, String autre});

/// Une catégorie notée : « Cuisine », « 4,5 ».
typedef CategorieFiche = ({String libelle, String note});

/// Un plat (ou un vin, le parking…) noté par quelqu'un, tel qu'il l'a
/// écrit : une ligne par personne et par moment, jamais regroupée (une
/// faute de frappe, un « s » de plus, et ce seraient deux choses).
typedef PlatFiche = ({
  String? auteurId,
  String pseudo,
  String? photoUrl,

  /// « nov. 2026 ».
  String quand,
  String plat,

  /// « 5 ».
  String note,
});

/// Une des dernières visites : qui, sa note (« 4 », « – » sans
/// ressenti), quand (« juin », « 2025 », « il y a 9 j ») ; [derniere] :
/// la plus récente.
typedef VisiteFiche = ({
  String pseudo,
  String? photoUrl,
  String note,
  String quand,
  bool derniere,
});

/// « En forme » ou « En baisse », d'après les dernières visites.
typedef TendanceFiche = ({String texte, bool hausse});

/// Une ligne du classement des habitués.
typedef RangFiche = ({
  /// `null` pour moi.
  String? id,
  String rang,
  String pseudo,
  String? photoUrl,

  /// « depuis 2024 » ; pour moi, « la dernière le 13 novembre ».
  String detail,
  int fois,
  bool moi,
  bool premier,
});

/// « Ici, c'est chez Mathieu », « 8 visites depuis 2024 », et les rangs.
typedef ClassementFiche = ({
  String titre,
  String detail,
  List<RangFiche> rangs,
});

/// Ce que la fiche d'un restaurant raconte, tiré des moments ici que je
/// peux voir (les miens compris).
class ResumeFiche {
  const ResumeFiche({
    required this.note,
    required this.categories,
    required this.plats,
    required this.visites,
    required this.tendance,
    required this.classement,
    required this.connaissent,
    required this.yRetournent,
    required this.mesFois,
  });

  /// `null` sans aucun ressenti de mes proches.
  final NoteFiche? note;

  /// Les cinq catégories du restaurant, moyennées sur les mêmes moments
  /// que [note] ; seulement celles qu'au moins un proche a notées.
  final List<CategorieFiche> categories;

  /// Tout ce qui a été noté ici, du plus récent au plus ancien.
  final List<PlatFiche> plats;

  /// Les cinq dernières visites, de la plus ancienne à la plus récente.
  final List<VisiteFiche> visites;
  final TendanceFiche? tendance;

  /// `null` tant que personne n'y est allé au moins deux fois.
  final ClassementFiche? classement;

  /// Mes proches qui y sont allés, les plus fidèles d'abord.
  final List<ProcheFiche> connaissent;

  /// Ceux qui y sont allés au moins deux fois.
  final List<ProcheFiche> yRetournent;

  final int mesFois;

  bool get estVide => connaissent.isEmpty && mesFois == 0;
}

/// Combien de plats défilent dans « Ce qui ressort » (tous sont dans sa
/// liste).
const platsQuiDefilent = 5;

/// Combien de visites montre « Dernières visites ».
const visitesMontrees = 5;

/// Combien de rangs montre le classement (et moi, plus loin).
const rangsMontres = 5;

ResumeFiche resumerFiche(
  List<SouvenirFeed> moments, {
  required DateTime maintenant,
}) {
  final recents = parDateDecroissante(moments);
  final deProches = [
    for (final m in moments)
      if (!m.estAMoi) m,
  ];
  final miens = [
    for (final m in moments)
      if (m.estAMoi) m,
  ];

  // La note : celle de l'année quand il y en a, sinon toutes années.
  final notesProches = [
    for (final m in deProches)
      if (noteDuMoment(m.emotion) != null) m,
  ];
  final deLAnnee = [
    for (final m in notesProches)
      if (m.dateVisite.year == maintenant.year) m,
  ];
  final notes = deLAnnee.isNotEmpty ? deLAnnee : notesProches;
  String avis(int n) => n == 1 ? '1 avis' : '$n avis';
  double moyenne(Iterable<int> valeurs) =>
      valeurs.fold(0, (a, b) => a + b) / valeurs.length;
  double noteDe(List<SouvenirFeed> ms) =>
      moyenne([for (final m in ms) noteDuMoment(m.emotion)!]);
  final NoteFiche? note = notesProches.isEmpty
      ? null
      : (
          titre: deLAnnee.isNotEmpty ? 'Note ${maintenant.year}' : 'Note',
          note: noteLisible(noteDe(notes)),
          autre: deLAnnee.isEmpty || deLAnnee.length == notesProches.length
              ? avis(notes.length)
              : 'Toutes années ${noteLisible(noteDe(notesProches))} · '
                    '${avis(notesProches.length)}',
        );

  // Les cinq catégories, sur les mêmes moments que la note.
  bool valide(int? n) => n != null && n >= 1 && n <= 5;
  final categories = <CategorieFiche>[
    for (final categorie in categoriesEtoiles)
      if ([
            for (final m in notes)
              if (m.notes[categorie.cle] case final n? when valide(n)) n,
          ]
          case final donnees when donnees.isNotEmpty)
        (
          libelle: libelleCategorieFiche(categorie),
          note: noteLisible(moyenne(donnees)),
        ),
  ];

  // Ce qui ressort : chaque plat de chaque moment, tel qu'écrit.
  final plats = <PlatFiche>[
    for (final m in recents)
      for (final cle in clesPlats(m.notes))
        if (m.notes[cle] case final n? when valide(n))
          (
            auteurId: m.estAMoi ? null : m.auteurId,
            pseudo: pseudoFiche(m),
            photoUrl: m.auteurPhotoUrl,
            quand: '${moisCourt(m.dateVisite.month)} ${m.dateVisite.year}',
            plat: nomPlat(cle),
            note: '$n',
          ),
  ];

  // Les dernières visites, la plus récente à droite.
  final dernieres = recents.take(visitesMontrees).toList().reversed.toList();
  final visites = <VisiteFiche>[
    for (final (i, m) in dernieres.indexed)
      (
        pseudo: pseudoFiche(m),
        photoUrl: m.auteurPhotoUrl,
        note: noteLisibleMoment(m),
        quand: quandVisite(
          m.dateVisite,
          maintenant,
          derniere: i == dernieres.length - 1,
        ),
        derniere: i == dernieres.length - 1,
      ),
  ];

  // Chaque proche, combien de fois, sa première et sa dernière visite.
  final parAuteur = <String, List<SouvenirFeed>>{};
  for (final m in deProches) {
    parAuteur.putIfAbsent(m.auteurId ?? m.auteurPseudo, () => []).add(m);
  }
  DateTime plusRecente(List<SouvenirFeed> ses) =>
      ses.map((s) => s.dateVisite).reduce((a, b) => a.isAfter(b) ? a : b);
  final proches =
      [
        for (final MapEntry(key: id, value: ses) in parAuteur.entries)
          (
            id: id,
            pseudo: ses.first.auteurPseudo,
            photoUrl: ses.first.auteurPhotoUrl,
            fois: ses.length,
            derniere: plusRecente(ses),
            emoji: parDateDecroissante(
              ses,
            ).map((s) => s.emotion?.emoji).whereType<String>().firstOrNull,
          ),
      ]..sort(
        (a, b) => a.fois != b.fois
            ? b.fois.compareTo(a.fois)
            : b.derniere.compareTo(a.derniere),
      );

  return ResumeFiche(
    note: note,
    categories: categories,
    plats: plats,
    visites: visites,
    tendance: tendanceVisites([
      for (final m in recents.reversed) ?noteDuMoment(m.emotion),
    ]),
    classement: _classement(parAuteur, miens, maintenant),
    connaissent: proches,
    yRetournent: [
      for (final p in proches)
        if (p.fois >= 2) p,
    ],
    mesFois: miens.length,
  );
}

/// L'auteur d'un moment sur la fiche : « Vous » pour les miens.
String pseudoFiche(SouvenirFeed m) => m.estAMoi ? 'Vous' : m.auteurPseudo;

/// La note d'un moment (« 4 »), « – » sans ressenti.
String noteLisibleMoment(SouvenirFeed m) => switch (noteDuMoment(m.emotion)) {
  final n? => libelleNote(n),
  null => '–',
};

/// « Cuisine » plutôt que « La cuisine » : cinq colonnes doivent tenir
/// sur la largeur d'un téléphone.
String libelleCategorieFiche(CategorieEtoiles categorie) =>
    categorie.cle == 'cuisine' ? 'Cuisine' : categorie.libelle;

/// Sous une visite : le mois de cette année (« juin », « sept. »),
/// l'année avant (« 2025 ») ; la plus récente, si elle date de moins de
/// deux semaines, en jours (« il y a 9 j », « hier », « aujourd'hui »).
String quandVisite(
  DateTime date,
  DateTime maintenant, {
  required bool derniere,
}) {
  final jour = DateTime(date.year, date.month, date.day);
  final aujourdhui = DateTime(
    maintenant.year,
    maintenant.month,
    maintenant.day,
  );
  final jours = aujourdhui.difference(jour).inDays;
  if (derniere && jours < 14) {
    if (jours <= 0) return 'aujourd\'hui';
    if (jours == 1) return 'hier';
    return 'il y a $jours j';
  }
  if (date.year != maintenant.year) return '${date.year}';
  return moisCourt(date.month);
}

/// Les trois dernières notes face à celles d'avant (au moins quatre en
/// tout) : un demi-point de mieux, « En forme » ; de moins, « En
/// baisse » ; sinon rien. [notes] : de la plus ancienne à la plus récente.
TendanceFiche? tendanceVisites(List<int> notes) {
  if (notes.length < 4) return null;
  double moyenne(Iterable<int> v) => v.reduce((a, b) => a + b) / v.length;
  final ecart =
      moyenne(notes.skip(notes.length - 3)) -
      moyenne(notes.take(notes.length - 3));
  if (ecart >= 0.5) return (texte: 'En forme', hausse: true);
  if (ecart <= -0.5) return (texte: 'En baisse', hausse: false);
  return null;
}

/// « Ici, c'est chez Mathieu » : mes proches et moi, du plus fidèle au
/// moins fidèle (à égalité, le plus ancien d'abord). Les cinq premiers,
/// et moi plus loin s'il le faut. `null` tant que personne n'y est allé
/// deux fois.
ClassementFiche? _classement(
  Map<String, List<SouvenirFeed>> parAuteur,
  List<SouvenirFeed> miens,
  DateTime maintenant,
) {
  DateTime premiere(List<SouvenirFeed> ses) =>
      ses.map((s) => s.dateVisite).reduce((a, b) => a.isBefore(b) ? a : b);
  DateTime derniere(List<SouvenirFeed> ses) =>
      ses.map((s) => s.dateVisite).reduce((a, b) => a.isAfter(b) ? a : b);
  final habitues =
      [
        for (final MapEntry(key: id, value: ses) in parAuteur.entries)
          (id: id, moi: false, ses: ses),
        if (miens.isNotEmpty) (id: null, moi: true, ses: miens),
      ]..sort((a, b) {
        if (a.ses.length != b.ses.length) {
          return b.ses.length.compareTo(a.ses.length);
        }
        final depuis = premiere(a.ses).compareTo(premiere(b.ses));
        if (depuis != 0) return depuis;
        // À égalité, moi après, puis l'ordre alphabétique : le même à
        // chaque ouverture.
        if (a.moi != b.moi) return a.moi ? 1 : -1;
        return a.ses.first.auteurPseudo.compareTo(b.ses.first.auteurPseudo);
      });
  if (habitues.isEmpty || habitues.first.ses.length < 2) return null;
  final premier = habitues.first;
  final depuis = premiere(premier.ses).year;
  final montres = [
    for (final (i, h) in habitues.indexed)
      if (i < rangsMontres || h.moi) (rang: i + 1, h: h),
  ];
  return (
    titre: premier.moi
        ? 'Ici, c\'est chez vous'
        : 'Ici, c\'est chez ${premier.ses.first.auteurPseudo}',
    detail: '${pluriel(premier.ses.length, 'visite')} depuis $depuis',
    rangs: [
      for (final (:rang, :h) in montres)
        (
          id: h.id,
          rang: '$rang',
          pseudo: h.moi ? 'Vous' : h.ses.first.auteurPseudo,
          photoUrl: h.ses.first.auteurPhotoUrl,
          detail: h.moi
              ? 'la dernière le '
                    '${dateLisibleSouvenir(derniere(h.ses), maintenant: maintenant)}'
              : 'depuis ${premiere(h.ses).year}',
          fois: h.ses.length,
          moi: h.moi,
          premier: rang == 1,
        ),
    ],
  );
}

/// « 12 proches y sont allés » et « dont 4 habitués » (`null` : aucun).
({String titre, String? detail}) prochesFiche(ResumeFiche r) {
  final n = r.connaissent.length;
  final habitues = r.yRetournent.length;
  return (
    titre: n == 1 ? '1 proche y est allé' : '$n proches y sont allés',
    detail: habitues == 0
        ? null
        : habitues == 1
        ? 'dont 1 habitué'
        : 'dont $habitues habitués',
  );
}

/// Une adresse où seul le réseau étendu est allé : « 3 personnes de
/// votre réseau étendu y sont allées », comptées sans être nommées.
({String titre, String? detail}) prochesReseauEtendu(int personnes) => (
  titre: personnes <= 1
      ? 'Une personne de votre réseau étendu y est allée'
      : '$personnes personnes de votre réseau étendu y sont allées',
  detail: null,
);

/// Le menu d'une adresse du réseau étendu dont aucun moment ne m'est
/// visible (des comptes privés) : on dit seulement combien y sont allés.
String menuReseauEtendu(int personnes) =>
    'Aucun de vos abonnements n\'y est encore allé. '
    '${prochesReseauEtendu(personnes).titre}.';

/// « Voir les 9 » : tout ce qui a été noté.
String libelleToutLeRessort(int nombre) => 'Voir les $nombre';
