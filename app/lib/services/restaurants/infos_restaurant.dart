import 'dart:math' as math;

import '../souvenirs/presentation_souvenir.dart';

import '../../l10n/textes.dart';

// « Vous y êtes allé ? Cochez ce que vous avez vu » : ce qu'on peut dire
// d'un restaurant, et ce qui est assez sûr pour être affiché sur sa fiche
// (décision du 2026-12-01).

/// Une chose qu'on a pu voir dans un restaurant. Son nom est ce que garde
/// la base : ne jamais le changer.
enum InfoRestaurant {
  calme,
  anime,
  musique,
  romantique,
  decontracte,
  entreeSansMarche(sensible: true),
  toilettesAdaptees(sensible: true),
  boucleAuditive(sensible: true),
  enfantsBienvenus,
  chaiseHaute,
  menuEnfant,
  terrasse,
  chiensAcceptes,
  groupes,
  parking,
  reservationConseillee,
  carteDesVins,
  vinNature,
  vinBio,
  cocktails,
  bieresArtisanales,
  vegetarien,
  vegan,
  sansGluten(sensible: true),
  halal(sensible: true),
  casher(sensible: true);

  const InfoRestaurant({this.sensible = false});

  String get libelle => switch (this) {
    calme => tr.calme,
    anime => tr.anime,
    musique => tr.musiqueDj,
    romantique => tr.romantique,
    decontracte => tr.decontracte,
    entreeSansMarche => tr.entreeSansMarche,
    toilettesAdaptees => tr.toilettesAdaptees,
    boucleAuditive => tr.boucleAuditive,
    enfantsBienvenus => tr.enfantsBienvenus,
    chaiseHaute => tr.chaiseHaute,
    menuEnfant => tr.menuEnfant,
    terrasse => tr.terrasse,
    chiensAcceptes => tr.chiensAcceptes,
    groupes => tr.groupes,
    parking => tr.parking,
    reservationConseillee => tr.reservationConseillee,
    carteDesVins => tr.belleCarteDesVins,
    vinNature => tr.vinNature,
    vinBio => tr.vinBio,
    cocktails => tr.cocktails,
    bieresArtisanales => tr.bieresArtisanales,
    vegetarien => tr.vegetarien,
    vegan => tr.vegan,
    sansGluten => tr.sansGluten,
    halal => tr.halal,
    casher => tr.casher,
  };

  /// Sous son icône, sur la fiche.
  String get court => switch (this) {
    calme => tr.calme,
    anime => tr.anime,
    musique => tr.musique,
    romantique => tr.romantique,
    decontracte => tr.decontracte,
    entreeSansMarche => tr.sansMarche,
    toilettesAdaptees => tr.toilettes,
    boucleAuditive => tr.boucle,
    enfantsBienvenus => tr.enfants,
    chaiseHaute => tr.chaiseHaute,
    menuEnfant => tr.menuEnfant,
    terrasse => tr.terrasse,
    chiensAcceptes => tr.chiens,
    groupes => tr.groupes,
    parking => tr.parking,
    reservationConseillee => tr.reserver,
    carteDesVins => tr.vins,
    vinNature => tr.vinNature,
    vinBio => tr.vinBio,
    cocktails => tr.cocktails,
    bieresArtisanales => tr.bieres,
    vegetarien => tr.vegetarien,
    vegan => tr.vegan,
    sansGluten => tr.sansGluten,
    halal => tr.halal,
    casher => tr.casher,
  };

  /// Une erreur a des conséquences (une allergie, une marche devant un
  /// fauteuil) : il en faut plus pour l'afficher ([infoSure]).
  final bool sensible;

  static InfoRestaurant? deCle(String cle) =>
      values.where((i) => i.name == cle).firstOrNull;
}

/// Avec qui on y était. Ne sert qu'à choisir les cases à montrer d'abord :
/// reste sur le téléphone, n'est jamais envoyé.
enum ContexteVisite {
  enfants([
    InfoRestaurant.enfantsBienvenus,
    InfoRestaurant.chaiseHaute,
    InfoRestaurant.menuEnfant,
  ]),
  groupe([
    InfoRestaurant.groupes,
    InfoRestaurant.reservationConseillee,
    InfoRestaurant.anime,
  ]),
  fauteuil([InfoRestaurant.entreeSansMarche, InfoRestaurant.toilettesAdaptees]),
  chien([InfoRestaurant.chiensAcceptes, InfoRestaurant.terrasse]),
  seul([InfoRestaurant.calme]),
  amoureux([InfoRestaurant.romantique, InfoRestaurant.calme]);

