import '../restaurants/infos_restaurant.dart';
import '../souvenirs/emotion.dart';
import '../souvenirs/journal_profil.dart';
import '../souvenirs/note_moment.dart';
import '../souvenirs/presentation_finalisation.dart';
import '../souvenirs/presentation_souvenir.dart';
import '../souvenirs/souvenir_feed.dart';
import 'presentation_carte.dart';

import '../../l10n/textes.dart';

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
/// du sous-titre « Végétarien · Rue Hors-Château 76, Liège » ; et la rue
/// seule (« Rue Hors-Château 76 »), pour la mettre après la ville.
typedef LieuFiche = ({String genre, String adresse, String ville, String rue});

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
    rue: ville.isEmpty
        ? adresse
        : morceaux.sublist(0, morceaux.length - 1).join(',').trim(),
  );
}

/// La note en tête du menu : « Note 2026 » (« Votre note » quand je suis
/// seul à y être allé), « 4,6 », et à droite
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

/// Une des dernières visites : qui, sa note (« 4 », `null` sans
/// ressenti), quand ([quandVisite], « nov. 26 »).
typedef VisiteFiche = ({
  String pseudo,
  String? photoUrl,
  String? note,
  String quand,
});

/// « En forme » ou « En baisse », d'après les dernières visites.
typedef TendanceFiche = ({String texte, bool hausse});

/// Une ligne du classement : combien de fois, et sa place parmi tous ceux
/// qui y sont allés dans l'app.
typedef RangFiche = ({
  /// `null` pour moi.
  String? id,
  String pseudo,
  String? photoUrl,
  int fois,
  bool moi,
  bool premier,

  /// « 65e », « 1er · Top 5 % » ; `null` : on ne sait pas, ou tout le
  /// monde est ex æquo.
  String? place,
});

/// « Ici, c'est chez Mathieu » : le plus fidèle.
typedef RoiFiche = ({
  String pseudo,
  String? photoUrl,

  /// « depuis 2024 ».
  String detail,
  int fois,
});

/// Ma place dans toute l'app : « 313e », « sur 48 210 personnes »,
/// « Top 1 % ».
typedef MaPlaceFiche = ({String rang, String sur, String? top});

typedef ClassementFiche = ({
  /// `null` tant que personne n'y est allé deux fois.
  RoiFiche? roi,

  /// Son compte (sa tête touchée ouvre son profil) ; `null` : moi.
  String? idRoi,
  List<RangFiche> rangs,
  MaPlaceFiche? maPlace,
});

/// Ce que la fiche d'un restaurant raconte, tiré des moments ici que je
/// peux voir (les miens compris).
class ResumeFiche {
  const ResumeFiche({
    required this.note,
    required this.categories,
    required this.plats,
    required this.visites,
    this.idsVisites = const [],
    required this.tendance,
    required this.classement,
    required this.connaissent,
    required this.yRetournent,
    required this.mesFois,
    this.maDerniere,
  });

  /// La note de mes proches ; la mienne (« Votre note ») quand aucun d'eux
  /// n'en a donné. `null` sans aucun ressenti.
  final NoteFiche? note;

  /// Les cinq catégories du restaurant, moyennées sur les mêmes moments
  /// que [note] ; seulement celles qui y sont notées.
  final List<CategorieFiche> categories;

  /// Tout ce qui a été noté ici, du plus récent au plus ancien.
  final List<PlatFiche> plats;

  /// Les cinq dernières visites, de la plus récente à la plus ancienne.
  final List<VisiteFiche> visites;

  /// Le compte de qui a fait chacune de ces [visites], dans le même ordre
  /// (sa tête touchée ouvre son profil ; la mienne, mon onglet Profil).
  final List<String?> idsVisites;
  final TendanceFiche? tendance;

  /// Une seule visite n'apprend rien de plus que la note et sa publication.
  bool get montrerVisites => visites.length > 1;

  /// `null` tant qu'il n'y a personne à classer.
  final ClassementFiche? classement;

  /// Mes proches qui y sont allés, les plus fidèles d'abord.
  final List<ProcheFiche> connaissent;

  /// Ceux qui y sont allés au moins deux fois.
  final List<ProcheFiche> yRetournent;

  final int mesFois;

  /// Mon dernier moment ici (sans les souvenirs ajoutés après coup) : de
  /// quoi me demander ce que j'y ai vu.
  final DateTime? maDerniere;

