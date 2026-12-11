/// « On y va ? » : proposer un restaurant à une ou plusieurs personnes
/// que je suis (maquette « 39a », décision du 2026-12-02). Chacune reçoit
/// la proposition seule, dans ses notifications. Les Tables viendront
/// plus tard.
library;

import '../social/profil_public.dart';

import '../../l10n/textes.dart';

/// Quand on propose d'y aller. La base n'accepte que ces valeurs
/// (`propositions_restaurant_quand_longueur`).
enum QuandProposition {
  ceSoir('ce_soir'),
  demain('demain'),
  weekEnd('week_end'),
  plusTard('plus_tard');

  const QuandProposition(this.valeur);

  /// Sur la pastille du choix : « Ce soir ».
  String get libelle => switch (this) {
    ceSoir => tr.ceSoir,
    demain => tr.demain,
    weekEnd => tr.ceWeekEnd,
    plusTard => tr.plusTard,
  };

  /// À la suite d'une phrase : « … chez Bibo ce soir » ; rien pour
  /// « Plus tard ».
  String get dansUnePhrase => switch (this) {
    ceSoir => tr.ceSoirVariante,
    demain => tr.demainVariante,
    weekEnd => tr.ceWeekEndVariante,
    plusTard => '',
  };

  /// La valeur de `propositions_restaurant.quand`.
  final String valeur;

  static QuandProposition? depuisValeur(String? valeur) =>
      values.where((q) => q.valeur == valeur).firstOrNull;
}

/// Le bouton de la feuille : « Proposer · ce soir », ou ce qu'il manque.
String libelleProposer(int choisis, QuandProposition quand) => choisis == 0
    ? tr.choisissezAuMoinsUnePersonne
    : tr.proposerValeur(quand.libelle.toLowerCase());

/// Le message une fois envoyé : « Proposé à Léa. », « Proposé à Léa et
/// Tom. », « Proposé à Léa, Tom et 2 autres. ».
String messageProposition(List<String> pseudos) {
  if (pseudos.isEmpty) return '';
  if (pseudos.length == 1) return tr.proposeAFirst(pseudos.first);
  if (pseudos.length == 2) {
    return tr.proposeAValeurEtValeur2(pseudos[0], pseudos[1]);
  }
  final autres = pseudos.length - 2;
  return tr.proposeADeuxEtNbAutres(pseudos[0], pseudos[1], autres);
}

/// À qui proposer : les comptes que je suis ([abonnements]) — la base
/// n'accepte qu'eux. Ceux qui me suivent aussi d'abord (on se connaît
/// des deux côtés), puis par pseudo.
List<ProfilPublic> personnesAProposer(List<ProfilPublic> abonnements) {
  int rang(ProfilPublic p) => p.meSuit ? 0 : 1;
  return [...abonnements]..sort((a, b) {
    final ecart = rang(a).compareTo(rang(b));
    return ecart != 0
        ? ecart
        : a.pseudo.toLowerCase().compareTo(b.pseudo.toLowerCase());
  });
}
