import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

import '../souvenirs/couverture_profil.dart';
import '../souvenirs/emotion.dart';
import '../souvenirs/journal_profil.dart';
import '../souvenirs/presentation_souvenir.dart';
import '../souvenirs/souvenir_feed.dart';
import '../souvenirs/souvenir_service.dart';
import 'suggestions_feed.dart';

// LES ENCARTS DU FEED — tous ici.
//
// De temps en temps, entre deux publications, le Feed glisse un encart :
// des personnes à suivre, une statistique sur les personnes que l'on
// suit, ou une astuce qui explique l'app. Ils ont le style de la maquette
// « Fil 14 » : chaque encart dit sa forme ([FormeEncart] : podium, ville,
// liste, grand chiffre, astuce), avec ses textes déjà prêts.
//
// - Ajouter une astuce : une ligne dans [astucesFeed].
// - En retirer une : supprimer sa ligne, ou `active: false` pour la garder
//   de côté.
// - Ajouter une statistique : une fonction dans [statistiquesFeed], qui lit
//   [DonneesEncarts] et rend un encart, ou `null` quand elle n'a rien à
//   dire.
// - Où ils se placent : [placesEncarts] ; lesquels, dans quel ordre :
//   [encartsDuFeed].

/// Ce qu'un encart fait quand on touche son action.
enum ActionEncart {
  /// L'écran des abonnés, avec ses suggestions.
  trouverDesPersonnes,

  /// L'Explorer, en Constellation.
  maCarte,

  /// Le profil de l'auteur du moment de l'encart.
  profil,

  /// Le restaurant du moment de l'encart.
  restaurant,
}

enum GenreEncart {
  /// « Vous les connaissez peut-être » : la carte des suggestions, qui
  /// garde son propre rythme (voir `suggestions_feed.dart`).
  suggestions,
  statistique,
  astuce,
}

/// Une personne dont parle un encart, montrée avec sa photo.
typedef PersonneEncart = ({String pseudo, String? photoUrl});

class EncartFeed {
  const EncartFeed({
    required this.id,
    required this.genre,
    this.forme,
    this.active = true,
  });

  /// Stable : un encart fermé (✕) ne revient plus. Celui d'une
  /// statistique contient sa semaine, son mois ou son moment : il revient
  /// avec le suivant.
  final String id;
  final GenreEncart genre;

  /// Ce qu'il montre ; `null` pour les suggestions, qui ont leur carte.
  final FormeEncart? forme;

  /// `false` : gardée de côté, jamais montrée.
  final bool active;
}

/// Les formes de la maquette, textes prêts à afficher. Les moments
/// ([SouvenirFeed]) servent aux gestes : ouvrir un restaurant, un profil,
/// enregistrer une adresse.
sealed class FormeEncart {
  const FormeEncart();
}

/// Fond jaune : trois restaurants sur un podium.
class EncartPodium extends FormeEncart {
  const EncartPodium({
    required this.etiquette,
    required this.coin,
    required this.titre,
    required this.marches,
  });

  final String etiquette;
  final String coin;
  final String titre;

  /// Dans l'ordre du classement.
  final List<MarcheEncart> marches;
}

/// Une marche : le restaurant (par un de ses moments) et « 4 personnes ».
typedef MarcheEncart = ({SouvenirFeed souvenir, String detail});

/// Fond noir : une ville en grand, et le restaurant qui l'a ouverte.
class EncartVille extends FormeEncart {
  const EncartVille({
    required this.etiquette,
    required this.coin,
    required this.numero,
    required this.ville,
    required this.legende,
    required this.detailLieu,
    required this.souvenir,
  });

  final String etiquette;
  final String coin;
  final String numero;
  final String ville;
  final String legende;
  final String detailLieu;

  /// Le moment dans la nouvelle ville : son auteur, sa photo, son
  /// restaurant.
  final SouvenirFeed souvenir;
}

/// Fond noir : quelques restaurants, et « + » pour les enregistrer.
class EncartListe extends FormeEncart {
  const EncartListe({
    required this.etiquette,
    required this.coin,
    required this.titre,
    required this.titreAccent,
    required this.texte,
    required this.lignes,
  });

  final String etiquette;
  final String coin;
  final String titre;
  final String titreAccent;
  final String texte;
  final List<LigneEncart> lignes;
}

