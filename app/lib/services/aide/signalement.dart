import '../../l10n/textes.dart';

/// Ce qu'on signale : une publication, un commentaire ou un compte.
///
/// Un signalement est un message d'« Aide et contact » de type
/// [TypeRetour.signalement], recopié dans la feuille de l'équipe comme les
/// autres : le texte ([texteSignalement]) dit quoi retrouver dans la base.
enum ObjetSignale {
  moment('Moment'),
  commentaire('Commentaire'),
  compte('Compte');

  const ObjetSignale(this.libelle);

  /// "ce moment", dans « Signaler ce moment ».
  String get designation => switch (this) {
    moment => tr.ceMoment,
    commentaire => tr.ceCommentaire,
    compte => tr.ceCompte,
  };

  /// "Moment", pour l'équipe.
  final String libelle;
}

/// Pourquoi on signale : le choix de la feuille « Signaler ».
enum MotifSignalement {
  choquant,
  harcelement,
  spam,
  usurpation,
  autre;

  String get libelle => switch (this) {
    choquant => tr.contenuChoquantOuInapproprie,
    harcelement => tr.harcelementOuProposHaineux,
    spam => tr.spamOuArnaque,
    usurpation => tr.fauxCompteOuUsurpation,
    autre => tr.autreChose,
  };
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
