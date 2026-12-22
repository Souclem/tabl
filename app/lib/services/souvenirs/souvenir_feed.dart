import 'commentaire.dart';
import 'emotion.dart';
import 'personne_presente.dart';
import 'personne_qui_aime.dart';
import 'reactions.dart';

/// Un souvenir tel qu'affiché dans le Feed — déjà résolu et prêt à
/// afficher (l'URL de la photo est une URL signée, pas le chemin brut du
/// bucket) : l'écran n'a aucune requête à faire, juste à afficher.
class SouvenirFeed {
  const SouvenirFeed({
    required this.id,
    required this.photoUrl,
    this.vignetteUrl,
    required this.legende,
    required this.restaurantNom,
    required this.ville,
    required this.moment,
    required this.dateVisite,
    required this.auteurPseudo,
    required this.nombreReactions,
    this.maReaction,
    this.reactionsParEmoji = const {},
    required this.nombreCommentaires,
    this.emotion,
    this.premieresReactions = const [],
    this.monVisage,
    this.presents = const [],
    this.categories = const [],
    this.impressions = const [],
    this.estAMoi = false,
    this.audienceRestreinte = false,
    this.restaurantId,
    this.estEnvie = false,
    this.auteurPhotoUrl,
    this.auteurId,
    this.autresPhotosUrls = const [],
    this.estSouvenir = false,
    this.jourConnu = true,
    this.lieuPersonnel = false,
    this.hoteId,
    this.hotePseudo,
    this.hotePhotoUrl,
    this.jeSuisLHote = false,
    this.recetteTexte,
    this.recettePhotosUrls = const [],
    this.notes = const {},
    this.rangVisite,
    this.derniersCommentaires = const [],
  });

  final String id;

  /// L'auteur, pour ouvrir son profil.
  final String? auteurId;

  /// `null` si le souvenir n'a pas de photo, ou si l'URL n'a pas pu être
  /// résolue (fichier introuvable côté bucket).
  final String? photoUrl;

  /// La miniature de [photoUrl] (≈ 600 px, quelques dizaines de Ko), pour
  /// là où la photo est petite (l'album, les listes) ; `null` : une photo
  /// d'avant les miniatures, on charge la grande.
  final String? vignetteUrl;

  /// Ce qu'une petite place charge : la miniature, sinon la photo.
  String? get photoPetite => vignetteUrl ?? photoUrl;

  final String? legende;

  /// Vide : publié sans restaurant (2026-12-22), sur aucune carte.
  final String restaurantNom;

  /// Publié sans restaurant : ni identifiant, ni nom (un restaurant
  /// illisible garde son identifiant).
  bool get sansLieu => restaurantId == null && restaurantNom.isEmpty;
  final String ville;

  /// `'matin'`, `'midi'` ou `'soir'`, tel qu'enregistré en base.
  final String moment;

  final DateTime dateVisite;
  final String auteurPseudo;

  final int nombreReactions;

  /// L'émoji que j'ai donné à ce moment (voir `emojisReaction`) ; `null` :
  /// je n'ai pas réagi.
  final String? maReaction;

  /// `true` si le compte courant a réagi à ce souvenir.
  bool get jaiReagi => maReaction != null;

  /// Les réactions comptées par émoji (« 🔥 » : 4) ; leur somme est
  /// [nombreReactions].
  final Map<String, int> reactionsParEmoji;

  /// Les émojis de la ligne des réactions : les plus donnés, le mien
  /// compté comme les autres (le bouton le montre déjà, seul). Des
  /// réactions sans détail par émoji (une liste gardée par une version
  /// d'avant) : celui des anciens j'aime.
  List<String> get emojisAffiches => reactionsParEmoji.isEmpty
      ? [if (nombreReactions > 0) maReaction ?? emojiReactionParDefaut]
      : emojisEnTete(reactionsParEmoji);

  final int nombreCommentaires;