/// Une ligne : le restaurant (par un de ses moments), « 3 avis » et le
/// ressenti qui le classe.
typedef LigneEncart = ({SouvenirFeed souvenir, String detail, String emoji});

/// Fond crème : un grand chiffre et ce qu'il compte.
class EncartChiffre extends FormeEncart {
  const EncartChiffre({
    required this.etiquette,
    required this.coin,
    required this.chiffre,
    this.exposant,
    required this.mots,
    required this.texte,
    required this.libelleAction,
    required this.action,
    required this.souvenir,
  });

  final String etiquette;
  final String coin;
  final String chiffre;
  final String? exposant;

  /// Sur deux lignes (« fois chez\nKumo »).
  final String mots;
  final String texte;
  final String libelleAction;

  /// [ActionEncart.profil] ou [ActionEncart.restaurant], sur [souvenir].
  final ActionEncart action;

  /// Le moment dont il parle : la tête de son auteur, sa photo.
  final SouvenirFeed souvenir;
}

/// Fond crème : une astuce qui explique l'app.
class EncartAstuce extends FormeEncart {
  const EncartAstuce({
    required this.emoji,
    required this.titre,
    required this.texte,
    this.libelleAction,
    this.action,
  });

  final String emoji;
  final String titre;
  final String texte;
  final String? libelleAction;
  final ActionEncart? action;
}

// --- Les astuces -----------------------------------------------------------

/// Une par jour, à tour de rôle (voir [encartsDuFeed]).
const astucesFeed = <EncartFeed>[
  EncartFeed(
    id: 'astuce_constellation',
    genre: GenreEncart.astuce,
    forme: EncartAstuce(
      emoji: '✨',
      titre: 'Vos adresses, dans le ciel',
      texte:
          'Dans Explorer, la Constellation fait une étoile de chaque '
          'restaurant où vous êtes allé.',
      libelleAction: 'Voir ma Constellation',
      action: ActionEncart.maCarte,
    ),
  ),
  EncartFeed(
    id: 'astuce_envies',
    genre: GenreEncart.astuce,
    forme: EncartAstuce(
      emoji: '🔖',
      titre: 'Une adresse à garder ?',
      texte:
          'Touchez le marque-page d’une publication : le restaurant rejoint '
          'vos Envies, dans Explorer.',
    ),
  ),
  EncartFeed(
    id: 'astuce_souvenirs',
    genre: GenreEncart.astuce,
    forme: EncartAstuce(
      emoji: '📸',
      titre: 'Vos repas d’avant Tabl',
      texte:
          'Depuis votre profil, ajoutez vos repas passés à partir de vos '
          'photos. Ils restent sur votre profil.',
    ),
  ),
  EncartFeed(
    id: 'astuce_listes',
    genre: GenreEncart.astuce,
    forme: EncartAstuce(
      emoji: '📝',
      titre: 'Vos adresses, en listes',
      texte:
          'Sur votre profil, l’onglet Listes range vos restaurants comme '
          'vous l’entendez.',
    ),
  ),
  EncartFeed(
    id: 'astuce_personnes',
    genre: GenreEncart.astuce,
    forme: EncartAstuce(
      emoji: '👋',
      titre: 'Plus de monde à table',
      texte: 'Le Feed se remplit avec les personnes que vous suivez.',
      libelleAction: 'Trouver des personnes',
      action: ActionEncart.trouverDesPersonnes,
    ),
  ),
  // L'import depuis TikTok n'existe pas encore : à activer avec lui.
  EncartFeed(
    id: 'astuce_tiktok',
    genre: GenreEncart.astuce,
    forme: EncartAstuce(
      emoji: '🎬',
      titre: 'Vu sur TikTok ?',
      texte:
          'Partagez la vidéo d’un restaurant vers Tabl : il rejoint vos '
          'Envies.',
    ),
    active: false,
  ),
];

// --- Les statistiques ------------------------------------------------------

/// Ce que lisent les statistiques : les moments du Feed, et les repas
/// lus en plus (`visitesDe`) — les miens ([mesVisites], `null` s'ils
/// n'ont pas pu être lus) et ceux de quelques personnes suivies
/// ([visitesDe], par auteur). Rien d'autre : la RLS a déjà choisi ce
/// que l'on peut voir, aucune statistique n'en révèle plus.
class DonneesEncarts {
  const DonneesEncarts({
    required this.souvenirs,
    required this.maintenant,
    this.mesVisites,
    this.visitesDe = const {},
  });

