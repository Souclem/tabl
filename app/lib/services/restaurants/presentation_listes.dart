import '../carte/noms_villes.dart';
import '../carte/pays_du_monde.dart';
import '../carte/presentation_carte.dart';
import '../recherche_texte.dart';
import 'categories_lieu.dart';
import 'liste_restaurants.dart';
import 'type_cuisine.dart';
import '../../l10n/textes.dart';
import '../stockage/photos_legeres.dart';

/// La couverture d'une liste : trois adresses de photos au plus, la grande
/// en premier. D'abord celles que son auteur a choisies ([choisies] :
/// chemin → adresse, pour celles que je peux voir) ; puis la photo la plus
/// aimée de chaque adresse, une seule par restaurant — une publication à
/// dix photos n'en prend pas trois.
List<String> couvertureDe(
  ListeRestaurants liste,
  Map<String, AdresseDeListe> adresses, {
  Map<String, String> choisies = const {},
  bool petite = false,
}) {
  // Petite (la carte d'une liste) : les miniatures quand elles existent ;
  // en grand (l'en-tête de sa page), les photos.
  String? choisie(String chemin) => petite
      ? choisies[cheminVignette(chemin)] ?? choisies[chemin]
      : choisies[chemin];
  final photos = <String>{
    for (final chemin in liste.couverture) ?choisie(chemin),
    ...photosLesPlusAimees(liste.restaurants, adresses, petite: petite),
  };
  return photos.take(photosMaxCouverture).toList();
}

/// La photo la plus aimée de chaque adresse de [restaurants] qui en a une
/// (une seule par restaurant), les plus aimées d'abord, l'ordre de la
/// liste à égalité. Les couvertures des listes et de l'Enregistrement.
List<String> photosLesPlusAimees(
  List<RestaurantDeListe> restaurants,
  Map<String, AdresseDeListe> adresses, {
  bool petite = false,
}) {
  final avecPhoto = [
    for (final r in restaurants)
      if (adresses[r.restaurantId] case final a? when a.photoUrl != null) a,
  ];
  final rang = {for (final (i, a) in avecPhoto.indexed) a: i};
  avecPhoto.sort((a, b) {
    final ecart = b.jaime.compareTo(a.jaime);
    return ecart != 0 ? ecart : rang[a]!.compareTo(rang[b]!);
  });
  return [
    for (final a in avecPhoto)
      petite ? a.vignetteUrl ?? a.photoUrl! : a.photoUrl!,
  ];
}

/// La note d'une adresse : celle de l'auteur de la liste (« Votre note »,
/// « Note de Léa »), la moyenne de ses visites ; s'il n'a rien noté, celle
/// de mes abonnements (« Note 2026 »), comme dans l'Explorer. `null` :
/// personne n'a noté.
({double note, String titre})? noteAdresse(
  AdresseDeListe adresse, {
  required String? pseudoAuteur,
}) {
  final sienne = noteSurCinq(adresse.ressentis);
  if (sienne != null) {
    return (
      note: sienne,
      titre: pseudoAuteur == null ? tr.votreNote : tr.noteDe(pseudoAuteur),
    );
  }
  return noteDesRessentis(
    adresse.ressentisProches,
    adresse.datesRessentisProches,
  );
}

/// « 5 proches » ; `null` : aucun de mes abonnements n'y est allé.
String? prochesAdresse(AdresseDeListe adresse) => switch (adresse.proches) {
  0 => null,
  1 => tr.n1Proche,
  final n => tr.prochesProches(n),
};

/// Sous le nom d'une adresse : « Brasserie · Liège » ; dans la liste d'une
/// ville ou d'un type, ce que son titre ne dit pas déjà.
String detailAdresse(
  RestaurantDeListe r, {
  bool avecCuisine = true,
  bool avecVille = true,
}) {
  final cuisine = r.categories.isEmpty
      ? ''
      : libelleCategorie(r.categories.first);
  final ville = nomVilleLisible(r.ville.trim());
  final morceaux = [
    if (avecCuisine && cuisine.isNotEmpty) cuisine,
    if (avecVille && ville.isNotEmpty) ville,
  ];
  // Rien d'autre à dire : mieux vaut répéter que laisser un vide.
  return morceaux.isEmpty
      ? (cuisine.isNotEmpty ? cuisine : ville)
      : morceaux.join(' · ');
}

