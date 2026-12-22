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

  String get libelle => _libelleEn(tr);

  /// Pour l'équipe, qui lit tous les signalements : en français.
  String get libelleEquipe => _libelleEn(trReference);

  String _libelleEn(Traductions textes) => switch (this) {
    choquant => textes.contenuChoquantOuInapproprie,
    harcelement => textes.harcelementOuProposHaineux,
    spam => textes.spamOuArnaque,
    usurpation => textes.fauxCompteOuUsurpation,
    autre => textes.autreChose,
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
    'Signalement : ${motif.libelleEquipe}',
    objet == ObjetSignale.compte
        ? 'Compte $pseudo ($id)'
        : '${objet.libelle} de $pseudo ($id)',
    if (court.isNotEmpty) '« $court »',
  ].join('\n');
}
