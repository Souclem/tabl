import '../restaurants/lieu_restaurant.dart';
import 'commentaire.dart';
import 'emotion.dart';
import 'personne_presente.dart';
import 'personne_qui_aime.dart';
import 'publication_service.dart';
import 'souvenir_feed.dart';
import '../stockage/photos_legeres.dart';

/// Les réactions d'un moment, telles que lues : leur nombre, la mienne
/// (son émoji, `null` : aucune), leur compte par émoji, et les personnes
/// à nommer.
typedef ReactionsMoment = ({
  int nombre,
  String? maReaction,
  Map<String, int> parEmoji,
  List<PersonneQuiAime> nommees,
});

/// Ce qu'un moment lu ajoute à sa ligne `souvenirs`, venu des requêtes
/// groupées qui la suivent (photos signées, réactions, commentaires…).
/// Tout est vide par défaut : un moment sans rien autour reste lisible.
class ComplementsMoments {
  const ComplementsMoments({
    this.urlParChemin = const {},
    this.reactions = const {},
    this.commentaires = const {},
    this.presents = const {},
    this.envies = const {},
    this.monVisage,
    this.rangs = const {},
  });

  /// Le lien signé de chaque chemin de photo (bucket `souvenirs`).
  final Map<String, String> urlParChemin;

  /// Par moment : le nombre de réactions, la mienne (son émoji), leur
  /// compte par émoji, et ceux à nommer.
  final Map<String, ReactionsMoment> reactions;

  final Map<String, List<Commentaire>> commentaires;
  final Map<String, List<PersonnePresente>> presents;

  /// Les restaurants que j'ai enregistrés.
  final Set<String> envies;

  /// Mon propre visage, pour l'ajouter à ceux qui aiment.
  final PersonneQuiAime? monVisage;

  /// Le rang de la visite de l'auteur à ce lieu (« 3ᵉ fois »).
  final Map<String, int> rangs;
}

/// La recette d'une ligne `souvenirs` lue avec `recettes(…)` : un objet
/// (une par moment), ou une liste selon ce que l'API déduit du lien.
Map<String, dynamic>? recetteDeLigne(Map<String, dynamic> ligne) =>
    switch (ligne['recettes']) {
      final Map<String, dynamic> r => r,
      final List<dynamic> l when l.isNotEmpty =>
        l.first as Map<String, dynamic>,
      _ => null,
    };

/// Les photos d'une recette, dans l'ordre : `photos`, ou la seule
/// `photo_url` d'une recette écrite avant qu'elle en ait plusieurs (ou
/// d'une seule photo).
List<String> cheminsRecette(Map<String, dynamic>? recette) {
  final photos = (recette?['photos'] as List?)?.cast<String>() ?? const [];
  if (photos.isNotEmpty) return photos;
  return [?recette?['photo_url'] as String?];
}

/// Les photos d'un moment après la principale, dans leur ordre.
List<String> autresCheminsDeLigne(Map<String, dynamic> ligne) => [
  for (final p in [
    ...?ligne['souvenirs_photos'] as List?,
  ]..sort((a, b) => (a['rang'] as int).compareTo(b['rang'] as int)))
    p['chemin'] as String,
];

/// Tous les chemins de photos à signer pour afficher ces moments : la
/// principale et sa miniature (celle d'une photo d'avant les miniatures
/// n'existe pas : la base ne la signe pas), les suivantes et celles de la
/// recette.
List<String> cheminsASigner(List<Map<String, dynamic>> lignes) => [
  for (final l in lignes) ...[
    ?l['photo_url'] as String?,
    if (l['photo_url'] case final String chemin) cheminVignette(chemin),
    ...autresCheminsDeLigne(l),
    ...cheminsRecette(recetteDeLigne(l)),
  ],
];