  bool get estVide => connaissent.isEmpty && mesFois == 0;

  /// Rien à mettre dans le panneau des notes.
  bool get sansNotes => note == null && plats.isEmpty && !montrerVisites;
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
  List<PlaceRestaurant> places = const [],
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

  // La note : celle de l'année quand il y en a, sinon toutes années. Sans
  // avis de mes proches, la mienne, dite comme telle.
  List<SouvenirFeed> avecNote(List<SouvenirFeed> ms) => [
    for (final m in ms)
      if (noteDuMoment(m.emotion) != null) m,
  ];
  final notesProches = avecNote(deProches);
  final mesNotes = notesProches.isEmpty
      ? avecNote(miens)
      : const <SouvenirFeed>[];
  final deLAnnee = [
    for (final m in notesProches)
      if (m.dateVisite.year == maintenant.year) m,
  ];
  final notes = mesNotes.isNotEmpty
      ? mesNotes
      : deLAnnee.isNotEmpty
      ? deLAnnee
      : notesProches;
  String avis(int n) => n == 1 ? tr.n1Avis : tr.nAvis(n);
  double moyenne(Iterable<int> valeurs) =>
      valeurs.fold(0, (a, b) => a + b) / valeurs.length;
  double noteDe(List<SouvenirFeed> ms) =>
      moyenne([for (final m in ms) noteDuMoment(m.emotion)!]);
  final NoteFiche? note = notes.isEmpty
      ? null
      : mesNotes.isNotEmpty
      ? (
          titre: tr.votreNote,
          note: noteLisible(noteDe(mesNotes)),
          autre: mesNotes.length == 1
              ? ''
              : tr.mesNotesNombreVisites(mesNotes.length),
        )
      : (
          titre: deLAnnee.isNotEmpty ? tr.noteYear(maintenant.year) : tr.note,
          note: noteLisible(noteDe(notes)),
          autre: deLAnnee.isEmpty || deLAnnee.length == notesProches.length
              ? avis(notes.length)
              : tr.toutesAnneesValeurValeur2(
                  noteLisible(noteDe(notesProches)),
                  avis(notesProches.length),
                ),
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
            quand: moisLisibleSouvenir(m.dateVisite),
            plat: nomPlat(cle),
            note: '$n',
          ),
  ];

  // Les dernières visites, la plus récente d'abord (à gauche).
  final visites = <VisiteFiche>[
    for (final m in recents.take(visitesMontrees))
      (
        pseudo: pseudoFiche(m),
        photoUrl: m.auteurPhotoUrl,
        note: noteLisibleMoment(m),
        quand: quandVisite(m.dateVisite),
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
    idsVisites: [for (final m in recents.take(visitesMontrees)) m.auteurId],
    tendance: tendanceVisites([
      for (final m in recents.reversed) ?noteDuMoment(m.emotion),
    ]),
    // Seulement les moments : un souvenir ajouté après coup ne compte pas
    // (ce serait de la triche).
    classement: _classement(
      {
        for (final MapEntry(key: id, value: ses) in parAuteur.entries)
          if (sansSouvenirs(ses) case final ms when ms.isNotEmpty) id: ms,
      },
      sansSouvenirs(miens),
      places,
    ),
    connaissent: proches,
    yRetournent: [
      for (final p in proches)
        if (p.fois >= 2) p,
    ],
    mesFois: miens.length,
    // Seulement mes moments : un souvenir n'ouvre pas les réponses (la
    // base le refuse, décision du 2026-12-03).
    maDerniere: switch (sansSouvenirs(miens)) {
      final moments when moments.isNotEmpty => plusRecente(moments),
      _ => null,
    },
  );
}

/// Les moments seuls, sans les souvenirs (des repas ajoutés après coup).
List<SouvenirFeed> sansSouvenirs(List<SouvenirFeed> ms) => [
  for (final m in ms)
    if (!m.estSouvenir) m,
];

/// L'auteur d'un moment sur la fiche : « Vous » pour les miens.
String pseudoFiche(SouvenirFeed m) => m.estAMoi ? tr.vous : m.auteurPseudo;

/// La note d'un moment (« 4 ») ; `null` sans ressenti.
String? noteLisibleMoment(SouvenirFeed m) => switch (noteDuMoment(m.emotion)) {
  final n? => libelleNote(n),
  null => null,
};