  final List<SouvenirFeed> souvenirs;
  final DateTime maintenant;
  final List<VisiteProfil>? mesVisites;
  final Map<String, List<VisiteProfil>> visitesDe;
}

typedef StatistiqueFeed = EncartFeed? Function(DonneesEncarts donnees);

/// Toutes les statistiques ; deux au plus par Feed, et chaque jour la
/// liste commence ailleurs (voir [encartsDuFeed]).
const statistiquesFeed = <StatistiqueFeed>[
  topDuMois,
  nouvelleVille,
  aTester,
  retourALaTable,
  decouvertesDeLaSemaine,
];

/// « Top 3 du Fil » : les trois restaurants où le plus de personnes
/// suivies ont mangé ces 30 derniers jours (deux au moins pour le
/// premier).
EncartFeed? topDuMois(DonneesEncarts d) {
  final visites = <String, List<SouvenirFeed>>{};
  for (final s in d.souvenirs) {
    if (!_compte(s, d.maintenant, const Duration(days: 30))) continue;
    final ici = visites.putIfAbsent(cleRestaurant(s), () => []);
    if (!ici.any((v) => v.auteurId == s.auteurId)) ici.add(s);
  }
  final classes = _classes(visites.values);
  if (classes.length < 3 || classes.first.length < 2) return null;
  final m = d.maintenant;
  return EncartFeed(
    id: 'stat_top_${m.year}_${m.month}',
    genre: GenreEncart.statistique,
    forme: EncartPodium(
      etiquette: 'Top 3 du Fil',
      coin: majuscule(nomDuMois(m.month)),
      titre: 'Où sont allés ceux que vous suivez ce mois-ci',
      marches: [
        for (final l in classes.take(3))
          (souvenir: l.first, detail: pluriel(l.length, 'personne')),
      ],
    ),
  );
}

/// « Nouvelle ville » : une personne suivie mange, ces 7 derniers jours,
/// dans une ville où aucun de ses repas visibles ne l'avait menée (et ce
/// n'est pas sa première ville). Lit ses repas ([DonneesEncarts.visitesDe],
/// voir [candidatsNouvelleVille]).
EncartFeed? nouvelleVille(DonneesEncarts d) {
  for (final s in d.souvenirs) {
    final auteur = s.auteurId;
    final ville = _ville(s.ville);
    if (auteur == null ||
        ville.isEmpty ||
        !_compte(s, d.maintenant, const Duration(days: 7))) {
      continue;
    }
    final visites = d.visitesDe[auteur];
    if (visites == null) continue;
    // La première venue dans chaque ville, d'après ses repas visibles.
    final premieres = <String, DateTime>{};
    for (final v in visites) {
      final ici = _ville(v.ville);
      if (v.lieuPersonnel || ici.isEmpty) continue;
      final jour = _jour(v.dateVisite);
      final avant = premieres[ici];
      if (avant == null || jour.isBefore(avant)) premieres[ici] = jour;
    }
    final premiere = premieres[ville];
    if (premiere == null || premiere.isBefore(_jour(s.dateVisite))) continue;
    final rang = premieres.values.where((j) => !j.isAfter(premiere)).length;
    if (rang < 2) continue;
    final nom = s.ville.trim();
    final emotion = s.emotion;
    return EncartFeed(
      id: 'stat_ville_${auteur}_$ville',
      genre: GenreEncart.statistique,
      forme: EncartVille(
        etiquette: 'Nouvelle ville · ${s.auteurPseudo}',
        coin: 'N°$rang',
        numero: '$rang',
        ville: nom,
        legende: '$rangᵉ ville sur la carte de ${s.auteurPseudo}',
        detailLieu: [
          'Sa première adresse à $nom',
          if (emotion != null) emotion.emoji,
        ].join(' · '),
        souvenir: s,
      ),
    );
  }
  return null;
}

