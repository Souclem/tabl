import '../restaurants/categories_lieu.dart';
import 'personne_qui_aime.dart';
import 'souvenir_feed.dart';

const List<String> _moisAnnee = [
  'janvier',
  'février',
  'mars',
  'avril',
  'mai',
  'juin',
  'juillet',
  'août',
  'septembre',
  'octobre',
  'novembre',
  'décembre',
];

/// "janvier" … "décembre" ([mois] de 1 à 12).
String nomDuMois(int mois) => _moisAnnee[mois - 1];

const List<String> _moisCourts = [
  'janv.',
  'févr.',
  'mars',
  'avr.',
  'mai',
  'juin',
  'juil.',
  'août',
  'sept.',
  'oct.',
  'nov.',
  'déc.',
];

/// "janv." … "déc." ([mois] de 1 à 12) : là où la place manque.
String moisCourt(int mois) => _moisCourts[mois - 1];

/// "8 moments", "1 adresse"… : [nombre] suivi de [mot], au pluriel au-delà
/// de 1.
String pluriel(int nombre, String mot) =>
    '$nombre $mot${nombre > 1 ? 's' : ''}';

/// Les moments du repas, tels que stockés en base (`souvenirs.moment`),
/// dans l'ordre de la journée.
const momentsRepas = ['matin', 'midi', 'soir'];

/// "Petit-déjeuner", "Déjeuner" ou "Dîner" pour la valeur stockée en base
/// (`'matin'`, `'midi'`, `'soir'`), `null` pour toute autre.
String? libelleMomentRepas(String moment) => switch (moment) {
  'matin' => 'Petit-déjeuner',
  'midi' => 'Déjeuner',
  'soir' => 'Dîner',
  _ => null,
};

/// La bulle des débuts, qui montre le « + » à l'heure d'un repas :
/// petit-déjeuner de 7 h à 10 h 30, déjeuner de 11 h 45 à 14 h 30, dîner
/// de 18 h 30 à 22 h 30 ; `null` le reste du temps.
String? invitationRepas(DateTime maintenant) {
  final minutes = maintenant.hour * 60 + maintenant.minute;
  bool entre(int debut, int fin) => minutes >= debut && minutes < fin;
  if (entre(7 * 60, 10 * 60 + 30)) {
    return 'Un petit-déjeuner en cours ? Partagez-le avec +';
  }
  if (entre(11 * 60 + 45, 14 * 60 + 30)) {
    return 'À table pour déjeuner ? Partagez-le avec +';
  }
  if (entre(18 * 60 + 30, 22 * 60 + 30)) {
    return 'À table pour dîner ? Partagez-le avec +';
  }
  return null;
}

/// Sur son profil encore vide, la bulle montre toujours le « + » : à
/// l'heure d'un repas, l'invitation du repas ([invitationRepas]) ; sinon
/// une invitation au premier moment.
String invitationPremierMoment(DateTime maintenant) =>
    invitationRepas(maintenant) ?? 'Votre premier moment se publie avec +';

/// "Arthur", "Arthur et Emma", "Arthur, Emma et Louise" ; au-delà de
/// trois : "Arthur, Emma et 2 autres".
String listeDeNoms(List<String> noms) {
  if (noms.isEmpty) return '';
  if (noms.length == 1) return noms.first;
  if (noms.length > 3) {
    return '${noms[0]}, ${noms[1]} et ${pluriel(noms.length - 2, 'autre')}';
  }
  return '${noms.sublist(0, noms.length - 1).join(', ')} et ${noms.last}';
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
  if (!jourConnu) return '${_moisAnnee[date.month - 1]} ${date.year}';
  final jour = '${date.day} ${_moisAnnee[date.month - 1]}';
  final annee = (maintenant ?? DateTime.now()).year;
  return date.year == annee ? jour : '$jour ${date.year}';
}

/// À côté de l'auteur d'une publication, le mois et l'année seulement :
/// « nov. 2026 », jamais le jour.
String moisLisibleSouvenir(DateTime date) =>
    '${_moisCourts[date.month - 1]} ${date.year}';

/// Sous le nom du lieu d'une publication : la ville puis la cuisine
/// (« Châtelain · Japonais ») ; ce qu'on en sait seulement. Rien pour un
/// lieu personnel.
String sousTitreLieu(SouvenirFeed s) {
  if (s.lieuPersonnel) return '';
  final categorie = s.categories.firstOrNull;
  return [
    if (s.ville.isNotEmpty) s.ville,
    if (categorie != null && categorie.trim().isNotEmpty)
      libelleCategorie(categorie),
  ].join(' · ');
}

/// Quand un commentaire a été écrit : "à l’instant", "5 min", "3 h",
/// "hier", "4 j", puis la date ("12 mars") passé une semaine.
String dateLisibleCommentaire(DateTime creeLe, {DateTime? maintenant}) {
  final local = creeLe.toLocal();
  final ecart = (maintenant ?? DateTime.now()).difference(local);
  if (ecart.inMinutes < 1) return 'à l’instant';
  if (ecart.inHours < 1) return '${ecart.inMinutes} min';
  if (ecart.inDays < 1) return '${ecart.inHours} h';
  if (ecart.inDays == 1) return 'hier';
  if (ecart.inDays < 7) return '${ecart.inDays} j';
  return dateLisibleSouvenir(local, maintenant: maintenant);
}