  const ContexteVisite(this.infos);

  String get libelle => switch (this) {
    enfants => tr.avecDesEnfants,
    groupe => tr.enGroupe,
    fauteuil => tr.enFauteuilOuPoussette,
    chien => tr.avecMonChien,
    seul => tr.seulE,
    amoureux => tr.enAmoureux,
  };

  final List<InfoRestaurant> infos;
}

/// Les cases d'une partie du formulaire.
typedef GroupeInfos = ({String titre, List<InfoRestaurant> infos});

/// « À boire » et « Au menu » : toujours montrées.
const infosABoire = [
  InfoRestaurant.carteDesVins,
  InfoRestaurant.vinNature,
  InfoRestaurant.vinBio,
  InfoRestaurant.cocktails,
  InfoRestaurant.bieresArtisanales,
];
const infosAuMenu = [
  InfoRestaurant.vegetarien,
  InfoRestaurant.vegan,
  InfoRestaurant.sansGluten,
  InfoRestaurant.halal,
  InfoRestaurant.casher,
];

/// Les cases montrées d'abord : celles de [contextes], sinon les plus
/// utiles.
GroupeInfos infosDAbord(Set<ContexteVisite> contextes) {
  if (contextes.isEmpty) {
    return (
      titre: tr.lesPlusUtiles,
      infos: const [
        InfoRestaurant.calme,
        InfoRestaurant.anime,
        InfoRestaurant.musique,
        InfoRestaurant.terrasse,
        InfoRestaurant.entreeSansMarche,
        InfoRestaurant.enfantsBienvenus,
        InfoRestaurant.reservationConseillee,
        InfoRestaurant.parking,
      ],
    );
  }
  return (
    titre: tr.pourVotreVisite,
    infos: {
      for (final contexte in ContexteVisite.values)
        if (contextes.contains(contexte)) ...contexte.infos,
    }.toList(),
  );
}

/// « Voir d'autres infos » : tout le reste, par groupes.
List<GroupeInfos> autresInfos(Set<ContexteVisite> contextes) {
  final groupes = <GroupeInfos>[
    (
      titre: tr.ambiance,
      infos: [
        InfoRestaurant.calme,
        InfoRestaurant.anime,
        InfoRestaurant.musique,
        InfoRestaurant.romantique,
        InfoRestaurant.decontracte,
      ],
    ),
    (
      titre: tr.accessibilite,
      infos: [
        InfoRestaurant.entreeSansMarche,
        InfoRestaurant.toilettesAdaptees,
        InfoRestaurant.boucleAuditive,
      ],
    ),
    (
      titre: tr.enfants,
      infos: [
        InfoRestaurant.enfantsBienvenus,
        InfoRestaurant.chaiseHaute,
        InfoRestaurant.menuEnfant,
      ],
    ),
    (
      titre: tr.surPlace,
      infos: [
        InfoRestaurant.terrasse,
        InfoRestaurant.chiensAcceptes,
        InfoRestaurant.groupes,
      ],
    ),
    (
      titre: tr.pratique,
      infos: [InfoRestaurant.parking, InfoRestaurant.reservationConseillee],
    ),
  ];
  final dAbord = infosDAbord(contextes).infos.toSet();
  return [
    for (final g in groupes)
      if ([
            for (final i in g.infos)
              if (!dAbord.contains(i)) i,
          ]
          case final reste when reste.isNotEmpty)
        (titre: g.titre, infos: reste),
  ];
}

/// Les quatre tranches du prix d'un plat principal : « €€ », « 15–25 € ».
const tranchesPrix = [
  (symbole: '€', libelle: '< 15 €'),
  (symbole: '€€', libelle: '15–25 €'),
  (symbole: '€€€', libelle: '25–35 €'),
  (symbole: '€€€€', libelle: '> 35 €'),
];

/// Ce que quelqu'un a répondu : le prix (1 à 4), les cases qu'on lui a
/// montrées, celles qu'il a cochées (ou confirmées), et celles où il a dit
/// « Pas d'accord ».
class ReponseInfos {
  const ReponseInfos({
    this.prix,
    this.montrees = const {},
    this.vues = const {},
    this.contre = const {},
    this.reponduLe,
  });

