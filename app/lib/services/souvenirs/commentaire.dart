/// Un commentaire sur un souvenir, ou une réponse à un commentaire.
class Commentaire {
  const Commentaire({
    required this.id,
    required this.texte,
    required this.creeLe,
    required this.auteurPseudo,
    required this.estLeMien,
    this.auteurId,
    this.auteurPhotoUrl,
    this.parentId,
    this.nombreJaime = 0,
    this.jaiAime = false,
  });

  final String id;
  final String texte;
  final DateTime creeLe;

  /// Pour ouvrir son profil.
  final String? auteurId;
  final String auteurPseudo;

  /// Miniature de sa photo de profil, `null` s'il n'en a pas.
  final String? auteurPhotoUrl;

  /// `true` si le compte courant en est l'auteur — permet à l'écran de
  /// n'afficher l'action "supprimer" que sur ses propres commentaires.
  final bool estLeMien;

  /// Le commentaire auquel celui-ci répond ; `null` : il répond au
  /// moment lui-même. Un seul niveau : jamais la réponse d'une réponse.
  final String? parentId;

  final int nombreJaime;

  /// `true` si le compte courant l'a aimé.
  final bool jaiAime;

  /// Le commentaire d'où part son fil : lui-même, ou celui auquel il
  /// répond. Répondre à une réponse, c'est répondre à ce fil.
  String get filId => parentId ?? id;

  Commentaire copierAvec({int? nombreJaime, bool? jaiAime, String? texte}) =>
      Commentaire(
        id: id,
        texte: texte ?? this.texte,
        creeLe: creeLe,
        auteurPseudo: auteurPseudo,
        estLeMien: estLeMien,
        auteurId: auteurId,
        auteurPhotoUrl: auteurPhotoUrl,
        parentId: parentId,
        nombreJaime: nombreJaime ?? this.nombreJaime,
        jaiAime: jaiAime ?? this.jaiAime,
      );
}

/// Un commentaire et les réponses qu'il a reçues.
class FilCommentaire {
  const FilCommentaire({required this.commentaire, this.reponses = const []});

  final Commentaire commentaire;

  /// De la plus ancienne à la plus récente.
  final List<Commentaire> reponses;
}

/// Les commentaires d'un moment rangés en fils : chacun suivi de ses
/// réponses, les uns et les autres du plus ancien au plus récent (on
/// lit une conversation). Une réponse dont le commentaire n'est pas
/// là (supprimé entre-temps) n'est pas montrée.
List<FilCommentaire> filsDeCommentaires(List<Commentaire> commentaires) {
  int parDate(Commentaire a, Commentaire b) => a.creeLe.compareTo(b.creeLe);
  final reponses = <String, List<Commentaire>>{};
  for (final c in commentaires) {
    final parent = c.parentId;
    if (parent != null) reponses.putIfAbsent(parent, () => []).add(c);
  }
  return [
    for (final c in [
      for (final c in commentaires)
        if (c.parentId == null) c,
    ]..sort(parDate))
      FilCommentaire(
        commentaire: c,
        reponses: (reponses[c.id] ?? <Commentaire>[])..sort(parDate),
      ),
  ];
}

/// Les commentaires après un j'aime donné ou retiré sur l'un d'eux
/// ([commentaireId]) : son compte suit, le reste ne bouge pas.
List<Commentaire> apresJaimeCommentaire(
  List<Commentaire> commentaires,
  String commentaireId, {
  required bool aimer,
}) => [
  for (final c in commentaires)
    if (c.id == commentaireId && c.jaiAime != aimer)
      c.copierAvec(
        jaiAime: aimer,
        nombreJaime: c.nombreJaime + (aimer ? 1 : -1),
      )
    else
      c,
];

/// La liste avec le nouveau [texte] de l'un de ses commentaires.
List<Commentaire> apresModificationCommentaire(
  List<Commentaire> commentaires,
  String commentaireId,
  String texte,
) => [
  for (final c in commentaires)
    if (c.id == commentaireId) c.copierAvec(texte: texte) else c,
];

/// Combien de commentaires une publication montre, avant qu'on les ouvre
/// tous (l'étiquette du Fil, 2026-12-07).
const nombreCommentairesEnApercu = 2;

/// Les commentaires montrés sous une publication, avant qu'on les ouvre
/// tous : les [nombreCommentairesEnApercu] plus récents de ceux qui
/// répondent au moment lui-même (une réponse seule, sans son fil, ne se
/// comprendrait pas), le plus ancien d'abord, comme dans la feuille.
/// Vide : aucun.
List<Commentaire> commentairesEnApercu(Iterable<Commentaire> commentaires) {
  final racines = [
    for (final c in commentaires)
      if (c.parentId == null) c,
  ]..sort((a, b) => a.creeLe.compareTo(b.creeLe));
  return racines.length <= nombreCommentairesEnApercu
      ? racines
      : racines.sublist(racines.length - nombreCommentairesEnApercu);
}

/// La personne nommée au début d'une réponse (« @léa merci ! », que
/// « Répondre » écrit tout seul) : la mention telle qu'écrite et le compte
/// de qui elle nomme, cherché parmi les auteurs de [commentaires] (ceux
/// du moment). `null` : pas de mention en tête, ou personne de ce nom ici.
({String mention, String id, String pseudo})? mentionEnTete(
  String texte,
  List<Commentaire> commentaires,
) {
  if (!texte.startsWith('@')) return null;
  ({String mention, String id, String pseudo})? trouvee;
  for (final c in commentaires) {
    final id = c.auteurId;
    final pseudo = c.auteurPseudo;
    if (id == null || pseudo.isEmpty) continue;
    final mention = '@$pseudo';
    if (!texte.startsWith(mention)) continue;
    // Le pseudo entier : « @léa » ne nomme pas « léandre ».
    final apres = texte.length > mention.length ? texte[mention.length] : ' ';
    if (RegExp(r'[\p{L}\p{N}_.]', unicode: true).hasMatch(apres)) continue;
    if (trouvee == null || mention.length > trouvee.mention.length) {
      trouvee = (mention: mention, id: id, pseudo: pseudo);
    }
  }
  return trouvee;
}
