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

/// Les textes en français, quel que soit le téléphone : pour ce qui part
/// vers d'autres personnes (un message écrit par l'app, un signalement).
/// Jamais à l'écran.
final Traductions trReference = lookupTraductions(langueDeReference);

/// La langue des téléphones réglés dans une langue que Tabl ne parle pas
/// encore.
const langueParDefaut = Locale('en');

/// Les langues que Tabl parle, dans l'ordre où les Réglages les
/// proposent : leur nom, dans leur langue.
List<Locale> get languesDeTabl =>
    [...Traductions.supportedLocales]
      ..sort((a, b) => nomDeLangue(a).compareTo(nomDeLangue(b)));

/// « Français », « Deutsch » : chaque langue par son propre nom, pour
/// qu'on retrouve la sienne même dans une app qu'on ne sait pas lire.
String nomDeLangue(Locale langue) => lookupTraductions(langue).nomDeLaLangue;

/// La langue d'un code gardé (« de ») ; `null` : aucun, ou une langue que
/// cette version de Tabl ne parle pas.
Locale? langueDepuisCode(String? code) => Traductions.supportedLocales
    .where((l) => l.languageCode == code)
    .firstOrNull;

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

/// « 1er », « 2e », « 1re » ([feminin]) ; « 1st », « 2nd », « 3rd » ;
/// « 1e » ; « 1. » ; « 1.º », « 1.ª » ; « 1º », « 1ª ».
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
    case 'nl':
      return 'e';
    case 'de':
      return '.';
    case 'es' || 'pt':
      return feminin ? '.ª' : '.º';
    case 'it':
      return feminin ? 'ª' : 'º';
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

/// Un ordinal en deux morceaux, la fin en petit au-dessus : « 2 » et
/// « e », « 2 » et « nd ». En allemand, le point reste en bas (« 2. »).
(String nombre, String? exposant) ordinalEnDeux(int n, {bool feminin = false}) {
  final fin = finOrdinale(n, feminin: feminin);
  return switch (tr.localeName) {
    'de' => ('$n$fin', null),
    'es' || 'pt' => ('$n', fin.substring(1)),
    _ => ('$n', fin),
  };
}

String _exposants(String fin) =>
    fin.split('').map((c) => const {'e': 'ᵉ', 'r': 'ʳ'}[c] ?? c).join();

/// Un nombre à virgule écrit comme dans la langue : « 1,5 », et « 1.5 »
/// en anglais.
String nombreDecimal(double valeur, int decimales) {
  final texte = valeur.toStringAsFixed(decimales);
  return tr.localeName == 'en' ? texte : texte.replaceAll('.', ',');
}

/// Ce qui sépare les milliers : « 48 210 », « 48,210 », « 48.210 ».
String get separateurDesMilliers => switch (tr.localeName) {
  'fr' => '\u00A0',
  'en' => ',',
  _ => '.',
};

/// Un libellé à la suite d'un autre (« Hier · dîner ») : en minuscules,
/// sauf en allemand, où un nom garde sa capitale (« Gestern ·
/// Abendessen »).
String aLaSuite(String libelle) =>
    tr.localeName == 'de' ? libelle : libelle.toLowerCase();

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
List<String> get nomsDesJours => nomsDesJoursEn(tr);

/// Les mêmes, dans la langue de [textes].
List<String> nomsDesJoursEn(Traductions textes) => [
  textes.jourLundi,
  textes.jourMardi,
  textes.jourMercredi,
  textes.jourJeudi,
  textes.jourVendredi,
  textes.jourSamedi,
  textes.jourDimanche,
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
