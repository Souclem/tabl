import 'package:flutter/widgets.dart';

import 'traductions.dart';

export 'traductions.dart';

/// Les textes de l'app, dans la langue du téléphone : `tr.annuler`,
/// `tr.bloquerAuteurPseudo(pseudo)`. Ils viennent des fichiers
/// `textes_<langue>.arb` de ce dossier (le français en référence) ; un
/// texte affiché n'est jamais écrit dans le code (docs/traduction.md).
///
/// Lisible partout, écrans comme services (un service formate souvent ce
/// qu'un écran affiche) : [choisirLangue] la pose au démarrage, avant le
/// premier écran. Les tests restent en français, sauf ceux qui en
/// changent.
Traductions get tr => _tr;
Traductions _tr = lookupTraductions(langueDeReference);

/// La langue des fichiers de référence (`textes_fr.arb`).
const langueDeReference = Locale('fr');

/// La langue des téléphones réglés dans une langue que Tabl ne parle pas
/// encore.
const langueParDefaut = Locale('en');

/// La première langue du téléphone que Tabl parle, sinon
/// [langueParDefaut]. La pose aussi pour [tr].
Locale choisirLangue(List<Locale>? languesDuTelephone) {
  final choix = _langueParlee(languesDuTelephone) ?? langueParDefaut;
  _tr = lookupTraductions(choix);
  return choix;
}

Locale? _langueParlee(List<Locale>? langues) {
  for (final l in langues ?? const <Locale>[]) {
    for (final parlee in Traductions.supportedLocales) {
      if (parlee.languageCode == l.languageCode) return parlee;
    }
  }
  return null;
}

/// « 1er », « 2e », « 1re » ([feminin]) ; « 1st », « 2nd », « 3rd »…
/// [exposant] : la fin en lettres supérieures (« 2ᵉ ») là où la langue
/// en a. [chiffres] : le nombre déjà écrit (« 1 234 »).
String ordinal(
  int n, {
  bool feminin = false,
  bool exposant = false,
  String? chiffres,
}) {
  final fin = finOrdinale(n, feminin: feminin);
  final enExposant = exposant && tr.localeName == 'fr';
  return '${chiffres ?? n}${enExposant ? _exposants(fin) : fin}';
}

/// La fin d'un ordinal, seule : « er », « e », « re » ; « st », « nd »…
String finOrdinale(int n, {bool feminin = false}) {
  switch (tr.localeName) {
    case 'fr':
      return n == 1 ? (feminin ? 're' : 'er') : 'e';
    default:
      final dizaine = n % 100;
      if (dizaine >= 11 && dizaine <= 13) return 'th';
      return switch (n % 10) {
        1 => 'st',
        2 => 'nd',
        3 => 'rd',
        _ => 'th',
      };
  }
}

String _exposants(String fin) =>
    fin.split('').map((c) => const {'e': 'ᵉ', 'r': 'ʳ'}[c] ?? c).join();

/// Un nombre à virgule écrit comme dans la langue : « 1,5 » en français,
/// « 1.5 » en anglais.
String nombreDecimal(double valeur, int decimales) {
  final texte = valeur.toStringAsFixed(decimales);
  return tr.localeName == 'fr' ? texte.replaceAll('.', ',') : texte;
}

/// « janvier » … « décembre » (« January »…), dans l'ordre de l'année.
List<String> get nomsDesMois => [
  tr.moisJanvier,
  tr.moisFevrier,
  tr.moisMars,
  tr.moisAvril,
  tr.moisMai,
  tr.moisJuin,
  tr.moisJuillet,
  tr.moisAout,
  tr.moisSeptembre,
  tr.moisOctobre,
  tr.moisNovembre,
  tr.moisDecembre,
];

/// « janv. » … « déc. » : là où la place manque.
List<String> get nomsCourtsDesMois => [
  tr.moisCourtJanvier,
  tr.moisCourtFevrier,
  tr.moisCourtMars,
  tr.moisCourtAvril,
  tr.moisCourtMai,
  tr.moisCourtJuin,
  tr.moisCourtJuillet,
  tr.moisCourtAout,
  tr.moisCourtSeptembre,
  tr.moisCourtOctobre,
  tr.moisCourtNovembre,
  tr.moisCourtDecembre,
];

/// « lundi » … « dimanche », du lundi au dimanche (`DateTime.weekday` - 1).
List<String> get nomsDesJours => [
  tr.jourLundi,
  tr.jourMardi,
  tr.jourMercredi,
  tr.jourJeudi,
  tr.jourVendredi,
  tr.jourSamedi,
  tr.jourDimanche,
];

/// « lun. » … « dim. ».
List<String> get nomsCourtsDesJours => [
  tr.jourCourtLundi,
  tr.jourCourtMardi,
  tr.jourCourtMercredi,
  tr.jourCourtJeudi,
  tr.jourCourtVendredi,
  tr.jourCourtSamedi,
  tr.jourCourtDimanche,
];

/// « L », « M »… au-dessus d'un calendrier.
List<String> get initialesDesJours => [
  tr.initialeLundi,
  tr.initialeMardi,
  tr.initialeMercredi,
  tr.initialeJeudi,
  tr.initialeVendredi,
  tr.initialeSamedi,
  tr.initialeDimanche,
];

/// La première lettre en capitale : « mars 2026 » → « Mars 2026 ».
String majuscule(String texte) =>
    texte.isEmpty ? texte : texte[0].toUpperCase() + texte.substring(1);
