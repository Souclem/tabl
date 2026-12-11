import 'personne_qui_aime.dart';
import 'souvenir_feed.dart';

import '../../l10n/textes.dart';

/// "janvier" … "décembre" ([mois] de 1 à 12).
String nomDuMois(int mois) => nomsDesMois[mois - 1];

/// "janv." … "déc." ([mois] de 1 à 12) : là où la place manque.
String moisCourt(int mois) => nomsCourtsDesMois[mois - 1];

/// Les moments du repas, tels que stockés en base (`souvenirs.moment`),
/// dans l'ordre de la journée.
const momentsRepas = ['matin', 'midi', 'soir'];

/// "Petit-déjeuner", "Déjeuner" ou "Dîner" pour la valeur stockée en base
/// (`'matin'`, `'midi'`, `'soir'`), `null` pour toute autre.
String? libelleMomentRepas(String moment) => switch (moment) {
  'matin' => tr.petitDejeunerMajuscule,
  'midi' => tr.dejeunerMajuscule,
  'soir' => tr.dinerMajuscule,
  _ => null,
};

/// La bulle des débuts, qui montre le « + » à l'heure d'un repas :
/// petit-déjeuner de 7 h à 10 h 30, déjeuner de 11 h 45 à 14 h 30, dîner
/// de 18 h 30 à 22 h 30 ; `null` le reste du temps.
String? invitationRepas(DateTime maintenant) {
  final minutes = maintenant.hour * 60 + maintenant.minute;
  bool entre(int debut, int fin) => minutes >= debut && minutes < fin;
  if (entre(7 * 60, 10 * 60 + 30)) {
    return tr.unPetitDejeunerEnCours;
  }
  if (entre(11 * 60 + 45, 14 * 60 + 30)) {
    return tr.aTablePourDejeunerPartagez;
  }
  if (entre(18 * 60 + 30, 22 * 60 + 30)) {
    return tr.aTablePourDinerPartagez;
  }
  return null;
}

/// Sur son profil encore vide, la bulle montre toujours le « + » : à
/// l'heure d'un repas, l'invitation du repas ([invitationRepas]) ; sinon
/// une invitation au premier moment.
String invitationPremierMoment(DateTime maintenant) =>
    invitationRepas(maintenant) ?? tr.votrePremierMomentSePublie;

/// "Arthur", "Arthur et Emma", "Arthur, Emma et Louise" ; au-delà de
/// trois : "Arthur, Emma et 2 autres".
String listeDeNoms(List<String> noms) {
  if (noms.isEmpty) return '';
  if (noms.length == 1) return noms.first;
  if (noms.length > 3) {
    return tr.valeurValeur2EtValeur3(
      noms[0],
      noms[1],
      tr.nbAutres(noms.length - 2),
    );
  }
  return tr.valeurEtLast(
    noms.sublist(0, noms.length - 1).join(', '),
    noms.last,
  );
}

/// Date d'un souvenir telle qu'affichée sur une publication : "12 mars"
/// cette année, "3 novembre 2025" sinon (sans l'année, une liste du plus
/// récent au plus ancien semblerait en désordre). Sans [jourConnu] (un
/// souvenir ajouté sans son jour) : "mars 2023", toujours avec l'année.
String dateLisibleSouvenir(
  DateTime date, {
  bool jourConnu = true,
  DateTime? maintenant,
}) {
  final mois = nomDuMois(date.month);
  if (!jourConnu) return tr.dateMoisAnnee(mois, date.year);
  final annee = (maintenant ?? DateTime.now()).year;
  return date.year == annee
      ? tr.dateJourMois(date.day, mois)
      : tr.dateJourMoisAnnee(date.day, mois, date.year);
}

/// À côté de l'auteur d'une publication, le mois et l'année seulement :
/// « nov. 2026 », jamais le jour.
String moisLisibleSouvenir(DateTime date) =>
    tr.dateMoisAnnee(moisCourt(date.month), date.year);

/// Quand un commentaire a été écrit : "à l’instant", "5 min", "3 h",
/// "hier", "4 j", puis la date ("12 mars") passé une semaine.
String dateLisibleCommentaire(DateTime creeLe, {DateTime? maintenant}) {
  final local = creeLe.toLocal();
  final ecart = (maintenant ?? DateTime.now()).difference(local);
  if (ecart.inMinutes < 1) return tr.aLInstant;
  if (ecart.inHours < 1) return tr.mMin(ecart.inMinutes);
  if (ecart.inDays < 1) return tr.valeurH(ecart.inHours);
  if (ecart.inDays == 1) return tr.hierMinuscule;
  if (ecart.inDays < 7) return tr.inDaysJ(ecart.inDays);
  return dateLisibleSouvenir(local, maintenant: maintenant);
}

/// "Commentaires" tant qu'il n'y en a aucun, "1 commentaire",
/// "3 commentaires" ensuite.
String titreCommentaires(int nombre) =>
    nombre == 0 ? tr.commentaires : tr.nbCommentaires(nombre);