/// « Cuisine » plutôt que « La cuisine » : cinq colonnes doivent tenir
/// sur la largeur d'un téléphone.
String libelleCategorieFiche(CategorieEtoiles categorie) =>
    categorie.cle == 'cuisine' ? tr.cuisineNote : categorie.libelle;

/// Sous une visite : le mois et l'année sur deux chiffres (« nov. 26 ») ;
/// « nov. 2026 » ne tenait pas dans sa colonne, cinq côte à côte.
String quandVisite(DateTime date) =>
    '${moisCourt(date.month)} ${(date.year % 100).toString().padLeft(2, '0')}';

/// Les trois dernières notes face à celles d'avant (au moins quatre en
/// tout) : un demi-point de mieux, « En forme » ; de moins, « En
/// baisse » ; sinon rien. [notes] : de la plus ancienne à la plus récente.
TendanceFiche? tendanceVisites(List<int> notes) {
  if (notes.length < 4) return null;
  double moyenne(Iterable<int> v) => v.reduce((a, b) => a + b) / v.length;
  final ecart =
      moyenne(notes.skip(notes.length - 3)) -
      moyenne(notes.take(notes.length - 3));
  if (ecart >= 0.5) return (texte: tr.enForme, hausse: true);
  if (ecart <= -0.5) return (texte: tr.enBaisse, hausse: false);
  return null;
}

/// Mes proches et moi, du plus fidèle au moins fidèle (à égalité, le plus
/// ancien d'abord) : les cinq premiers, et moi plus loin s'il le faut. Rien
/// tant que personne n'y est allé deux fois et qu'aucune place ne dit
/// quelque chose : tous à égalité, il n'y a pas de classement.
/// Le premier est chez lui dès sa deuxième visite. [places] : où chacun en
/// est dans toute l'app.
ClassementFiche? _classement(
  Map<String, List<SouvenirFeed>> parAuteur,
  List<SouvenirFeed> miens,
  List<PlaceRestaurant> places,
) {
  DateTime premiere(List<SouvenirFeed> ses) =>
      ses.map((s) => s.dateVisite).reduce((a, b) => a.isBefore(b) ? a : b);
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
  if (habitues.isEmpty) return null;
  PlaceRestaurant? placeDe(String? id) => places
      .where((p) => id == null ? p.moi : p.personneId == id)
      .where((p) => p.ditQuelqueChose)
      .firstOrNull;
  String pseudo(({String? id, bool moi, List<SouvenirFeed> ses}) h) =>
      h.moi ? tr.vous : h.ses.first.auteurPseudo;
  final premier = habitues.first;
  final maPlace = miens.isEmpty ? null : placeDe(null);
  final connues = [for (final h in habitues) ?placeDe(h.id)];
  if (premier.ses.length < 2 && connues.isEmpty) return null;
  // Seul avec son bloc d'or : sa ligne ne dirait rien de plus.
  final seul = habitues.length == 1 && connues.isEmpty;
  return (
    idRoi: premier.moi ? null : premier.id,
    roi: premier.ses.length < 2
        ? null
        : (
            pseudo: premier.moi ? tr.vousMinuscule : pseudo(premier),
            photoUrl: premier.ses.first.auteurPhotoUrl,
            detail: tr.depuisValeur(premiere(premier.ses).year),
            fois: premier.ses.length,
          ),
    rangs: [
      for (final (i, h) in habitues.indexed)
        if (!seul && (i < rangsMontres || h.moi))
          (
            id: h.id,
            pseudo: pseudo(h),
            photoUrl: h.ses.first.auteurPhotoUrl,
            fois: h.ses.length,
            moi: h.moi,
            premier: i == 0,
            place: switch (placeDe(h.id)) {
              final place? => [
                rangLisible(place.rang),
                ?topPlace(place),
              ].join(' · '),
              null => null,
            },
          ),
    ],
    maPlace: maPlace == null
        ? null
        : (
            rang: rangLisible(maPlace.rang),
            sur: tr.surValeurPersonnes(nombreLisible(maPlace.total)),
            top: topPlace(maPlace),
          ),
  );
}

/// « 12 », « proches y sont allés », « 4 habitués » (`null` : aucun) et le
/// bouton pour leur demander.
typedef ProchesFiche = ({
  int nombre,
  String texte,
  String? habitues,
  String demander,
});

ProchesFiche prochesFiche(ResumeFiche r) {
  final n = r.connaissent.length;
  final habitues = r.yRetournent.length;
  return (
    nombre: n,
    texte: n == 1 ? tr.procheYEstAlle : tr.prochesYSontAlles,
    habitues: habitues == 0 ? null : tr.nbHabitues(habitues),
    demander: n == 1 ? tr.demanderSonAvis : tr.demanderLeurAvis,
  );
}

