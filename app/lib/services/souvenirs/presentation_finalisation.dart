import '../restaurants/lieu_restaurant.dart';
import 'date_souvenir.dart';
import 'presentation_souvenir.dart';
import 'suivi_publication.dart';

import '../../l10n/textes.dart';

/// « Ajouter un mot » : 300 caractères au plus.
const longueurMaxMot = 300;

/// Le compteur n'apparaît qu'à l'approche de la limite.
const seuilCompteurMot = 250;

/// « 270 / 300 » à partir de 250 caractères ; `null` avant.
String? compteurMot(int longueur) =>
    longueur >= seuilCompteurMot ? '$longueur / $longueurMaxMot' : null;

/// « La recette » : 4 000 caractères au plus (comme la base).
const longueurMaxRecette = 4000;

/// Une recette tient en quelques photos : ses pages, ses étapes (la base
/// en accepte douze).
const nombreMaxPhotosRecette = 6;

/// « 3 850 / 4 000 » à partir de 3 800 caractères ; `null` avant.
String? compteurRecette(int longueur) => longueur >= longueurMaxRecette - 200
    ? '$longueur / $longueurMaxRecette'
    : null;

/// Une catégorie d'étoiles facultatives (« Ce qui ressort »).
class CategorieEtoiles {
  const CategorieEtoiles(this.cle);

  /// La clé stockée dans `souvenirs.notes` (`{"cuisine": 4}`).
  final String cle;

  String get libelle => switch (cle) {
    'cuisine' => tr.laCuisine,
    'presentation' => tr.presentation,
    'ambiance' => tr.ambiance,
    'service' => tr.service,
    'lieu' => tr.lieu,
    'qualite_prix' => tr.qualitePrix,
    _ => cle,
  };
}

/// Sous les étoiles de « Ce qui ressort ».
String get noteEtoiles => tr.touchezOuGlissezSurLes;

/// Au restaurant : les cinq catégories, dans l'ordre d'affichage.
const categoriesEtoiles = [
  CategorieEtoiles('cuisine'),
  CategorieEtoiles('ambiance'),
  CategorieEtoiles('service'),
  CategorieEtoiles('lieu'),
  CategorieEtoiles('qualite_prix'),
];

/// À la maison (chez soi, chez quelqu'un) : ni service, ni lieu, ni
/// qualité-prix, mais la présentation de l'assiette.
const categoriesEtoilesMaison = [
  CategorieEtoiles('cuisine'),
  CategorieEtoiles('presentation'),
  CategorieEtoiles('ambiance'),
];

/// Les catégories proposées pour [lieu] (au restaurant tant qu'il n'est
/// pas choisi).
List<CategorieEtoiles> categoriesEtoilesPour(LieuRestaurant? lieu) =>
    lieu?.aLaMaison ?? false ? categoriesEtoilesMaison : categoriesEtoiles;

/// Toutes les catégories, pour lire une note déjà publiée : chaque
/// ensemble garde son ordre (la présentation vient après la cuisine).
const toutesCategoriesEtoiles = [
  CategorieEtoiles('cuisine'),
  CategorieEtoiles('presentation'),
  CategorieEtoiles('ambiance'),
  CategorieEtoiles('service'),
  CategorieEtoiles('lieu'),
  CategorieEtoiles('qualite_prix'),
];

// --- Les plats notés de « Ce qui ressort » --------------------------------
//
// En plus des cinq catégories, on peut écrire le nom d'un plat (ou d'un
// vin…) et le noter : cinq au plus par moment. Dans le brouillon, ils
// vivent avec les catégories, sous une clé `plat:<nom>`, dans l'ordre où
// on les a écrits (note 0 tant qu'ils ne sont pas notés).

/// Cinq plats notés au plus par moment.
const nombreMaxPlats = 5;

/// Le nom d'un plat : 40 caractères au plus.
const longueurMaxPlat = 40;

/// « Avec qui » : 20 personnes au plus (la base en accepte 30).
const nombreMaxTagues = 20;

/// À droite du titre « Avec qui », une fois la limite atteinte.
String? noteAvecQui(int nombre) => nombre >= nombreMaxTagues
    ? tr.nombreMaxTaguesAuPlus(nombreMaxTagues)
    : null;

const _prefixePlat = 'plat:';

/// La clé d'un plat dans les étoiles du brouillon.
String clePlat(String nom) => '$_prefixePlat${nom.trim()}';

bool estClePlat(String cle) => cle.startsWith(_prefixePlat);

/// « Risotto » pour `plat:Risotto`.
String nomPlat(String cle) => cle.substring(_prefixePlat.length);

/// Les clés des plats écrits, dans l'ordre où on les a écrits.
List<String> clesPlats(Map<String, int> etoiles) => [
  for (final cle in etoiles.keys)
    if (estClePlat(cle)) cle,
];

/// On peut encore écrire un plat.
bool peutAjouterPlat(Map<String, int> etoiles) =>
    clesPlats(etoiles).length < nombreMaxPlats;

/// Pourquoi [nom] ne peut pas s'ajouter aux plats, `null` s'il le peut.
String? validationPlat(String nom, Map<String, int> etoiles) {
  final propre = nom.trim();
  if (propre.isEmpty) return tr.ecrivezLeNomDUn;
  if (propre.runes.length > longueurMaxPlat) {
    return tr.longueurMaxPlatCaracteresMaximum(longueurMaxPlat);
  }
  if (!peutAjouterPlat(etoiles)) return libelleLimitePlats;
  final minuscule = propre.toLowerCase();
  if (clesPlats(etoiles).any((c) => nomPlat(c).toLowerCase() == minuscule)) {
    return tr.cePlatEstDejaNote;
  }
  return null;
}