/// Les personnes dont il faut lire les repas pour [nouvelleVille] : celles
/// qui ont mangé ces 7 derniers jours dans une ville où le Feed ne les
/// montre pas plus tôt ([maximum] au plus, les plus récentes).
List<String> candidatsNouvelleVille(
  List<SouvenirFeed> souvenirs,
  DateTime maintenant, {
  int maximum = 2,
}) {
  final candidats = <String>[];
  for (final s in souvenirs) {
    final auteur = s.auteurId;
    final ville = _ville(s.ville);
    if (auteur == null ||
        ville.isEmpty ||
        candidats.contains(auteur) ||
        !_compte(s, maintenant, const Duration(days: 7))) {
      continue;
    }
    final dejaVenu = souvenirs.any(
      (v) =>
          v.auteurId == auteur &&
          !v.lieuPersonnel &&
          _ville(v.ville) == ville &&
          _jour(v.dateVisite).isBefore(_jour(s.dateVisite)),
    );
    if (dejaVenu) continue;
    candidats.add(auteur);
    if (candidats.length == maximum) break;
  }
  return candidats;
}

/// « À tester » : les restaurants qu'au moins deux personnes suivies ont
/// adorés (😍 ou 🤩) et où je ne suis jamais allé ([DonneesEncarts
/// .mesVisites]), trois au plus.
EncartFeed? aTester(DonneesEncarts d) {
  final mesVisites = d.mesVisites;
  if (mesVisites == null) return null;
  final dejaFaits = {
    for (final v in mesVisites) v.restaurantId ?? '${v.nom}|${v.ville}',
  };
  final adores = <String, List<SouvenirFeed>>{};
  for (final s in d.souvenirs) {
    final emotion = s.emotion;
    if (!_compte(s, d.maintenant, null) ||
        (emotion != Emotion.coupDeCoeur && emotion != Emotion.inoubliable) ||
        dejaFaits.contains(cleRestaurant(s))) {
      continue;
    }
    final ici = adores.putIfAbsent(cleRestaurant(s), () => []);
    if (!ici.any((v) => v.auteurId == s.auteurId)) ici.add(s);
  }
  final lignes = [
    for (final l in _classes(adores.values))
      if (l.length >= 2) l,
  ];
  if (lignes.isEmpty) return null;
  final m = d.maintenant;
  return EncartFeed(
    id: 'stat_a_tester_${m.year}_${m.month}',
    genre: GenreEncart.statistique,
    forme: EncartListe(
      etiquette: 'À tester',
      coin: '2 avis min.',
      titre: 'Adoré par ceux que vous suivez.',
      titreAccent: 'Jamais par vous.',
      texte:
          'Au moins deux personnes que vous suivez l’ont adoré. Vous n’y '
          'êtes jamais allé.',
      lignes: [
        for (final l in lignes.take(3))
          (
            souvenir: l.first,
            detail: '${l.length} avis',
            emoji: l.any((v) => v.emotion == Emotion.inoubliable)
                ? Emotion.inoubliable.emoji
                : Emotion.coupDeCoeur.emoji,
          ),
      ],
    ),
  );
}

/// « Julie y retourne » : une personne suivie revient, ces 7 derniers
/// jours, dans un restaurant où elle était déjà allée (le « 2× » de sa
/// publication).
EncartFeed? retourALaTable(DonneesEncarts d) {
  for (final s in d.souvenirs) {
    final rang = s.rangVisite ?? 1;
    if (rang < 2 || !_compte(s, d.maintenant, const Duration(days: 7))) {
      continue;
    }
    final emotion = s.emotion;
    return EncartFeed(
      id: 'stat_retour_${s.id}',
      genre: GenreEncart.statistique,
      forme: EncartChiffre(
        etiquette: '${s.auteurPseudo} y retourne',
        coin: moisCourt(s.dateVisite.month),
        chiffre: '$rang',
        exposant: 'e',
        mots: 'fois chez\n${s.restaurantNom}',
        texte: [
          majuscule(_quand(s.dateVisite, d.maintenant)),
          if (emotion != null) '${emotion.emoji} ${emotion.libelle}',
        ].join(' · '),
        libelleAction: 'Voir',
        action: ActionEncart.restaurant,
        souvenir: s,
      ),
    );
  }
  return null;
}