/// Les façons de ranger les adresses d'une liste ; [ordre] : celui qu'a
/// choisi son auteur, ou les dernières enregistrées d'abord dans mon
/// Enregistrement.
enum TriListe {
  ordre,
  note,
  alphabetique;

  String libelle({bool enregistrement = false}) => switch (this) {
    ordre => enregistrement ? tr.recents : tr.ordreDeLaListe,
    note => tr.mieuxNotes,
    alphabetique => tr.aAZ,
  };

  String description({bool enregistrement = false}) => switch (this) {
    ordre =>
      enregistrement
          ? tr.lesDernieresEnregistreesDAbord
          : tr.telQueLaListeEstRangee,
    note => tr.lesMieuxNoteesDAbord,
    alphabetique => tr.dansLOrdreAlphabetique,
  };
}

/// [restaurants] dans l'ordre de [tri] ; à égalité, et pour une adresse
/// sans note, l'ordre reçu.
List<RestaurantDeListe> trierAdresses(
  List<RestaurantDeListe> restaurants,
  TriListe tri,
  Map<String, AdresseDeListe> adresses,
) {
  if (tri == TriListe.ordre) return restaurants;
  final rang = {for (final (i, r) in restaurants.indexed) r: i};
  double note(RestaurantDeListe r) {
    final a = adresses[r.restaurantId];
    return a == null ? 0 : noteAdresse(a, pseudoAuteur: null)?.note ?? 0;
  }

  return [...restaurants]..sort((a, b) {
    final ecart = tri == TriListe.note
        ? note(b).compareTo(note(a))
        : normaliserPourRecherche(
            a.nom,
          ).compareTo(normaliserPourRecherche(b.nom));
    return ecart != 0 ? ecart : rang[a]!.compareTo(rang[b]!);
  });
}

/// Les pastilles d'une liste toute faite : ses cuisines pour une ville, ses
/// villes pour une cuisine, des plus aux moins nombreuses. Vide s'il n'y
/// en a qu'une : elle ne trierait rien.
List<({String libelle, int nombre, bool Function(RestaurantDeListe) garde})>
pastillesDeListe(
  List<RestaurantDeListe> restaurants, {
  required bool parCuisine,
}) {
  String? cle(RestaurantDeListe r) {
    if (!parCuisine) {
      final ville = nomVilleLisible(r.ville.trim());
      return ville.isEmpty ? null : ville;
    }
    return typeDeCuisine(r.categories)?.libelle;
  }

  final nombres = <String, int>{};
  for (final r in restaurants) {
    final c = cle(r);
    if (c != null) nombres[c] = (nombres[c] ?? 0) + 1;
  }
  if (nombres.length < 2) return const [];
  final ordre = nombres.keys.toList();
  final tries = [...ordre]
    ..sort((a, b) {
      final ecart = nombres[b]!.compareTo(nombres[a]!);
      return ecart != 0 ? ecart : ordre.indexOf(a) - ordre.indexOf(b);
    });
  return [
    for (final c in tries)
      (libelle: c, nombre: nombres[c]!, garde: (r) => cle(r) == c),
  ];
}

/// [nom] répond-il à ce qu'on cherche dans l'onglet Listes ?
bool repondALaRecherche(String recherche, String nom) =>
    normaliserPourRecherche(
      nom,
    ).contains(normaliserPourRecherche(recherche.trim()));

/// Une liste par ville ou par cuisine telle qu'elle se montre.
class ListeParRegle {
  const ListeParRegle({
    required this.regle,
    required this.restaurants,
    this.enregistree,
  });

  final RegleListe regle;
  final List<RestaurantDeListe> restaurants;

  /// Sa ligne en base, une fois que son auteur l'a touchée ; `null` : la
  /// règle seule, rangée des mieux notées aux autres.
  final ListeRestaurants? enregistree;