  final int? prix;
  final Set<InfoRestaurant> montrees;
  final Set<InfoRestaurant> vues;

  /// « Pas d'accord » : un non franc, sur une info affichée.
  final Set<InfoRestaurant> contre;
  final DateTime? reponduLe;

  bool get estVide => prix == null && vues.isEmpty && contre.isEmpty;

  /// Ce qui part vers la base. Qui n'a rien coché n'a rien dit des cases :
  /// il a donné le prix, ou envoyé sans les lire. Il ne pèse pas contre
  /// elles (sauf celles où il a dit « Pas d'accord »).
  ReponseInfos get aEnvoyer => enregistreeLe(null);

  /// Telle que la base la garde, envoyée le [jour].
  ReponseInfos enregistreeLe(DateTime? jour) => ReponseInfos(
    prix: prix,
    vues: vues,
    contre: contre,
    montrees: vues.isEmpty ? contre : {...montrees, ...vues, ...contre},
    reponduLe: jour,
  );
}

/// Pour une info : combien l'ont cochée (`oui`), sur combien à qui elle
/// était montrée (`sur`), combien ont dit « Pas d'accord » (`contre`) —
/// des personnes ; parmi les `oui`, combien sont fiables (pas tombés sous
/// un nouveau venu). Puis les mêmes, chaque réponse pesée par la fiabilité
/// de qui l'a donnée et par son âge (sans précision : comme les personnes).
class CompteInfo {
  const CompteInfo({
    required this.oui,
    required this.sur,
    this.contre = 0,
    int? ouiFiables,
    this._ouiPoids,
    this._surPoids,
    this._contrePoids,
  }) : ouiFiables = ouiFiables ?? oui;

  final int oui;
  final int ouiFiables;
  final int sur;
  final int contre;
  final double? _ouiPoids;
  final double? _surPoids;
  final double? _contrePoids;

  double get ouiPoids => _ouiPoids ?? oui.toDouble();
  double get surPoids => _surPoids ?? sur.toDouble();
  double get contrePoids => _contrePoids ?? contre.toDouble();
}

/// Les comptes de tous, rendus par la base : par case, et par tranche de
/// prix.
class ComptesInfos {
  const ComptesInfos({this.cases = const {}, this.prix = const {}});

  final Map<InfoRestaurant, CompteInfo> cases;

  /// Combien ont donné chaque tranche (1 à 4).
  final Map<int, int> prix;
}

// ---------------------------------------------------------------------
// Les réglages de l'affichage (docs/decisions.md, « La fiabilité de
// chacun ») : ici seulement dans l'app. Le jugement de chacun (verdicts,
// score, poids, âge des réponses, infos subjectives) est dans la base,
// `reglages_fiabilite()` ; `personnesMinimum` y est aussi : changer les
// deux ensemble.
// ---------------------------------------------------------------------

/// Le plus petit nombre de personnes pour qu'une info soit affichée, ou
/// le prix (et, dans la base, pour qu'une info soit jugée vraie ou fausse).
const personnesMinimum = 3;

/// La plus petite part de « oui », prudente ([partSure]).
const partMinimum = 0.10;

/// La même, quand une erreur a des conséquences.
const partMinimumSensible = 0.20;

/// Part des avis francs (oui + « Pas d'accord ») qui rend une info
/// contestée, dès [personnesMinimum] « Pas d'accord ».
const partContestee = 0.5;

/// Une info est affichée quand tout est vrai :
/// - assez de personnes différentes, et fiables, l'ont vue (trois, jamais
///   une ou deux ; trois menteurs repérés ne suffisent pas) ;
/// - elles pèsent assez parmi celles à qui on l'a demandé, en étant
///   prudent quand il y a peu de réponses ([partSure]) ;
/// - elle n'est pas contestée ([contestee]).
///
/// La part demandée reste faible : on ne coche que ce qu'on a remarqué.
/// Elle se compte sur ceux à qui la case a été montrée et qui ont répondu,
/// jamais sur tous ceux qui sont venus : ne pas répondre ne veut pas dire
/// non. Chaque réponse pèse la fiabilité de qui l'a donnée.
bool infoSure(CompteInfo compte, {bool sensible = false}) =>
    compte.ouiFiables >= personnesMinimum &&
    partSure(compte) >= (sensible ? partMinimumSensible : partMinimum) &&
    !contestee(compte);