/// "Commentaires" tant qu'il n'y en a aucun, "1 commentaire",
/// "3 commentaires" ensuite.
String titreCommentaires(int nombre) =>
    nombre == 0 ? 'Commentaires' : pluriel(nombre, 'commentaire');

/// "1 j'aime", "12 j'aime" sous un commentaire ; `null` tant que
/// personne ne l'a aimé.
String? libelleJaimeCommentaire(int nombre) =>
    nombre == 0 ? null : '$nombre j\'aime';

/// Pour déplier les réponses à un commentaire : "Voir la réponse",
/// "Voir les 3 réponses".
String libelleVoirReponses(int nombre) =>
    nombre == 1 ? 'Voir la réponse' : 'Voir les $nombre réponses';

/// Sous une publication, pour ouvrir les commentaires : "Voir le
/// commentaire", "Voir les 23 commentaires" ; `null` tant qu'il n'y en a
/// aucun.
String? libelleVoirCommentaires(int nombre) => switch (nombre) {
  0 => null,
  1 => 'Voir le commentaire',
  _ => 'Voir les $nombre commentaires',
};

/// Au-dessus du commentaire montré sous une publication : « Voir les 23
/// commentaires » ; `null` quand il n'y en a aucun, ou qu'il n'y en a
/// qu'un, déjà montré.
String? libelleVoirTousLesCommentaires(SouvenirFeed s) =>
    s.dernierCommentaire != null && s.nombreCommentaires <= 1
    ? null
    : libelleVoirCommentaires(s.nombreCommentaires);

/// Qui était là : "avec Léa", "avec vous et Hugo", "avec Léa, Hugo et
/// 8 autres" ; `null` si personne n'est tagué.
String? libellePresents(SouvenirFeed s) {
  if (s.presents.isEmpty) return null;
  return 'avec ${listeDeNoms([for (final p in s.presents) p.estMoi ? 'vous' : p.pseudo])}';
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
    nombre == 0 ? 'Aucun moment' : '$nombre moment${nombre > 1 ? 's' : ''}';

/// Reprend l'algorithme `proofText` du prototype : jamais un chiffre brut
/// mis en avant, toujours une phrase ("a aimé"/"ont aimé"/"avez aimé"/
/// "Personne n'a encore aimé").
String libelleReactionsSouvenir(SouvenirFeed s) {
  if (s.nombreReactions == 0) return "Personne n'a encore aimé";
  // J'ai aimé : la phrase commence par moi ("Vous et 3 autres avez
  // aimé"), jamais "Emma, Lucas et 2 autres avez aimé".
  if (s.jaiReagi) {
    final autres = s.nombreReactions - 1;
    return autres == 0
        ? 'Vous avez aimé'
        : 'Vous et $autres autre${autres > 1 ? 's' : ''} avez aimé';
  }
  final verbe = s.nombreReactions > 1 ? 'ont aimé' : 'a aimé';
  final noms = [for (final p in s.premieresReactions) p.pseudo];
  if (noms.isEmpty) return verbe;
  final reste = s.nombreReactions - noms.length;
  final tete = noms.join(', ');
  return reste > 0
      ? '$tete et $reste autre${reste > 1 ? 's' : ''} $verbe'
      : '$tete $verbe';
}

/// La ligne des réactions sous un moment du Fil, après leurs émojis,
/// comme Facebook : « Vous et 2 autres » quand j'ai réagi (« Vous »
/// seul), sinon combien (« 12 ») ; `null` : personne n'a réagi.
String? resumeReactions(SouvenirFeed s) {
  final total = s.jaiReagi
      ? (s.nombreReactions < 1 ? 1 : s.nombreReactions)
      : s.nombreReactions;
  if (total <= 0) return null;
  if (!s.jaiReagi) return compteLisible(total);
  final autres = total - 1;
  if (autres == 0) return 'Vous';
  return 'Vous et ${compteLisible(autres)} autre${autres > 1 ? 's' : ''}';
}

/// « 48 210 » : les milliers séparés d'une espace insécable.
String nombreLisible(int nombre) => '$nombre'.replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+$)'),
  (m) => '${m[1]}\u00A0',
);

/// Un nombre à côté d'un geste d'une publication (j'aime, commentaires) :
/// « 12 », « 1,2 k » ; `null` à zéro, l'icône seule suffit.
String? compteLisible(int nombre) {
  if (nombre <= 0) return null;
  if (nombre < 1000) return '$nombre';
  final milliers = (nombre / 1000).toStringAsFixed(1).replaceAll('.', ',');
  return '${milliers.endsWith(',0') ? milliers.substring(0, milliers.length - 2) : milliers} k';
}

/// Les têtes à côté de « a aimé » : la mienne d'abord si j'ai aimé
/// (la phrase commence par « Vous »), puis celles des personnes
/// nommées — 3 au plus.
List<PersonneQuiAime> visagesQuiOntAime(SouvenirFeed s) => [
  if (s.jaiReagi) ?s.monVisage,
  ...s.premieresReactions,
].take(nombreMaxPersonnesNommees).toList();