/// "1 j'aime", "12 j'aime" sous un commentaire ; `null` tant que
/// personne ne l'a aimé.
String? libelleJaimeCommentaire(int nombre) =>
    nombre == 0 ? null : tr.nbJaime(nombre);

/// Pour déplier les réponses à un commentaire : "Voir la réponse",
/// "Voir les 3 réponses".
String libelleVoirReponses(int nombre) =>
    nombre == 1 ? tr.voirLaReponse : tr.voirLesNombreReponses(nombre);

/// Sous une publication, pour ouvrir les commentaires : "Voir le
/// commentaire", "Voir les 23 commentaires" ; `null` tant qu'il n'y en a
/// aucun.
String? libelleVoirCommentaires(int nombre) => switch (nombre) {
  0 => null,
  1 => tr.voirLeCommentaire,
  _ => tr.voirLesNombreCommentaires(nombre),
};

/// Qui était là : "avec Léa", "avec vous et Hugo", "avec Léa, Hugo et
/// 8 autres" ; `null` si personne n'est tagué.
String? libellePresents(SouvenirFeed s) {
  if (s.presents.isEmpty) return null;
  return tr.avecValeur(
    listeDeNoms([
      for (final p in s.presents) p.estMoi ? tr.vousMinuscule : p.pseudo,
    ]),
  );
}

/// Le mot d'un moment sans les guillemets que l'auteur aurait tapés :
/// une publication le montre seul, sous les gestes. `null` si vide.
String? texteLegende(String? legende) {
  final texte = legende?.trim().replaceAll(RegExp(r'^["«“\s]+|["»”\s]+$'), '');
  return texte == null || texte.isEmpty ? null : texte;
}

/// La légende d'un moment telle qu'affichée partout dans l'app : entre
/// guillemets « », c'est la voix de son auteur. Les guillemets que
/// l'auteur aurait tapés lui-même ne sont pas doublés. `null` si vide.
String? legendeAffichee(String? legende) {
  final texte = texteLegende(legende);
  if (texte == null) return null;
  // Espaces insécables : les guillemets ne se retrouvent jamais seuls en
  // bout de ligne.
  return '«\u00A0$texte\u00A0»';
}

/// "Aucun moment", "1 moment", "12 moments" — en-tête d'un profil.
String libelleNombreMoments(int nombre) =>
    nombre == 0 ? tr.aucunMoment : tr.nbMoments(nombre);

/// Reprend l'algorithme `proofText` du prototype : jamais un chiffre brut
/// mis en avant, toujours une phrase ("a aimé"/"ont aimé"/"avez aimé"/
/// "Personne n'a encore aimé").
String libelleReactionsSouvenir(SouvenirFeed s) {
  if (s.nombreReactions == 0) return tr.personneNAEncoreAime;
  // J'ai aimé : la phrase commence par moi ("Vous et 3 autres avez
  // aimé"), jamais "Emma, Lucas et 2 autres avez aimé".
  if (s.jaiReagi) {
    final autres = s.nombreReactions - 1;
    return autres == 0 ? tr.vousAvezAime : tr.vousEtNbAutresAvezAime(autres);
  }
  final verbe = s.nombreReactions > 1 ? tr.ontAime : tr.aAime;
  final noms = [for (final p in s.premieresReactions) p.pseudo];
  if (noms.isEmpty) return verbe;
  final reste = s.nombreReactions - noms.length;
  final tete = noms.join(', ');
  return reste > 0 ? tr.nomsEtNbAutresOntAime(tete, reste) : '$tete $verbe';
}

/// Dans la capsule des réactions d'une publication, après leurs émojis :
/// combien en tout, la mienne comprise (« 6 », « 1,2 k ») ; `null` :
/// personne n'a réagi (l'étiquette du Fil, 2026-12-07).
String? compteReactions(SouvenirFeed s) =>
    compteLisible(s.jaiReagi && s.nombreReactions < 1 ? 1 : s.nombreReactions);

/// « 48 210 » : les milliers séparés d'une espace insécable.
String nombreLisible(int nombre) => '$nombre'.replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+$)'),
  (m) => '${m[1]}${tr.localeName == 'fr' ? '\u00A0' : ','}',
);

/// Un nombre à côté d'un geste d'une publication (j'aime, commentaires) :
/// « 12 », « 1,2 k » ; `null` à zéro, l'icône seule suffit.
String? compteLisible(int nombre) {
  if (nombre <= 0) return null;
  if (nombre < 1000) return '$nombre';
  final milliers = nombreDecimal(nombre / 1000, 1);
  final rond = milliers.endsWith(',0') || milliers.endsWith('.0');
  return '${rond ? milliers.substring(0, milliers.length - 2) : milliers} k';
}

/// Les têtes à côté de « a aimé » : la mienne d'abord si j'ai aimé
/// (la phrase commence par « Vous »), puis celles des personnes
/// nommées — 3 au plus.
List<PersonneQuiAime> visagesQuiOntAime(SouvenirFeed s) => [
  if (s.jaiReagi) ?s.monVisage,
  ...s.premieresReactions,
].take(nombreMaxPersonnesNommees).toList();
