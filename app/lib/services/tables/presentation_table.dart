import '../../l10n/textes.dart';
import '../souvenirs/presentation_souvenir.dart';
import 'membre_table.dart';

// Ce qu'on lit d'une Table : où elle en est, où en est une proposition,
// ses dates. L'accès aux données (`table_service_supabase.dart`) et les
// écrans des Tables s'en servent, aucun ne l'écrit lui-même.

/// Sous le nom d'une Table, où elle en est. `actionRequise` : on attend
/// ma réponse.
({String texte, bool actionRequise}) etatDeTable({
  required bool attendMaReponse,
  required int propositions,
  required int membres,
}) {
  if (attendMaReponse) return (texte: tr.aVousDeVoter, actionRequise: true);
  final texte = propositions == 1
      ? tr.n1Proposition
      : propositions > 1
      ? tr.propositionsTableNombrePropositions(propositions)
      : membres <= 1
      ? tr.enAttenteDeVotrePremier
      : tr.rienDeNouveau;
  return (texte: texte, actionRequise: false);
}

/// Où en est une proposition, d'après son état en base
/// (`table_propositions.etat`) et ma réponse (`null` : pas encore donnée).
String etatDeProposition(String etat, {bool? monInteret}) => switch (etat) {
  'active' => switch (monInteret) {
    null => tr.aVousDeVoter,
    true => tr.vousEtesPartant,
    false => tr.vousAvezDitNon,
  },
  'cancelled' => tr.annulee,
  'declined' => tr.declinee,
  'expired' => tr.expiree,
  'confirmed' => tr.confirmee,
  'completed' => tr.passe,
  // `polling`, `date_selection` : le sondage des dates est en cours.
  _ => tr.choisissezVosDates,
};

/// Sous le nom d'une Table où l'on m'invite, tant que je n'ai pas répondu.
String etatDInvitation() => tr.invitationEnAttente;

/// Une proposition que je viens de faire : personne n'a encore répondu.
String etatDePropositionFaite() => tr.propose;

/// Une proposition encore en jeu : ni annulée, ni déclinée, ni passée.
bool propositionEnJeu(String etat) =>
    const {'active', 'polling', 'date_selection', 'confirmed'}.contains(etat);

/// Le rôle d'un membre, ou ce qu'il est devenu.
String statutDuMembre(MembreTable membre) => switch (membre.statut.valeur) {
  'en_attente' => tr.enAttente,
  'parti' => tr.aQuitte,
  'retire' => tr.retire,
  _ => membre.estAdmin ? tr.admin : tr.membre,
};

/// Qui, dans la Table, connaît une adresse ([pseudos] : un au moins).
String connaisseursDeLAdresse(List<String> pseudos) => switch (pseudos) {
  [final a] => tr.valeurConnaitCetteAdresse(a),
  [final a, final b] => tr.valeurEtValeur2ConnaissentCette(a, b),
  [final a, final b, ...final autres] => tr.valeurValeur2EtValeur3Autres(
    a,
    b,
    autres.length,
  ),
  _ => '',
};

/// Une date proposée : « lun. 12 mars », « Mon, Mar. 12 ».
String dateDeSortie(DateTime date) => tr.dateCourteJourSemaine(
  nomsCourtsDesJours[date.weekday - 1],
  date.day,
  moisCourt(date.month),
);

/// La date d'un repas dans « Notre histoire » : « 12 mars 2026 ».
String dateDeRepasDeTable(DateTime date) =>
    tr.dateJourMoisAnnee(date.day, moisCourt(date.month), date.year);

/// L'heure choisie pour une sortie, telle qu'on la garde en base :
/// « 20:05 », « 08:30 ».
String heurePourLaBase(int heure, int minute) =>
    '${heure.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

/// L'heure d'une sortie, gardée en base sous la forme « 20:05 » :
/// « 20h05 » en français.
String heureDeSortie(String heure) =>
    tr.localeName == 'fr' ? heure.replaceFirst(':', 'h') : heure;

// Ce que l'app écrit elle-même dans la discussion d'une sortie. Toute la
// Table le lit, chacun dans sa langue : gardé en français en base, puis
// redit par [messageDeSortieLisible].

/// « Date confirmée : lundi 12. »
String messageDateConfirmee(DateTime date) => trReference.dateConfirmeeValeur(
  trReference.dateJourSemaine(
    nomsDesJoursEn(trReference)[date.weekday - 1],
    date.day,
  ),
);

/// « Heure fixée : 20h05. » ([heure] : « 20:05 »).
String messageHeureFixee(String heure) =>
    trReference.heureFixeeValeur(heure.replaceFirst(':', 'h'));

/// « Emma a lancé une nouvelle recherche de dates. »
String messageNouvellesDates(String pseudo) =>
    trReference.pseudoALanceUneNouvelle(pseudo);

/// « La sortie a été annulée. »
String get messageSortieAnnulee => trReference.laSortieAEteAnnulee;

/// Un message de la discussion, prêt à lire : celui que l'app a écrit,
/// dans la langue du téléphone ; celui d'une personne, tel quel.
String messageDeSortieLisible(String contenu) {
  if (contenu == messageSortieAnnulee) return tr.laSortieAEteAnnulee;

  final date = _valeurDans(contenu, trReference.dateConfirmeeValeur);
  if (date != null) {
    final [jour, ...reste] = date.split(' ');
    final rang = nomsDesJoursEn(trReference).indexOf(jour);
    final numero = int.tryParse(reste.join());
    if (rang < 0 || numero == null) return contenu;
    return tr.dateConfirmeeValeur(
      tr.dateJourSemaine(nomsDesJours[rang], numero),
    );
  }

  final heure = _valeurDans(contenu, trReference.heureFixeeValeur);
  if (heure != null) {
    return tr.heureFixeeValeur(heureDeSortie(heure.replaceFirst('h', ':')));
  }

  final pseudo = _valeurDans(contenu, trReference.pseudoALanceUneNouvelle);
  if (pseudo != null) return tr.pseudoALanceUneNouvelle(pseudo);
  return contenu;
}

/// Ce que [phrase] a reçu pour donner [contenu] ; `null` : ce n'est pas
/// elle.
String? _valeurDans(String contenu, String Function(Object) phrase) {
  const ici = '\u0000';
  final [avant, apres] = phrase(ici).split(ici);
  return contenu.length > avant.length + apres.length &&
          contenu.startsWith(avant) &&
          contenu.endsWith(apres)
      ? contenu.substring(avant.length, contenu.length - apres.length)
      : null;
}
