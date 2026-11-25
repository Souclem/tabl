/// Ce qu'on signale : une publication, un commentaire ou un compte.
///
/// Un signalement est un message d'« Aide et contact » de type
/// [TypeRetour.signalement], recopié dans la feuille de l'équipe comme les
/// autres : le texte ([texteSignalement]) dit quoi retrouver dans la base.
enum ObjetSignale {
  moment('Moment', 'ce moment'),
  commentaire('Commentaire', 'ce commentaire'),
  compte('Compte', 'ce compte');

  const ObjetSignale(this.libelle, this.designation);

  /// "Moment", pour l'équipe.
  final String libelle;

  /// "ce moment", dans « Signaler ce moment ».
  final String designation;
}

/// Pourquoi on signale : le choix de la feuille « Signaler ».
enum MotifSignalement {
  choquant('Contenu choquant ou inapproprié'),
  harcelement('Harcèlement ou propos haineux'),
  spam('Spam ou arnaque'),
  usurpation('Faux compte ou usurpation'),
  autre('Autre chose');

  const MotifSignalement(this.libelle);

  final String libelle;
}

/// Ce qu'on garde au plus d'un texte signalé : de quoi le reconnaître.
const longueurExtraitSignale = 300;

/// Le message envoyé à l'équipe : le motif, puis l'objet signalé avec son
/// identifiant en base et son auteur, puis un extrait de son texte.
///
/// ```
/// Signalement : Spam ou arnaque
/// Commentaire de bibo (0b9c…)
/// « Gagnez un iPhone »
/// ```
String texteSignalement({
  required ObjetSignale objet,
  required String id,
  required String pseudo,
  required MotifSignalement motif,
  String? extrait,
}) {
  final texte = extrait?.trim() ?? '';
  final court = texte.length > longueurExtraitSignale
      ? '${texte.substring(0, longueurExtraitSignale)}…'
      : texte;
  return [
    'Signalement : ${motif.libelle}',
    objet == ObjetSignale.compte
        ? 'Compte $pseudo ($id)'
        : '${objet.libelle} de $pseudo ($id)',
    if (court.isNotEmpty) '« $court »',
  ].join('\n');
}