/// Assez de monde dit « Pas d'accord » : au moins [personnesMinimum], et
/// au moins la moitié des avis francs, pesés.
bool contestee(CompteInfo compte) =>
    compte.contre >= personnesMinimum &&
    compte.contrePoids >=
        partContestee * (compte.ouiPoids + compte.contrePoids);

/// La part de « oui » dont on est sûr à 90 % (borne basse de Wilson), sur
/// les réponses pesées : 5 sur 20 ne valent pas 25 %, mais au moins 15 % ;
/// 300 sur 1 000, au moins 28 %. Plus il y a de réponses, plus elle
/// s'approche de la vraie part.
double partSure(CompteInfo compte) {
  final oui = compte.ouiPoids;
  final sur = compte.surPoids;
  if (sur <= 0) return 0;
  const z = 1.2816;
  const z2 = z * z;
  final p = math.min(oui / sur, 1.0);
  return (p +
          z2 / (2 * sur) -
          z * math.sqrt(p * (1 - p) / sur + z2 / (4 * sur * sur))) /
      (1 + z2 / sur);
}

/// Ce que je dis d'une info affichée, dans « Vu sur place ».
enum AvisInfo { confirme, pasDAccord }

/// Mon avis sur [info] ; `null` si je n'ai rien dit (ou seulement ne pas
/// l'avoir cochée).
AvisInfo? monAvis(ReponseInfos? reponse, InfoRestaurant info) => reponse == null
    ? null
    : reponse.vues.contains(info)
    ? AvisInfo.confirme
    : reponse.contre.contains(info)
    ? AvisInfo.pasDAccord
    : null;

/// Ma réponse une fois [avis] donné sur [info] ; `null` le retire (comme
/// si je n'en avais rien dit). Le reste ne bouge pas.
ReponseInfos avecAvis(
  ReponseInfos? reponse,
  InfoRestaurant info,
  AvisInfo? avis,
) {
  final montrees = {...?reponse?.montrees}..remove(info);
  final vues = {...?reponse?.vues}..remove(info);
  final contre = {...?reponse?.contre}..remove(info);
  switch (avis) {
    case AvisInfo.confirme:
      vues.add(info);
      montrees.add(info);
    case AvisInfo.pasDAccord:
      contre.add(info);
      montrees.add(info);
    case null:
  }
  return ReponseInfos(
    prix: reponse?.prix,
    montrees: montrees,
    vues: vues,
    contre: contre,
    reponduLe: reponse?.reponduLe,
  );
}

/// Sous une info de « Vu sur place » : mon avis, s'il y en a un.
String? libelleMonAvis(AvisInfo? avis) => switch (avis) {
  AvisInfo.confirme => tr.vousConfirmez,
  AvisInfo.pasDAccord => tr.vousNEtesPasD,
  null => null,
};

/// Le message après un avis.
String messageAvis(AvisInfo? avis) => switch (avis) {
  AvisInfo.confirme => tr.merciCEstConfirme,
  AvisInfo.pasDAccord => tr.merciCEstNote,
  null => tr.avisRetire,
};

/// Je peux dire « Je confirme » ou « Pas d'accord » quand j'y suis allé
/// (un moment, pas un souvenir ajouté après coup : [maDerniere]) et que
/// j'ai déjà dit ce que j'y ai vu ([formulaireFini] : à l'instant) :
/// sinon, mon avis compterait pour ma réponse et le formulaire ne me serait
/// plus demandé.
bool peutDonnerSonAvis({
  required DateTime? maDerniere,
  ReponseInfos? reponse,
  bool formulaireFini = false,
}) =>
    maDerniere != null &&
    (formulaireFini ||
        !demanderInfos(maDerniere: maDerniere, reponse: reponse));

/// Ce qui ne peut pas être vrai en même temps : on garde ce que la plus
/// grande part a vu.
const _contraires = [(InfoRestaurant.calme, InfoRestaurant.anime)];

/// Une info affichée sur la fiche : rien de combien l'ont vue, on la
/// confirme ou non (décision du 2026-12-03).
typedef LabelFiche = ({String cle, String libelle, String court});