/// « Léa · cette semaine — 3 adresses découvertes » : la personne suivie
/// qui a découvert le plus de restaurants (une première fois) ces 7
/// derniers jours, deux au moins.
EncartFeed? decouvertesDeLaSemaine(DonneesEncarts d) {
  final adresses = <String, List<SouvenirFeed>>{};
  for (final s in d.souvenirs) {
    final auteur = s.auteurId;
    if (auteur == null ||
        (s.rangVisite ?? 1) > 1 ||
        !_compte(s, d.maintenant, const Duration(days: 7))) {
      continue;
    }
    final siens = adresses.putIfAbsent(auteur, () => []);
    if (!siens.any((v) => cleRestaurant(v) == cleRestaurant(s))) siens.add(s);
  }
  final classes = _classes(adresses.values);
  if (classes.isEmpty || classes.first.length < 2) return null;
  final top = classes.first;
  final s = top.first;
  return EncartFeed(
    id: 'stat_decouvertes_${s.auteurId}_${_semaine(d.maintenant)}',
    genre: GenreEncart.statistique,
    forme: EncartChiffre(
      etiquette: '${s.auteurPseudo} · cette semaine',
      coin: moisCourt(d.maintenant.month),
      chiffre: '${top.length}',
      mots: 'adresses\ndécouvertes',
      texte: '${listeDeNoms([for (final v in top) v.restaurantNom])}.',
      libelleAction: 'Voir',
      action: ActionEncart.profil,
      souvenir: s,
    ),
  );
}

/// Un repas d'une personne suivie, dans un restaurant (jamais un lieu
/// personnel ni un souvenir), pris dans les [periode] passées (`null` :
/// n'importe quand).
bool _compte(SouvenirFeed s, DateTime maintenant, Duration? periode) {
  if (s.estAMoi || s.lieuPersonnel || s.estSouvenir || s.auteurId == null) {
    return false;
  }
  if (periode == null) return true;
  final ecart = maintenant.difference(s.dateVisite);
  return !ecart.isNegative && ecart <= periode;
}

/// Les listes de la plus longue à la plus courte ; à égalité, dans
/// l'ordre où elles sont venues (le Feed est du plus récent au plus
/// ancien).
List<List<SouvenirFeed>> _classes(Iterable<List<SouvenirFeed>> listes) {
  final rangees = listes.indexed.toList()
    ..sort(
      (a, b) => b.$2.length != a.$2.length
          ? b.$2.length.compareTo(a.$2.length)
          : a.$1.compareTo(b.$1),
    );
  return [for (final (_, l) in rangees) l];
}

String _ville(String ville) => ville.trim().toLowerCase();

DateTime _jour(DateTime date) => DateTime(date.year, date.month, date.day);

/// « aujourd’hui », « hier », « il y a 3 jours ».
String _quand(DateTime date, DateTime maintenant) {
  final jours = _jour(maintenant).difference(_jour(date)).inDays;
  return switch (jours) {
    <= 0 => 'aujourd’hui',
    1 => 'hier',
    _ => 'il y a $jours jours',
  };
}

int _semaine(DateTime jour) => jour.difference(DateTime(2024)).inDays ~/ 7;

// --- Ce qu'on lit en plus du Feed ------------------------------------------

/// Les repas lus pour [nouvelleVille] et [aTester].
typedef VisitesEncarts = ({
  List<VisiteProfil>? mesVisites,
  Map<String, List<VisiteProfil>> visitesDe,
});

/// Lit, tous ensemble (un seul aller-retour), mes repas s'ils ne sont
/// pas déjà dans [deja], et ceux des [candidatsNouvelleVille] pas encore
/// lus. Une lecture qui échoue ne rend rien : sa statistique se tait.
Future<VisitesEncarts> lireVisitesEncarts(
  SouvenirService service, {
  required String? moi,
  required List<SouvenirFeed> souvenirs,
  required DateTime maintenant,
  VisitesEncarts deja = (mesVisites: null, visitesDe: const {}),
}) async {
  Future<List<VisiteProfil>?> lire(String auteur) async {
    try {
      return await service.visitesDe(auteur);
    } catch (_) {
      return null;
    }
  }

  final candidats = [
    for (final auteur in candidatsNouvelleVille(souvenirs, maintenant))
      if (!deja.visitesDe.containsKey(auteur)) auteur,
  ];
  final (mes, leurs) = await (
    deja.mesVisites != null || moi == null
        ? Future.value(deja.mesVisites)
        : lire(moi),
    Future.wait([for (final a in candidats) lire(a)]),
  ).wait;
  return (
    mesVisites: mes,
    visitesDe: {
      ...deja.visitesDe,
      for (final (i, a) in candidats.indexed) a: ?leurs[i],
    },
  );
}