/// Une adresse où seul le réseau étendu est allé : « 3 », « personnes de
/// votre réseau étendu y sont allées », comptées sans être nommées.
ProchesFiche prochesReseauEtendu(int personnes) => (
  nombre: personnes,
  texte: personnes <= 1
      ? tr.personneDeVotreReseauEtendu
      : tr.personnesDeVotreReseauEtendu,
  habitues: null,
  demander: tr.demanderLeurAvis,
);

/// Combien de personnes du réseau étendu y sont allées : le compte de la
/// carte ([comptees], les comptes privés compris), ou, ouverte d'ailleurs,
/// les auteurs des publications que je peux voir.
int personnesDuReseauEtendu(int comptees, List<SouvenirFeed> visibles) {
  final auteurs = {for (final m in visibles) m.auteurId}.length;
  return comptees > auteurs ? comptees : auteurs;
}

/// Le menu d'une adresse du réseau étendu dont aucun moment ne m'est
/// visible (des comptes privés) : on dit seulement combien y sont allés.
String menuReseauEtendu(int personnes) {
  return tr.menuReseauEtendu(prochesReseauEtendu(personnes).nombre);
}

/// « Voir les 9 » : tout ce qui a été noté ; `null` s'il n'y en a qu'un.
String? libelleToutLeRessort(int nombre) =>
    nombre <= 1 ? null : tr.voirLesNombre(nombre);

/// La ligne « Découvert par » sous le nom du restaurant, prête à
/// l'affichage : « Découvert par » ([debut]), le nom en gras ([nom]),
/// puis « · mars 2026 » ([fin]). Libre quand personne n'y a publié de
/// moment (« Découvert par vous ? ») ; « Découvert sur Tabl · 2026 »,
/// sans nom, quand je ne peux pas voir la personne venue la première.
typedef LigneDecouverte = ({
  String debut,
  String? nom,
  String fin,
  String libelle,
  bool libre,

  /// La personne venue la première, quand je peux la voir (moi compris).
  ({String pseudo, String? photoUrl})? personne,
});

LigneDecouverte ligneDecouverte(Decouverte? d) {
  if (d == null) {
    return (
      debut: tr.decouvertPar,
      nom: tr.vousMinuscule,
      fin: ' ?',
      libelle: tr.personneNYAEncore,
      libre: true,
      personne: null,
    );
  }
  final pseudo = d.pseudo;
  final mois = d.mois;
  if (d.personneId == null || pseudo == null) {
    return (
      debut: tr.decouvertSurTabl,
      nom: null,
      fin: ' · ${d.annee}',
      libelle: tr.decouvertSurTablEnAnnee(d.annee),
      libre: false,
      personne: null,
    );
  }
  final quand = mois == null
      ? '${d.annee}'
      : moisLisibleSouvenir(DateTime(d.annee, mois));
  final qui = d.moi ? tr.vousMinuscule : pseudo;
  return (
    debut: tr.decouvertPar,
    nom: qui,
    fin: ' · $quand',
    libelle: tr.decouvertParQuiEnQuand(qui, quand),
    libre: false,
    personne: (pseudo: pseudo, photoUrl: d.photoUrl),
  );
}

/// Un badge de la fiche, prêt à l'affichage : un sceau rond, [haut] et
/// [bas] sur ses arcs, au centre [grand] (« 3 », « 10 % », « 4 ») avec
/// [avant] au-dessus (« TOP ») ou [apres] à côté (« /6 ») ; à l'encre
/// noire, ou à l'or des habitués ([or]). Le toucher montre [titre] et
/// [detail].
typedef BadgeFiche = ({
  String haut,
  String? avant,
  String grand,
  String? apres,
  String bas,
  bool or,
  String titre,
  String detail,
});

/// Les badges dans les coins du menu ; seul, un badge va à droite.
typedef BadgesFiche = ({BadgeFiche? gauche, BadgeFiche? droite});

/// Un badge se compare à au moins 10 restaurants de mes abonnements…
const restaurantsMinBadge = 10;

/// … chacun avec au moins 3 avis (« Mieux noté ») ou 3 abonnements
/// venus (« On y revient »).
const avisMinBadge = 3;