/// Les infos assez sûres, la plus sûre d'abord.
List<LabelFiche> labelsFiche(ComptesInfos comptes) {
  final sures = {
    for (final MapEntry(key: info, value: compte) in comptes.cases.entries)
      if (infoSure(compte, sensible: info.sensible)) info: compte,
  };
  double part(InfoRestaurant info) => partSure(sures[info]!);
  for (final (a, b) in _contraires) {
    if (!sures.containsKey(a) || !sures.containsKey(b)) continue;
    sures.remove(part(a) >= part(b) ? b : a);
  }
  final rangees = sures.keys.toList()
    ..sort((a, b) {
      final ecart = part(b).compareTo(part(a));
      return ecart != 0 ? ecart : a.index.compareTo(b.index);
    });
  return [
    for (final info in rangees)
      (cle: info.name, libelle: info.libelle, court: info.court),
  ];
}

/// La tranche de prix du restaurant (1 à 4) : celle du milieu, quand au
/// moins [personnesMinimum] personnes ont répondu (une réponse farfelue ne la
/// déplace pas, une moyenne si).
int? prixFiche(ComptesInfos comptes) {
  final total = comptes.prix.values.fold(0, (a, b) => a + b);
  if (total < personnesMinimum) return null;
  var vus = 0;
  for (var tranche = 1; tranche <= tranchesPrix.length; tranche++) {
    vus += comptes.prix[tranche] ?? 0;
    if (vus * 2 >= total) return tranche;
  }
  return null;
}

/// On demande ce qu'on a vu à qui y est allé : une fois, puis à nouveau
/// après une nouvelle visite.
bool demanderInfos({required DateTime? maDerniere, ReponseInfos? reponse}) {
  if (maDerniere == null) return false;
  final reponduLe = reponse?.reponduLe;
  if (reponduLe == null) return true;
  return DateTime(
    maDerniere.year,
    maDerniere.month,
    maDerniere.day,
  ).isAfter(reponduLe);
}

/// La place de quelqu'un parmi tous ceux qui sont allés dans un
/// restaurant, dans toute l'app.
class PlaceRestaurant {
  const PlaceRestaurant({
    required this.personneId,
    required this.moi,
    required this.rang,
    required this.jusqua,
    required this.total,
  });

  final String personneId;
  final bool moi;

  /// Sa place, ex æquo compris (deux premiers, puis un troisième).
  final int rang;

  /// Combien y sont allés au moins autant de fois.
  final int jusqua;
  final int total;

  /// Elle ne dit rien quand on est seul, ou que tout le monde est ex æquo.
  bool get ditQuelqueChose => total > 1 && (jusqua < total || rang > 1);
}

/// Le premier moment publié sur Tabl dans un restaurant (la ligne
/// « Découvert par »). Sans [personneId] ni [mois] quand je ne peux pas
/// voir ce moment : « Découvert sur Tabl · 2026 », sans nom.
class Decouverte {
  const Decouverte({
    required this.annee,
    this.mois,
    this.personneId,
    this.moi = false,
    this.pseudo,
    this.photoUrl,
  });

  final int annee;

  /// 1 à 12.
  final int? mois;
  final String? personneId;
  final bool moi;
  final String? pseudo;
  final String? photoUrl;
}

/// Ce que mes abonnements ont fait d'un restaurant, pour les badges de
/// sa fiche (voir `badgesFiche`) : combien y sont allés, combien y sont
/// retournés, et le ressenti (émoji) de chacun de leurs moments.
/// Seulement des moments, jamais un souvenir.
class ChiffresRestaurant {
  const ChiffresRestaurant({
    required this.restaurantId,
    required this.venus,
    required this.revenus,
    this.ressentis = const [],
  });

  final String restaurantId;
  final int venus;
  final int revenus;
  final List<String> ressentis;
}

/// Les paliers montrés.
const paliersTop = [1, 2, 5, 10, 20];

/// « Top 5 % » : le plus petit palier où il tient, ex æquo compris ;
/// `null` au-delà de 20 %.
String? topPlace(PlaceRestaurant place) {
  for (final palier in paliersTop) {
    if (place.jusqua * 100 <= palier * place.total) return tr.topPalier(palier);
  }
  return null;
}

/// « 1er », « 65e », « 1 204e ».
String rangLisible(int rang) => ordinal(rang, chiffres: nombreLisible(rang));
