import 'package:shared_preferences/shared_preferences.dart';

import '../souvenirs/journal_profil.dart';
import '../souvenirs/presentation_souvenir.dart';
import '../souvenirs/souvenir_feed.dart';
import 'suggestions_feed.dart';

// LES ENCARTS DU FEED — tous ici.
//
// De temps en temps, entre deux publications, le Feed glisse un encart :
// des personnes à suivre, une petite statistique sur les personnes que
// l'on suit, ou une astuce qui explique l'app.
//
// - Ajouter une astuce : une ligne dans [astucesFeed].
// - En retirer une : supprimer sa ligne, ou `active: false` pour la garder
//   de côté.
// - Ajouter une statistique : une fonction dans [statistiquesFeed], qui lit
//   les moments du Feed et rend un encart, ou `null` quand elle n'a rien à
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
    this.titre = '',
    this.texte = '',
    this.emoji,
    this.libelleAction,
    this.action,
    this.personnes = const [],
    this.souvenir,
    this.active = true,
  });

  /// Stable : un encart fermé (✕) ne revient plus. Celui d'une
  /// statistique contient sa semaine ou son mois : il revient avec la
  /// suivante.
  final String id;
  final GenreEncart genre;
  final String titre;
  final String texte;

  /// À gauche, quand l'encart ne parle de personne.
  final String? emoji;

  final String? libelleAction;
  final ActionEncart? action;

  /// Les personnes dont il parle (leurs photos à gauche).
  final List<PersonneEncart> personnes;

  /// Le moment d'où vient une statistique : son auteur
  /// ([ActionEncart.profil]) ou son restaurant ([ActionEncart.restaurant]).
  final SouvenirFeed? souvenir;

  /// `false` : gardée de côté, jamais montrée.
  final bool active;
}

// --- Les astuces -----------------------------------------------------------

/// Une par jour, à tour de rôle (voir [encartsDuFeed]).
const astucesFeed = <EncartFeed>[
  EncartFeed(
    id: 'astuce_constellation',
    genre: GenreEncart.astuce,
    emoji: '✨',
    titre: 'Vos adresses, dans le ciel',
    texte:
        'Dans Explorer, la Constellation fait une étoile de chaque '
        'restaurant où vous êtes allé.',
    libelleAction: 'Voir ma Constellation',
    action: ActionEncart.maCarte,
  ),
  EncartFeed(
    id: 'astuce_envies',
    genre: GenreEncart.astuce,
    emoji: '🔖',
    titre: 'Une adresse à garder ?',
    texte:
        'Touchez le marque-page d’une publication : le restaurant rejoint '
        'vos Envies, dans Explorer.',
  ),
  EncartFeed(
    id: 'astuce_souvenirs',
    genre: GenreEncart.astuce,
    emoji: '📸',
    titre: 'Vos repas d’avant Tabl',
    texte:
        'Depuis votre profil, ajoutez vos repas passés à partir de vos '
        'photos. Ils restent sur votre profil.',
  ),
  EncartFeed(
    id: 'astuce_listes',
    genre: GenreEncart.astuce,
    emoji: '📝',
    titre: 'Vos adresses, en listes',
    texte:
        'Sur votre profil, l’onglet Listes range vos restaurants comme '
        'vous l’entendez.',
  ),
  EncartFeed(
    id: 'astuce_personnes',
    genre: GenreEncart.astuce,
    emoji: '👋',
    titre: 'Plus de monde à table',
    texte: 'Le Feed se remplit avec les personnes que vous suivez.',
    libelleAction: 'Trouver des personnes',
    action: ActionEncart.trouverDesPersonnes,
  ),
  // L'import depuis TikTok n'existe pas encore : à activer avec lui.
  EncartFeed(
    id: 'astuce_tiktok',
    genre: GenreEncart.astuce,
    emoji: '🎬',
    titre: 'Vu sur TikTok ?',
    texte:
        'Partagez la vidéo d’un restaurant vers Tabl : il rejoint vos '
        'Envies.',
    active: false,
  ),
];

// --- Les statistiques ------------------------------------------------------

/// Lit les moments du Feed (seulement ceux qu'on a le droit de voir : rien
/// de plus n'est révélé) et rend un encart, ou `null`.
typedef StatistiqueFeed =
    EncartFeed? Function(List<SouvenirFeed> souvenirs, DateTime maintenant);

/// Dans l'ordre où elles passent ; deux au plus par Feed.
const statistiquesFeed = <StatistiqueFeed>[
  decouvertesDeLaSemaine,
  adresseQuiALaCote,
];