// --- Où et lesquels --------------------------------------------------------

/// Le premier encart vient après autant de publications que la carte des
/// suggestions, qui garde sa place ; puis un encart toutes les
/// [publicationsEntreEncarts].
const publicationsEntreEncarts = 5;

/// Les places de [nombreEncarts] encarts parmi [nombrePublications] : une
/// place `p` est « après la p-ième publication ». Le premier peut venir
/// après la dernière d'un Feed court ; les suivants seulement entre deux
/// publications.
List<int> placesEncarts(int nombrePublications, int nombreEncarts) => [
  for (var i = 0; i < nombreEncarts; i++)
    if (i == 0)
      positionSuggestionsDansLeFeed(nombrePublications)
    else if (publicationsAvantSuggestions + i * publicationsEntreEncarts <
        nombrePublications)
      publicationsAvantSuggestions + i * publicationsEntreEncarts,
];

/// Les encarts d'un Feed, dans l'ordre où ils viennent : les suggestions
/// (quand elles sont dues), puis une statistique, l'astuce du jour, une
/// autre statistique. Ceux fermés ([fermes]) ne reviennent pas. [visites] :
/// ce que [lireVisitesEncarts] a lu.
List<EncartFeed> encartsDuFeed({
  required List<SouvenirFeed> souvenirs,
  required DateTime maintenant,
  required Set<String> fermes,
  bool avecSuggestions = false,
  VisitesEncarts visites = (mesVisites: null, visitesDe: const {}),
}) {
  bool garde(EncartFeed e) => e.active && !fermes.contains(e.id);
  final donnees = DonneesEncarts(
    souvenirs: souvenirs,
    maintenant: maintenant,
    mesVisites: visites.mesVisites,
    visitesDe: visites.visitesDe,
  );
  final jour = maintenant.difference(DateTime(2024)).inDays;
  // Un peu au hasard : chaque jour, on essaie les statistiques en
  // commençant par une autre.
  final n = statistiquesFeed.length;
  final stats = [
    for (var i = 0; i < n; i++) ?statistiquesFeed[(jour + i) % n](donnees),
  ].where(garde).take(2).toList();
  final astuces = astucesFeed.where(garde).toList();
  final astuce = astuces.isEmpty ? null : astuces[jour % astuces.length];
  return [
    if (avecSuggestions)
      const EncartFeed(id: 'suggestions', genre: GenreEncart.suggestions),
    if (stats.isNotEmpty) stats.first,
    ?astuce,
    ...stats.skip(1),
  ];
}

/// Les encarts qu'on fait glisser de côté à la place du [k]-ième de
/// [encarts] (2026-12-03) : le sien d'abord, puis les autres statistiques
/// et l'astuce, à tour de rôle, dans les deux sens. Les suggestions
/// restent seules : leurs personnes défilent déjà de côté.
List<EncartFeed> encartsAGlisser(List<EncartFeed> encarts, int k) {
  final encart = encarts[k];
  if (encart.genre == GenreEncart.suggestions) return [encart];
  final autres = [
    for (final e in encarts)
      if (e.genre != GenreEncart.suggestions) e,
  ];
  final i = autres.indexOf(encart);
  return [...autres.skip(i), ...autres.take(i)];
}

// --- Ce qui a été fermé ----------------------------------------------------

/// Les encarts fermés sur cet appareil. Une erreur de lecture vaut
/// « aucun » : au pire, un encart revient.
abstract interface class MemoireEncarts {
  Future<Set<String>> fermes();

  Future<void> fermer(String id);
}

/// [MemoireEncarts] gardée localement, via `shared_preferences`.
class MemoireEncartsPreferences implements MemoireEncarts {
  static const String _cle = 'encarts_feed_fermes';

  @override
  Future<Set<String>> fermes() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return {...?prefs.getStringList(_cle)};
    } catch (_) {
      return {};
    }
  }

  @override
  Future<void> fermer(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_cle, [...?prefs.getStringList(_cle), id]);
    } catch (_) {
      // Pas de stockage : l'encart reviendra au prochain lancement.
    }
  }
}