/// Le haut du classement : les 10 % premiers (une place au moins).
const partTopBadge = 0.10;

/// Au-delà du top 3, « Mieux noté » dit le plus petit de ces paliers où
/// il tient, ex æquo compris (décision du 2026-12-02).
const paliersBadge = [1, 5, 10, 25];

/// Les badges d'un restaurant, relatifs à mes abonnements (deux
/// personnes ne voient pas les mêmes) : « Mieux noté » (à gauche) quand
/// sa note est dans le top 3, ou les 1, 5, 10 ou 25 % meilleures des
/// restaurants où ils sont allés ; « On y revient » (à droite) quand la part de ceux
/// qui y sont retournés est dans les 10 % les plus hautes. Rien tant
/// qu'il n'y a pas assez à comparer. Seulement des moments : les
/// chiffres n'ont aucun souvenir (décision du 2026-12-02).
BadgesFiche badgesFiche(
  String restaurantId,
  List<ChiffresRestaurant> chiffres,
) {
  final note = _badgeMieuxNote(restaurantId, chiffres);
  final retour = _badgeOnYRevient(restaurantId, chiffres);
  return note != null && retour != null
      ? (gauche: note, droite: retour)
      : (gauche: null, droite: note ?? retour);
}

int _placesDuTop(int nombre) => (nombre * partTopBadge).ceil();

BadgeFiche? _badgeMieuxNote(String id, List<ChiffresRestaurant> chiffres) {
  final moyennes = <String, double>{
    for (final c in chiffres)
      if ([for (final r in c.ressentis) ?noteDuMoment(Emotion.depuisEmoji(r))]
          case final notes when notes.length >= avisMinBadge)
        c.restaurantId: notes.reduce((a, b) => a + b) / notes.length,
  };
  final ici = moyennes[id];
  final nombre = moyennes.length;
  if (ici == null || nombre < restaurantsMinBadge) return null;
  final rang = 1 + moyennes.values.where((m) => m > ici).length;
  // Ex æquo compris : si tout le monde a la même note, personne n'est
  // en tête.
  final exAequo = moyennes.values.where((m) => m >= ici).length;
  final parmi = tr.desNombreRestaurantsOuVos(nombre, avisMinBadge);
  final palier = exAequo <= 3
      ? null
      : paliersBadge.where((p) => exAequo * 100 <= p * nombre).firstOrNull;
  if (exAequo > 3 && palier == null) return null;
  return (
    haut: tr.mieuxNote,
    avant: tr.top,
    grand: palier == null ? '$rang' : '$palier',
    // Le « % » en petit, comme le « /6 » d'« On y revient » : « 10 % »
    // en grand débordait du rond.
    apres: palier == null ? null : '\u202F%',
    bas: tr.vosAbonnements,
    or: false,
    titre: tr.mieuxNoteMajuscule,
    detail: palier != null
        ? tr.parmiLesPalierLesMieux(palier, parmi)
        : rang == 1
        ? tr.leMieuxNoteParmi(parmi)
        : tr.valeurMieuxNoteParmi(rangLisible(rang), parmi),
  );
}

BadgeFiche? _badgeOnYRevient(String id, List<ChiffresRestaurant> chiffres) {
  final assez = [
    for (final c in chiffres)
      if (c.venus >= avisMinBadge) c,
  ];
  final ici = assez.where((c) => c.restaurantId == id).firstOrNull;
  if (ici == null || ici.revenus == 0) return null;
  if (assez.length < restaurantsMinBadge) return null;
  double part(ChiffresRestaurant c) => c.revenus / c.venus;
  // Ex æquo compris, comme « Mieux noté ».
  final exAequo = assez.where((c) => part(c) >= part(ici)).length;
  if (exAequo > _placesDuTop(assez.length)) return null;
  return (
    haut: tr.onYRevient,
    avant: null,
    grand: '${ici.revenus}',
    apres: '/${ici.venus}',
    bas: tr.vosAbonnements,
    or: true,
    titre: tr.onYRevientMajuscule,
    detail: tr.revenusParmiVenus(ici.revenus, ici.venus),
  );
}

/// Le menu d'une adresse où personne n'a encore publié de moment sur Tabl.
({String titre, String texte}) get menuPersonne =>
    (titre: tr.personneNYEstEncore, texte: tr.publiezLePremierMomentSur);

/// Le bouton du menu vide : la création, ce restaurant déjà choisi.
String get ajouterMonMomentIci => tr.ajouterMonMomentIci;