/// Un moment prêt à afficher, à partir de sa ligne `souvenirs` (lue avec
/// `restaurants(colonnesLieu)`, `recettes`, `souvenirs_photos` et
/// `profils`, depuis la table ou `fil_du_reseau`) et de ses compléments.
///
/// [urlProfil] : l'adresse de la miniature d'une photo de profil à partir
/// de son chemin (`urlPhotoProfil`), passée pour rester sans réseau.
SouvenirFeed souvenirDepuisLigne(
  Map<String, dynamic> l, {
  required String monId,
  required ComplementsMoments complements,
  required String? Function(String? chemin) urlProfil,
}) {
  final restaurant = l['restaurants'] as Map<String, dynamic>?;
  final auteur = l['profils'] as Map<String, dynamic>?;
  final hote = restaurant?['hote'] as Map<String, dynamic>?;
  final hoteId = restaurant?['hote_id'] as String?;
  final chemin = l['photo_url'] as String?;
  final recette = recetteDeLigne(l);
  final recetteTexte = (recette?['texte'] as String?)?.trim();
  final id = l['id'] as String;
  final urls = complements.urlParChemin;
  final reactions =
      complements.reactions[id] ??
      (
        nombre: 0,
        maReaction: null,
        parEmoji: const <String, int>{},
        nommees: const <PersonneQuiAime>[],
      );
  final commentaires = complements.commentaires[id] ?? const <Commentaire>[];
  return SouvenirFeed(
    id: id,
    photoUrl: chemin == null ? null : urls[chemin],
    vignetteUrl: chemin == null ? null : urls[cheminVignette(chemin)],
    legende: l['legende'] as String?,
    // « Chez vous », « Chez Léa », « Chez Emma », « Bibo ».
    restaurantNom: libelleLieu(
      genre: GenreLieu.depuisBase(
        restaurant?['genre'] as String?,
        prive: restaurant?['prive'] == true,
      ),
      nom: restaurant?['nom'] as String? ?? '',
      hotePseudo: hote?['pseudo'] as String?,
      hoteEstMoi: hoteId != null && hoteId == monId,
      auteurPseudo: auteur?['pseudo'] as String?,
      auteurEstMoi: l['auteur_id'] == monId,
    ),
    ville: restaurant?['ville'] as String? ?? '',
    moment: l['moment'] as String? ?? '',
    dateVisite: DateTime.parse(l['date_visite'] as String),
    auteurPseudo: auteur?['pseudo'] as String? ?? '',
    nombreReactions: reactions.nombre,
    maReaction: reactions.maReaction,
    reactionsParEmoji: reactions.parEmoji,
    nombreCommentaires: commentaires.length,
    derniersCommentaires: commentairesEnApercu(commentaires),
    notes: notesDepuisBase(l['notes']),
    rangVisite: complements.rangs[id],
    emotion: Emotion.depuisEmoji(l['emotion'] as String?),
    premieresReactions: reactions.nommees,
    monVisage: complements.monVisage,
    presents: complements.presents[id] ?? const [],
    categories:
        (restaurant?['categories'] as List?)?.cast<String>() ?? const [],
    impressions: (l['impressions'] as List?)?.cast<String>() ?? const [],
    estAMoi: l['auteur_id'] == monId,
    audienceRestreinte:
        l['auteur_id'] == monId && l['visibilite'] != 'tout_le_monde',
    restaurantId: l['restaurant_id'] as String?,
    auteurId: l['auteur_id'] as String?,
    auteurPhotoUrl: urlProfil(auteur?['photo_url'] as String?),
    estEnvie: complements.envies.contains(l['restaurant_id']),
    autresPhotosUrls: [for (final c in autresCheminsDeLigne(l)) ?urls[c]],
    estSouvenir: l['est_souvenir'] as bool? ?? false,
    jourConnu: l['jour_connu'] as bool? ?? true,
    lieuPersonnel: restaurant?['prive'] as bool? ?? false,
    hoteId: hoteId,
    hotePseudo: hote?['pseudo'] as String?,
    jeSuisLHote: hoteId != null && hoteId == monId,
    hotePhotoUrl: urlProfil(hote?['photo_url'] as String?),
    recetteTexte: recetteTexte == null || recetteTexte.isEmpty
        ? null
        : recetteTexte,
    recettePhotosUrls: [for (final c in cheminsRecette(recette)) ?urls[c]],
  );
}
