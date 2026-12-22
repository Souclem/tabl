import 'dart:typed_data';

import '../../l10n/textes.dart';

/// Ce dont parle un message envoyé depuis « Aide et contact ».
enum TypeRetour {
  bug('bug'),
  idee('idee'),
  pasClair('pas_clair'),
  lieu('lieu'),
  signalement('signalement'),
  autre('autre');

  const TypeRetour(this.valeur);

  /// "Un bug".
  String get libelle => switch (this) {
    bug => tr.unBug,
    idee => tr.uneIdee,
    pasClair => tr.pasClair,
    lieu => tr.unLieuACorriger,
    signalement => tr.signalerUnContenu,
    autre => tr.autreChose,
  };

  /// "Quelque chose ne marche pas".
  String get description => switch (this) {
    bug => tr.quelqueChoseNeMarchePas,
    idee => tr.pourRendreTablMeilleur,
    pasClair => tr.jeNeComprendsPasComment,
    lieu => tr.manquantFermeMalPlace,
    signalement => tr.unMomentOuUnCompte,
    autre => tr.uneQuestionUnMotPour,
  };

  /// Le texte d'aide du champ, une fois ce type choisi.
  String get invite => switch (this) {
    bug => tr.queSEstIlPasse,
    idee => tr.raconteNousTonIdeeQu,
    pasClair => tr.quEssayaisTuDeFaire,
    lieu => tr.quelLieuDansQuelleVille,
    signalement => tr.quelMomentOuQuelCompte,
    autre => tr.onTEcoute,
  };

  /// La valeur en base (`retours.type`).
  final String valeur;
}

/// Trois captures au plus par message (même limite en base).
const nombreMaxCaptures = 3;

/// Longueur maximale d'un message (même limite en base).
const longueurMaxRetour = 2000;

/// Un message peut partir dès qu'on a dit de quoi il s'agit et écrit
/// quelques mots.
bool peutEnvoyerRetour(TypeRetour? type, String texte) =>
    type != null &&
    texte.trim().isNotEmpty &&
    texte.trim().length <= longueurMaxRetour;

/// L'extension et le type d'une capture d'après ses premiers octets :
/// une capture d'écran reste souvent en PNG, une photo en JPEG.
({String extension, String typeMime}) formatCapture(Uint8List octets) {
  const signaturePng = [0x89, 0x50, 0x4E, 0x47];
  final estPng =
      octets.length >= 4 &&
      List.generate(4, (i) => octets[i] == signaturePng[i]).every((ok) => ok);
  return estPng
      ? (extension: 'png', typeMime: 'image/png')
      : (extension: 'jpg', typeMime: 'image/jpeg');
}
