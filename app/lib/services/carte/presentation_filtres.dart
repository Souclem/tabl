import '../restaurants/categories_lieu.dart';
import '../social/profil_public.dart';
import '../souvenirs/presentation_souvenir.dart';
import '../tables/resume_table.dart';
import 'filtres_carte.dart';

/// "Aucune adresse", "1 adresse", "12 adresses".
String nombreAdresses(int nombre) => switch (nombre) {
  0 => 'Aucune adresse',
  1 => '1 adresse',
  _ => '$nombre adresses',
};

/// Les filtres actifs, chacun avec son libellé et de quoi le retirer —
/// les pastilles sous le titre de l'Explorer. [personnes] et [tables]
/// donnent le nom de la personne ou de la Table choisie.
List<({String libelle, FiltresCarte sans})> filtresActifs(
  FiltresCarte f, {
  List<ProfilPublic> personnes = const [],
  List<ResumeTable> tables = const [],
}) {
  final pseudo = personnes
      .where((p) => p.id == f.personneId)
      .firstOrNull
      ?.pseudo;
  final table = tables.where((t) => t.id == f.tableId).firstOrNull?.nom;
  return [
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
    if (f.personneId != null)
      (
        libelle: pseudo ?? 'Une personne',
        sans: f.copierAvec(personneId: () => null),
      ),
    if (f.tableId != null)
      (libelle: table ?? 'Une Table', sans: f.copierAvec(tableId: () => null)),
    for (final famille in f.familles)
      (
        libelle: famille,
        sans: f.copierAvec(familles: {...f.familles}..remove(famille)),
      ),
    if (f.jamaisEssaye)
      (libelle: 'Jamais essayé', sans: f.copierAvec(jamaisEssaye: false)),
    if (f.coupsDeCoeur)
      (libelle: 'Coups de cœur', sans: f.copierAvec(coupsDeCoeur: false)),
    if (f.laOuOnRevient)
      (libelle: 'Là où on revient', sans: f.copierAvec(laOuOnRevient: false)),
    if (f.mesEnvies)
      (libelle: 'Mes envies', sans: f.copierAvec(mesEnvies: false)),
    if (f.reseauEtendu)
      (libelle: libelleReseauEtendu, sans: f.copierAvec(reseauEtendu: false)),
  ];
}

/// Le nom du réseau étendu dans l'interface : jamais « amis d'amis »
/// (le vocabulaire est celui des abonnements).
const libelleReseauEtendu = 'Réseau étendu';

/// Sous l'interrupteur du réseau étendu, dans les filtres.
const detailReseauEtendu = 'Les adresses des abonnements de vos abonnements';

// Ce qu'une ligne de la feuille des filtres affiche à droite : la valeur
// choisie, ou ce que vaut l'absence de choix.

String valeurMoment(String? moment) =>
    moment == null ? 'Tous' : libelleMomentRepas(moment) ?? moment;

String valeurPeriode(PeriodeCarte periode) => periode.libelle;

/// "Toutes", "Italien", "Italien, Japonais", "Italien +2" : au-delà de
/// deux, la première et le compte des autres. Dans l'ordre de
/// [famillesCuisine].
String valeurCuisine(Set<String> familles) {
  final choisies = [
    for (final f in famillesCuisine.keys)
      if (familles.contains(f)) f,
  ];
  if (choisies.isEmpty) return 'Toutes';
  if (choisies.length <= 2) return choisies.join(', ');
  return '${choisies.first} +${choisies.length - 1}';
}

String valeurProche(String? pseudo) => pseudo ?? 'Tout le cercle';

String valeurTable(String? nom) => nom ?? 'Toutes';

String valeurHistoire(bool jamaisEssaye) =>
    jamaisEssaye ? 'Pas encore essayées' : 'Toutes';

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
