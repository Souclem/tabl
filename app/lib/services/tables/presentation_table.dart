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

/// Dans un message de la Table : « lundi 12 », « Monday 12 ».
String jourDeSortie(DateTime date) =>
    tr.dateJourSemaine(nomsDesJours[date.weekday - 1], date.day);

/// La date d'un repas dans « Notre histoire » : « 12 mars 2026 ».
String dateDeRepasDeTable(DateTime date) =>
    tr.dateJourMoisAnnee(date.day, moisCourt(date.month), date.year);

/// L'heure d'une sortie, gardée en base sous la forme « 20:05 » :
/// « 20h05 » en français.
String heureDeSortie(String heure) =>
    tr.localeName == 'fr' ? heure.replaceFirst(':', 'h') : heure;