  /// `null` pour un souvenir publié avant l'introduction de ce champ.
  final Emotion? emotion;

  /// Les personnes nommées parmi celles qui ont aimé (au plus 3, celles
  /// que je suis d'abord, jamais moi : voir [personnesNommees]) — pour
  /// la phrase "Martin, Sarah et 12 autres ont aimé" plutôt qu'un
  /// chiffre brut, et leur tête à côté.
  final List<PersonneQuiAime> premieresReactions;

  /// Ma tête, en tête de celles qui ont aimé quand j'aime ce moment —
  /// aussitôt le geste fait, sans attendre le réseau.
  final PersonneQuiAime? monVisage;

  /// Les personnes taguées comme présentes lors de ce moment.
  final List<PersonnePresente> presents;

  /// Catégories du restaurant, telles que l'annuaire les fournit (en
  /// anglais : "Italian Restaurant") — à traduire avec
  /// `libelleCategorie` pour l'affichage.
  final List<String> categories;

  /// Ce qui ressort ("Assiette · Exceptionnelle", "Service · Attentionné"...),
  /// affiché en pastilles sous la légende.
  final List<String> impressions;

  /// `true` si le compte courant est l'auteur — sert au CTA "+ Instant"
  /// (megaprompt Bloc 2, règle 3 : owner only, les autres ne le voient
  /// jamais).
  final bool estAMoi;

  /// `true` si l'audience n'est pas "Tout le monde" — n'est renseigné
  /// que pour ses propres publications (l'audience des autres ne nous
  /// regarde pas), pour le petit cadenas à côté de la date.
  final bool audienceRestreinte;

  final String? restaurantId;

  /// Photo de profil de l'auteur, `null` s'il n'en a pas.
  final String? auteurPhotoUrl;

  /// Le restaurant est dans mes envies ("Enregistrer").
  final bool estEnvie;

  /// Les photos après la principale ([photoUrl]), dans leur ordre — un
  /// souvenir en garde jusqu'à 10 en tout.
  final List<String> autresPhotosUrls;

  /// Un repas passé, ajouté après coup : jamais dans le Feed.
  final bool estSouvenir;

  /// `false` : seuls le mois et l'année sont connus ([dateVisite] est
  /// alors le 1er du mois).
  final bool jourConnu;

  /// Un lieu personnel (« Chez mes parents ») : rien à ouvrir, pas de
  /// page de restaurant.
  final bool lieuPersonnel;

  /// Chez une personne de Tabl : son profil et sa photo ([restaurantNom]
  /// dit déjà « Chez Emma »). Jamais d'adresse.
  final String? hoteId;
  final String? hotePseudo;
  final String? hotePhotoUrl;

  /// Le moment a été publié chez moi : je peux retirer mon nom du lieu.
  final bool jeSuisLHote;

  /// La recette d'un repas fait chez soi ou chez quelqu'un : son texte, et
  /// ses photos, dans l'ordre (liens signés, prêts à afficher).
  final String? recetteTexte;
  final List<String> recettePhotosUrls;

  /// Je suis tagué sur le moment d'un autre : je peux m'en retirer.
  bool get jeSuisTague => !estAMoi && presents.any((p) => p.estMoi);

  bool get aUneRecette => recetteTexte != null || recettePhotosUrls.isNotEmpty;

  /// Les étoiles de l'auteur (`souvenirs.notes`) : les catégories, puis
  /// les plats sous leur clé `plat:<nom>`. Vide : rien de noté.
  final Map<String, int> notes;

  /// La combientième fois l'auteur mange dans ce restaurant (1 : la
  /// découverte), parmi ses moments que je peux voir ; `null` hors
  /// restaurant ou quand on ne le sait pas.
  final int? rangVisite;

  /// Les commentaires montrés sous la publication (voir
  /// [commentairesEnApercu]) ; vide : aucun commentaire.
  final List<Commentaire> derniersCommentaires;