/// « Cette semaine, Léa a découvert 3 adresses » : la personne suivie qui
/// est allée dans le plus de restaurants ces 7 derniers jours (2 au
/// moins).
EncartFeed? decouvertesDeLaSemaine(
  List<SouvenirFeed> souvenirs,
  DateTime maintenant,
) {
  final adresses = <String, List<SouvenirFeed>>{};
  for (final s in souvenirs) {
    final auteur = s.auteurId;
    if (auteur == null || !_compte(s, maintenant, const Duration(days: 7))) {
      continue;
    }
    final siens = adresses.putIfAbsent(auteur, () => []);
    if (!siens.any((v) => cleRestaurant(v) == cleRestaurant(s))) siens.add(s);
  }
  final top = _plusGrand(adresses.values);
  if (top == null || top.length < 2) return null;
  final s = top.first;
  return EncartFeed(
    id: 'stat_decouvertes_${s.auteurId}_${_semaine(maintenant)}',
    genre: GenreEncart.statistique,
    titre:
        'Cette semaine, ${s.auteurPseudo} a découvert '
        // Insécable : le nombre ne reste pas seul en bout de ligne.
        '${pluriel(top.length, 'adresse').replaceFirst(' ', '\u00A0')}',
    texte: listeDeNoms([for (final v in top) v.restaurantNom]),
    libelleAction: 'Voir son profil',
    action: ActionEncart.profil,
    personnes: [(pseudo: s.auteurPseudo, photoUrl: s.auteurPhotoUrl)],
    souvenir: s,
  );
}

/// « Le Comptoir a la cote » : un restaurant où au moins deux personnes
/// suivies ont mangé ces 30 derniers jours.
EncartFeed? adresseQuiALaCote(
  List<SouvenirFeed> souvenirs,
  DateTime maintenant,
) {
  final visites = <String, List<SouvenirFeed>>{};
  for (final s in souvenirs) {
    if (s.auteurId == null ||
        !_compte(s, maintenant, const Duration(days: 30))) {
      continue;
    }
    final ici = visites.putIfAbsent(cleRestaurant(s), () => []);
    if (!ici.any((v) => v.auteurId == s.auteurId)) ici.add(s);
  }
  final top = _plusGrand(visites.values);
  if (top == null || top.length < 2) return null;
  final s = top.first;
  return EncartFeed(
    id: 'stat_cote_${cleRestaurant(s)}_${maintenant.year}_${maintenant.month}',
    genre: GenreEncart.statistique,
    titre: '${s.restaurantNom} a la cote',
    texte:
        '${listeDeNoms([for (final v in top) v.auteurPseudo])} y ont mangé '
        'ce mois-ci.',
    libelleAction: 'Voir le restaurant',
    action: ActionEncart.restaurant,
    personnes: [
      for (final v in top.take(3))
        (pseudo: v.auteurPseudo, photoUrl: v.auteurPhotoUrl),
    ],
    souvenir: s,
  );
}

/// Un repas d'une personne suivie, dans un restaurant (jamais un lieu
/// personnel ni un souvenir), pris dans les [periode] passées.
bool _compte(SouvenirFeed s, DateTime maintenant, Duration periode) {
  if (s.estAMoi || s.lieuPersonnel || s.estSouvenir) return false;
  final ecart = maintenant.difference(s.dateVisite);
  return !ecart.isNegative && ecart <= periode;
}

/// La plus longue liste ; à égalité, la première rencontrée (le Feed est
/// du plus récent au plus ancien).
List<SouvenirFeed>? _plusGrand(Iterable<List<SouvenirFeed>> listes) {
  List<SouvenirFeed>? top;
  for (final l in listes) {
    if (top == null || l.length > top.length) top = l;
  }
  return top;
}

int _semaine(DateTime jour) => jour.difference(DateTime(2024)).inDays ~/ 7;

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
/// autre statistique. Ceux fermés ([fermes]) ne reviennent pas.
List<EncartFeed> encartsDuFeed({
  required List<SouvenirFeed> souvenirs,
  required DateTime maintenant,
  required Set<String> fermes,
  bool avecSuggestions = false,
}) {
  bool garde(EncartFeed e) => e.active && !fermes.contains(e.id);
  final stats = [
    for (final statistique in statistiquesFeed)
      ?statistique(souvenirs, maintenant),
  ].where(garde).take(2).toList();
  final astuces = astucesFeed.where(garde).toList();
  final jour = maintenant.difference(DateTime(2024)).inDays;
  final astuce = astuces.isEmpty ? null : astuces[jour % astuces.length];
  return [
    if (avecSuggestions)
      const EncartFeed(id: 'suggestions', genre: GenreEncart.suggestions),
    if (stats.isNotEmpty) stats.first,
    ?astuce,
    ...stats.skip(1),
  ];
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