/// Ce qui remplace le champ quand cinq plats sont écrits.
String get libelleLimitePlats => tr.cinqPlatsAuMaximum;

/// Petit-déjeuner, déjeuner, goûter ou dîner, d'après l'heure. Affichage
/// seulement : le moment stocké reste matin, midi ou soir.
String repasDApresHeure(DateTime heure) {
  final h = heure.hour;
  if (h >= 5 && h < 10) return tr.petitDejeuner;
  if (h >= 10 && h < 15) return tr.dejeuner;
  if (h >= 15 && h < 18) return tr.gouter;
  return tr.diner;
}

String _jourLisible(DateTime date, DateTime maintenant) {
  final jour = DateTime(date.year, date.month, date.day);
  final aujourdhui = DateTime(
    maintenant.year,
    maintenant.month,
    maintenant.day,
  );
  final ecart = aujourdhui.difference(jour).inDays;
  if (ecart == 0) return tr.aujourdHuiMajuscule;
  if (ecart == 1) return tr.hier;
  return dateLisibleSouvenir(date, maintenant: maintenant);
}

/// La date d'un moment en cours de création : « Aujourd'hui · déjeuner »,
/// sans l'heure exacte (2026-12-07).
String dateLisibleBrouillon(DateTime priseLe, {DateTime? maintenant}) {
  final ref = maintenant ?? DateTime.now();
  return '${_jourLisible(priseLe, ref)} · ${repasDApresHeure(priseLe)}';
}

/// La date d'un moment déjà publié, qu'on modifie : « Hier · dîner ». Son
/// heure exacte n'est pas gardée, seulement le moment du repas.
String dateLisibleMomentPublie(
  DateTime dateVisite,
  String moment, {
  DateTime? maintenant,
}) {
  final ref = maintenant ?? DateTime.now();
  final repas = (libelleMomentRepas(moment) ?? tr.dinerMajuscule).toLowerCase();
  return '${_jourLisible(dateVisite, ref)} · $repas';
}

/// La date d'un moment qu'on modifie, en haut de la finalisation :
/// « Hier · dîner », « 12 mars 2023 · déjeuner », ou « mars 2023 » quand
/// le jour n'a pas été retenu.
String dateLisibleModification(
  ({DateSouvenir date, String? moment}) quand, {
  DateTime? maintenant,
}) {
  final date = quand.date;
  final moment = quand.moment;
  if (date.jour != null && moment != null) {
    return dateLisibleMomentPublie(date.date, moment, maintenant: maintenant);
  }
  final jour = dateLisibleSouvenir(
    date.date,
    jourConnu: date.jour != null,
    maintenant: maintenant,
  );
  final repas = moment == null
      ? null
      : libelleMomentRepas(moment)?.toLowerCase();
  return repas == null ? jour : '$jour · $repas';
}

/// Ce que le bouton principal de la finalisation propose : publier (ou
/// enregistrer). Les photos sont déjà choisies — la caméra ne laisse
/// continuer qu'avec une à dix. Sans lieu, « Publier » demande d'abord où
/// l'on était. Sans émotion, le bouton est grisé.
enum EtapeFinalisation {
  publier,
  enregistrer;

  String get libelle => switch (this) {
    publier => tr.publier,
    enregistrer => tr.enregistrer,
  };
}

/// L'étape du bouton principal. En modification, les photos et le lieu
/// sont déjà là : on enregistre.
EtapeFinalisation etapeFinalisation({required bool modification}) =>
    modification ? EtapeFinalisation.enregistrer : EtapeFinalisation.publier;

/// La suite que l'appelant tire d'un [ResultatCloche] : faut-il montrer le
/// Fil (rafraîchi, le nouveau moment en haut), et ce qu'il reste à dire.
typedef SuiteCloche = ({bool montrerLeFil, String? message});

/// Le passage de relais après la cloche.
/// - publié ou déjà publié : le Fil repart de zéro et montre le moment, sans
///   message (sauf Tables en échec : le moment est publié, on le dit sans
///   en faire une erreur) ;
/// - annulé, brouillon gardé, en attente : rien ne change, un message dit où
///   est le moment ;
/// - modifier : la finalisation n'a jamais été quittée, rien à faire.
SuiteCloche suiteApresCloche(ResultatCloche resultat) {
  final publie =
      resultat.issue == IssueCloche.publie ||
      resultat.issue == IssueCloche.dejaPublie;
  if (publie && resultat.tablesEnEchec.isNotEmpty) {
    return (
      montrerLeFil: true,
      message: tr.publieMaisImpossibleDeLe(
        tr.nbTables(resultat.tablesEnEchec.length),
      ),
    );
  }
  return switch (resultat.issue) {
    IssueCloche.publie ||
    IssueCloche.dejaPublie => (montrerLeFil: true, message: null),
    IssueCloche.modifier => (montrerLeFil: false, message: null),
    IssueCloche.annule => (
      montrerLeFil: false,
      message: tr.publicationAnnuleeVotreMomentEst,
    ),
    IssueCloche.brouillonGarde => (
      montrerLeFil: false,
      message: tr.votreMomentEstGardeSur,
    ),
    IssueCloche.enAttente => (
      montrerLeFil: false,
      message: tr.votreMomentSeraEnvoyeDes,
    ),
  };
}

/// « AT » pour « Atelier Sauvenière » : le rond d'un restaurant dans une
/// liste, faute de photo.
String initialesLieu(String nom) {
  final lettres = nom.replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');
  return String.fromCharCodes(lettres.runes.take(2)).toUpperCase();
}
