import '../social/profil_public.dart';
import '../souvenirs/presentation_souvenir.dart';
import '../tables/resume_table.dart';
import 'filtres_carte.dart';

import '../../l10n/textes.dart';

import '../recherche_texte.dart';

/// "Aucune adresse", "1 adresse", "12 adresses".
String nombreAdresses(int nombre) => switch (nombre) {
  0 => tr.aucuneAdresse,
  1 => tr.n1Adresse,
  _ => tr.nombreAdresses(nombre),
};

/// Les filtres actifs, chacun avec son libellé et de quoi le retirer —
/// les pastilles sous le titre de l'Explorer. [personnes] et [tables]
/// donnent le nom des proches ou de la Table choisis.
List<({String libelle, FiltresCarte sans})> filtresActifs(
  FiltresCarte f, {
  List<ProfilPublic> personnes = const [],
  List<ResumeTable> tables = const [],
}) {
  final pseudos = {for (final p in personnes) p.id: p.pseudo};
  final table = tables.where((t) => t.id == f.tableId).firstOrNull?.nom;
  return [
    if (f.liste case final liste?)
      (libelle: liste.nom, sans: f.copierAvec(liste: () => null)),
    if (f.moment != null)
      (
        libelle: libelleMomentRepas(f.moment!) ?? f.moment!,
        sans: f.copierAvec(moment: () => null),
      ),
    if (f.periode != PeriodeCarte.tout)
      (
        libelle: f.periode.libelle,
        sans: f.copierAvec(periode: PeriodeCarte.tout),
      ),
    for (final id in f.personnesIds)
      (
        libelle: pseudos[id] ?? tr.unePersonne,
        sans: f.copierAvec(personnesIds: {...f.personnesIds}..remove(id)),
      ),
    if (f.tableId != null)
      (libelle: table ?? tr.uneTable, sans: f.copierAvec(tableId: () => null)),
    for (final famille in f.familles)
      (
        libelle: famille,
        sans: f.copierAvec(familles: {...f.familles}..remove(famille)),
      ),
    if (f.jamaisEssaye)
      (libelle: tr.jamaisEssaye, sans: f.copierAvec(jamaisEssaye: false)),
    if (f.coupsDeCoeur)
      (libelle: tr.coupsDeCoeur, sans: f.copierAvec(coupsDeCoeur: false)),
    if (f.laOuOnRevient)
      (libelle: tr.laOuOnRevient, sans: f.copierAvec(laOuOnRevient: false)),
    if (f.mesEnvies)
      (libelle: tr.mesEnvies, sans: f.copierAvec(mesEnvies: false)),
    if (f.reseauEtendu)
      (libelle: libelleReseauEtendu, sans: f.copierAvec(reseauEtendu: false)),
  ];
}

/// Le nom du réseau étendu dans l'interface : jamais « amis d'amis »
/// (le vocabulaire est celui des abonnements).
String get libelleReseauEtendu => tr.reseauEtendu;

/// Quand le réseau étendu vient de lui-même, de près, faute d'adresses
/// de mes abonnements à l'écran.
String get messageReseauEtenduAuto => tr.peuDAdressesIciLe;

/// Sous l'interrupteur du réseau étendu, dans les filtres.
String get detailReseauEtendu => tr.lesAdressesDesAbonnementsDe;

// Ce qu'une ligne de la feuille des filtres affiche à droite : la valeur
// choisie, ou ce que vaut l'absence de choix.

String valeurMoment(String? moment) =>
    moment == null ? tr.tous : libelleMomentRepas(moment) ?? moment;

String valeurPeriode(PeriodeCarte periode) => periode.libelle;

/// "Toutes", "Italien", "Italien, Japonais", "Italien +2" : au-delà de
/// deux, la première et le compte des autres. Dans l'ordre de
/// [famillesCuisine].
String valeurCuisine(Set<String> familles) {
  final choisies = [
    for (final f in famillesCuisine.keys)
      if (familles.contains(f)) libelleFamilleCuisine(f),
  ];
  if (choisies.isEmpty) return tr.toutes;
  if (choisies.length <= 2) return choisies.join(', ');
  return '${choisies.first} +${choisies.length - 1}';
}

/// « Tous », « Léa », « Léa, Tom », « Léa +2 » : au-delà de deux, le
/// premier et le compte des autres.
String valeurProches(List<String> pseudos) => switch (pseudos) {
  [] => tr.tous,
  [final a] => a,
  [final a, final b] => '$a, $b',
  [final a, ...final autres] => '$a +${autres.length}',
};

/// Les proches dont le pseudo contient [requete], sans tenir compte des
/// majuscules ni des accents : ceux qui commencent par elle d'abord,
/// puis dans l'ordre alphabétique. [max] au plus, et combien d'autres
/// correspondent. Sans requête : les premiers dans l'ordre alphabétique.
({List<ProfilPublic> proches, int autres}) prochesCorrespondants(
  List<ProfilPublic> proches,
  String requete, {
  int max = 5,
}) {
  final q = normaliserPourRecherche(requete);
  final trouves = [
    for (final p in proches)
      if (normaliserPourRecherche(p.pseudo).contains(q)) p,
  ];
  int rang(ProfilPublic p) =>
      normaliserPourRecherche(p.pseudo).startsWith(q) ? 0 : 1;
  trouves.sort((a, b) {
    final ecart = rang(a) - rang(b);
    return ecart != 0
        ? ecart
        : a.pseudo.toLowerCase().compareTo(b.pseudo.toLowerCase());
  });
  return (
    proches: trouves.take(max).toList(),
    autres: trouves.length > max ? trouves.length - max : 0,
  );
}

/// Combien de lettres du début de [pseudo] correspondent à [requete]
/// (pour les souligner) ; 0 si le pseudo ne commence pas par elle.
int debutCorrespondant(String pseudo, String requete) {
  final q = normaliserPourRecherche(requete);
  if (q.isEmpty) return 0;
  return normaliserPourRecherche(pseudo).startsWith(q) ? q.length : 0;
}