  bool get publique => enregistree?.publique ?? true;
}

/// Ses restaurants : ceux que son auteur a rangés (de la règle ou ajoutés
/// à la main), puis les nouveaux de la règle ; jamais ceux qu'il a
/// retirés, même s'il y retourne.
List<RestaurantDeListe> restaurantsParRegle(
  List<RestaurantDeListe> deLaRegle,
  ListeRestaurants? enregistree,
) {
  if (enregistree == null) return deLaRegle;
  final retires = {for (final r in enregistree.retraits) r.restaurantId};
  final ranges = [
    for (final r in enregistree.restaurants)
      if (!retires.contains(r.restaurantId)) r,
  ];
  final dedans = {for (final r in ranges) r.restaurantId};
  return [
    ...ranges,
    for (final r in deLaRegle)
      if (!dedans.contains(r.restaurantId) && !retires.contains(r.restaurantId))
        r,
  ];
}

/// Les listes d'un [genre], telles qu'elles se montrent : celles de la
/// règle ([deLaRegle], dans leur ordre), puis celles qui n'ont plus que
/// des ajouts à la main. Jamais une liste supprimée, ni une que son
/// auteur a masquée aux autres ([masquees]), ni une liste vide.
List<ListeParRegle> listesParRegle(
  GenreRegle genre,
  List<({String valeur, List<RestaurantDeListe> restaurants})> deLaRegle, {
  required Iterable<ListeRestaurants> enregistrees,
  Set<RegleListe> masquees = const {},
}) {
  final parRegle = {
    for (final l in enregistrees)
      if (l.regle case final regle? when regle.genre == genre) regle: l,
  };
  ListeParRegle? montree(
    RegleListe regle,
    List<RestaurantDeListe> restaurants,
  ) {
    final enregistree = parRegle[regle];
    if (enregistree?.supprimee ?? false) return null;
    if (masquees.contains(regle)) return null;
    final contenu = restaurantsParRegle(restaurants, enregistree);
    if (contenu.isEmpty) return null;
    return ListeParRegle(
      regle: regle,
      restaurants: contenu,
      enregistree: enregistree,
    );
  }

  final vues = {for (final d in deLaRegle) d.valeur};
  return [
    for (final d in deLaRegle)
      ?montree((genre: genre, valeur: d.valeur), d.restaurants),
    for (final MapEntry(key: regle) in parRegle.entries)
      if (!vues.contains(regle.valeur)) ?montree(regle, const []),
  ];
}

/// Mes listes par ville ou par cuisine supprimées, à rétablir.
List<ListeRestaurants> listesSupprimees(Iterable<ListeRestaurants> listes) => [
  for (final l in listes)
    if (l.regle != null && l.supprimee) l,
];

/// Le nom d'une liste par règle, dans la langue de chacun : sa ville, ou
/// le nom de sa cuisine.
String nomListeParRegle(RegleListe regle) => switch (regle.genre) {
  GenreRegle.ville => nomVilleLisible(regle.valeur),
  GenreRegle.cuisine =>
    TypeCuisine.values
            .where((t) => t.name == regle.valeur)
            .firstOrNull
            ?.libelle ??
        regle.valeur,
};

/// La photo d'une adresse dans une liste : celle de l'auteur de la liste
/// à cette adresse ; `null` : aucune.
/// La photo d'une adresse dans sa ligne (petite) : sa miniature, sinon
/// la photo.
String? imageAdresse(AdresseDeListe? adresse) =>
    adresse?.vignetteUrl ?? adresse?.photoUrl;

/// Une liste par ville trouvée par la recherche des listes : par le nom de
/// sa ville, ou par celui de son [pays] (« Belgique » : toutes les villes
/// belges), dans la langue de chacun comme en français.
bool villeRepondALaRecherche(
  String recherche,
  RegleListe regle, {
  String? pays,
}) =>
    repondALaRecherche(recherche, nomListeParRegle(regle)) ||
    (pays != null &&
        recherche.trim().isNotEmpty &&
        (repondALaRecherche(recherche, nomDuPays(pays)) ||
            repondALaRecherche(recherche, pays)));