  /// Le même moment, avec ses commentaires tels qu'on vient de les lire :
  /// leur nombre et ceux montrés en aperçu changent ensemble.
  SouvenirFeed avecCommentaires(List<Commentaire> commentaires) => copierAvec(
    nombreCommentaires: commentaires.length,
    derniersCommentaires: commentairesEnApercu(commentaires),
  );

  /// Le même moment, mon j'aime posé sur l'un des commentaires montrés
  /// (ou retiré), avant la réponse du réseau.
  SouvenirFeed avecJaimeCommentaire(
    String commentaireId, {
    required bool aimer,
  }) => copierAvec(
    derniersCommentaires: apresJaimeCommentaire(
      derniersCommentaires,
      commentaireId,
      aimer: aimer,
    ),
  );

  /// Le même moment, ma réaction devenue [emoji] (`null` : retirée) : la
  /// réaction, les émojis et le compteur changent ensemble. La seule règle
  /// d'une réaction affichée avant la réponse du réseau, sur une
  /// publication comme sur un moment agrandi.
  SouvenirFeed avecReaction(String? emoji) {
    final avant = maReaction;
    if (avant == emoji) return this;
    return copierAvec(
      maReaction: () => emoji,
      nombreReactions:
          nombreReactions + (emoji != null ? 1 : 0) - (avant != null ? 1 : 0),
      reactionsParEmoji: reactionsApresChangement(
        // Des réactions sans détail par émoji : celles d'avant, en 😍.
        reactionsParEmoji.isEmpty && nombreReactions > 0
            ? {emojiReactionParDefaut: nombreReactions}
            : reactionsParEmoji,
        avant: avant,
        apres: emoji,
      ),
    );
  }

  /// Nouvelle instance avec certains champs remplacés — pour la mise à
  /// jour optimiste après une action (réagir, commenter), sans recharger
  /// tout le Feed.
  SouvenirFeed copierAvec({
    int? nombreReactions,
    String? Function()? maReaction,
    Map<String, int>? reactionsParEmoji,
    int? nombreCommentaires,
    List<PersonneQuiAime>? premieresReactions,
    bool? estEnvie,
    List<Commentaire>? derniersCommentaires,
  }) {
    return SouvenirFeed(
      id: id,
      photoUrl: photoUrl,
      vignetteUrl: vignetteUrl,
      legende: legende,
      restaurantNom: restaurantNom,
      ville: ville,
      moment: moment,
      dateVisite: dateVisite,
      auteurPseudo: auteurPseudo,
      nombreReactions: nombreReactions ?? this.nombreReactions,
      maReaction: maReaction == null ? this.maReaction : maReaction(),
      reactionsParEmoji: reactionsParEmoji ?? this.reactionsParEmoji,
      nombreCommentaires: nombreCommentaires ?? this.nombreCommentaires,
      emotion: emotion,
      premieresReactions: premieresReactions ?? this.premieresReactions,
      monVisage: monVisage,
      presents: presents,
      categories: categories,
      impressions: impressions,
      estAMoi: estAMoi,
      audienceRestreinte: audienceRestreinte,
      restaurantId: restaurantId,
      auteurId: auteurId,
      estEnvie: estEnvie ?? this.estEnvie,
      auteurPhotoUrl: auteurPhotoUrl,
      autresPhotosUrls: autresPhotosUrls,
      estSouvenir: estSouvenir,
      jourConnu: jourConnu,
      lieuPersonnel: lieuPersonnel,
      hoteId: hoteId,
      hotePseudo: hotePseudo,
      hotePhotoUrl: hotePhotoUrl,
      jeSuisLHote: jeSuisLHote,
      recetteTexte: recetteTexte,
      recettePhotosUrls: recettePhotosUrls,
      notes: notes,
      rangVisite: rangVisite,
      derniersCommentaires: derniersCommentaires ?? this.derniersCommentaires,
    );
  }
}
