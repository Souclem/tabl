import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Les premiers pas, une fois connecté : à sa première ouverture, chaque
/// écran s'explique en quelques bulles, sous un voile qui montre où
/// toucher. Un fil les relie, de la bienvenue au premier repas publié, en
/// sept étapes (« Premiers pas · 3/7 ») : comprendre le Fil, remplir son
/// profil avec ses repas d'avant, voir sa couverture et son ciel prendre
/// vie, suivre des personnes, découvrir la carte, publier.
///
/// Ce module décide seul : quelles bulles, dans quel ordre, et ce qui a
/// déjà été vu (retenu sur le téléphone, pour chaque compte, voir
/// [MemoirePremiersPas]). Les écrans lui disent où ils en sont
/// ([SituationGuide]) ; le voile et la bulle ne font qu'afficher.
/// Décisions : docs/decisions.md, « Premiers pas ».
enum EcranGuide { fil, profil, importRepas, constellation, explorer, camera }

/// Ce qui ouvre une visite : l'arrivée sur l'écran, ou, dans la caméra,
/// la première photo.
enum DeclencheurGuide { arrivee, photo }

/// Les films des bulles : l'écran tel qu'il sera, en petit.
enum ApercuGuide {
  fil,
  profil,
  constellation,
  personnes,
  carte,
  creation,
  moment,
}

/// Les écrans qui ont la barre de navigation : un relais (« Ensuite »)
/// pointe sur la barre ou sur l'écran, il ne se montre que là.
bool _avecBarre(EcranGuide e) =>
    e == EcranGuide.fil || e == EcranGuide.profil || e == EcranGuide.explorer;

/// Ce que l'app sait de l'utilisateur et de l'écran ouvert. Chaque écran
/// donne ce qu'il sait (`null` : il ne le sait pas) ; le reste garde sa
/// dernière valeur connue ([avec]).
class SituationGuide {
  const SituationGuide({
    this.publicationsDuFil,
    this.publicationsDesAutres,
    this.moments,
    this.souvenirs,
    this.abonnements,
    this.adressesDesAbonnements,
    this.surMesAdresses,
    this.profilPrive,
  });

  /// Les publications du Fil (0 : le Fil est vide).
  final int? publicationsDuFil;

  /// Celles d'autres personnes que soi.
  final int? publicationsDesAutres;

  /// Ses moments, souvenirs compris (le compteur du profil).
  final int? moments;

  /// Ses repas passés (souvenirs).
  final int? souvenirs;

  /// Les personnes qu'on suit.
  final int? abonnements;

  /// La carte des abonnements a des adresses.
  final bool? adressesDesAbonnements;

  /// L'Explorer est ouvert sur « Mes adresses ».
  final bool? surMesAdresses;

  final bool? profilPrive;

  SituationGuide avec(SituationGuide n) => SituationGuide(
    publicationsDuFil: n.publicationsDuFil ?? publicationsDuFil,
    publicationsDesAutres: n.publicationsDesAutres ?? publicationsDesAutres,
    moments: n.moments ?? moments,
    souvenirs: n.souvenirs ?? souvenirs,
    abonnements: n.abonnements ?? abonnements,
    adressesDesAbonnements: n.adressesDesAbonnements ?? adressesDesAbonnements,
    surMesAdresses: n.surMesAdresses ?? surMesAdresses,
    profilPrive: n.profilPrive ?? profilPrive,
  );

  bool get filVide => (publicationsDuFil ?? 0) == 0;

  /// Des abonnements, et de quoi les voir.
  bool get avecAbonnements =>
      (abonnements ?? 0) > 0 ||
      (publicationsDesAutres ?? 0) > 0 ||
      (adressesDesAbonnements ?? false);

  bool get profilVide => (moments ?? 0) == 0 && (souvenirs ?? 0) == 0;

  /// Des adresses à montrer : ses repas, ou ceux de ses abonnements.
  bool get aDesAdresses => (souvenirs ?? 0) > 0 || avecAbonnements;
}

typedef TexteGuide = String Function(SituationGuide s);
typedef ConditionGuide = bool Function(SituationGuide s);

/// Une bulle.
class EtapeGuide {
  EtapeGuide({
    required this.id,
    required this.cible,
    required this.titre,
    required this.texte,
    this.si,
    this.toucher = false,
    this.indice,
    this.apercu,
    this.apercuSi,
    this.relais = false,
    this.fin = false,
  });

  final String id;

  /// L'élément que le voile laisse voir (le même nom que sa `TablCible`).
  final String cible;

  final TexteGuide titre;
  final TexteGuide texte;

  /// `null` : toujours.
  final ConditionGuide? si;

  /// La bulle attend qu'on touche la cible elle-même, à travers le voile ;
  /// [indice] le dit (« Touchez Ma carte »).
  final bool toucher;
  final String? indice;

  /// Le film de la bulle ; [apercuSi] : seulement dans cette situation.
  final ApercuGuide? apercu;
  final ConditionGuide? apercuSi;

  /// « Ensuite » : la bulle qui montre l'étape suivante du fil.
  final bool relais;

  /// La dernière bulle des premiers pas.
  final bool fin;

  /// Son étape dans le fil (1 à [nombreEtapesGuide]) ; `null` : hors du
  /// fil (les gestes du Fil, de la caméra…).
  int? get numero => _numeros[id];

  ApercuGuide? apercuPour(SituationGuide s) =>
      apercu != null && (apercuSi?.call(s) ?? true) ? apercu : null;
}

/// Les étapes du fil : Bienvenue, Votre profil, Vos repas d'avant, Votre
/// ciel, Des personnes, La carte, Votre prochain repas.
const nombreEtapesGuide = 7;

const _numeros = {
  'fil-apercu': 1,
  'fil-barre': 1,
  'relais-profil': 2,
  'pro-objectif': 2,
  'pro-importer': 2,
  'imp-astuce': 3,
  'pro-couv-pleine': 4,
  'pro-ciel': 4,
  'ciel-etoiles': 4,
  'relais-retour': 5,
  'relais-personnes': 5,
  'relais-explorer': 6,
  'exp-vues': 6,
  'exp-recherche': 6,
  'relais-repas': 7,
};

/// Les bulles d'un écran, à un moment donné.
class ChapitreGuide {
  const ChapitreGuide({
    required this.id,
    required this.ecran,
    required this.etapes,
    this.declencheur = DeclencheurGuide.arrivee,
    this.si,
    this.fil = false,
  });

  final String id;
  final EcranGuide ecran;
  final DeclencheurGuide declencheur;
  final ConditionGuide? si;

  /// Le chapitre fait partie du fil : sa dernière bulle montre la suite.
  final bool fil;

  final List<EtapeGuide> etapes;
}

/// Une bulle « Ensuite », qui montre l'étape suivante du fil.
class _Relais {
  const _Relais({
    required this.etape,
    required this.ici,
    required this.fait,
    this.attend,
    this.avantTout = false,
  });

  final EtapeGuide etape;

  /// Sur quels écrans elle peut se montrer.
  final bool Function(EcranGuide e) ici;

  /// Déjà fait, d'une façon ou d'une autre (l'écran visité…).
  final bool Function(PremiersPas p, SituationGuide s) fait;

  /// Pas encore : tant que c'est vrai, le fil attend ici.
  final ConditionGuide? attend;

  /// Se montre seule, avant les bulles de l'écran : elles attendront
  /// qu'on y revienne.
  final bool avantTout;
}

String Function(SituationGuide) _t(String texte) =>
    (_) => texte;

/// Les chapitres, dans l'ordre où on les cherche : pour un écran, le
/// premier qui a des bulles à montrer.
final List<ChapitreGuide> chapitresGuide = [
  ChapitreGuide(
    id: 'fil-arrivee',
    ecran: EcranGuide.fil,
    fil: true,
    etapes: [
      EtapeGuide(
        id: 'fil-apercu',
        si: (s) => s.filVide,
        cible: 'fil-contenu',
        apercu: ApercuGuide.fil,
        titre: _t('Bienvenue sur Tabl'),
        texte: _t('Ici défileront les repas des personnes que vous suivez.'),
      ),
      EtapeGuide(
        id: 'fil-barre',
        cible: 'barre',
        titre: (s) => s.filVide ? 'Tout part d’ici' : 'Bienvenue sur Tabl',
        texte: (s) => s.filVide
            ? 'Le Fil, la carte, + pour publier, vos Tables et votre profil.'
            : 'Tout part de cette barre : le Fil, la carte, + pour publier, '
                  'vos Tables et votre profil.',
      ),
    ],
  ),
  ChapitreGuide(
    id: 'fil-publication',
    ecran: EcranGuide.fil,
    si: (s) => (s.publicationsDesAutres ?? 0) > 0,
    etapes: [
      EtapeGuide(
        id: 'fil-ressenti',
        cible: 'pub-ressenti',
        toucher: true,
        indice: 'Touchez l’émoji',
        titre: _t('Le ressenti'),
        texte: _t(
          'L’émoji de l’auteur, et le nombre de ses visites. '
          'Touchez-le pour voir ses notes.',
        ),
      ),
      EtapeGuide(
        id: 'fil-reagir',
        cible: 'pub-reagir',
        titre: _t('Réagir'),
        texte: _t('Un émoji parmi six. Retouchez le vôtre pour le retirer.'),
      ),
      EtapeGuide(
        id: 'fil-signet',
        cible: 'pub-signet',
        titre: _t('Garder l’adresse'),
        texte: _t('Le restaurant rejoint vos Envies, dans l’Explorer.'),
      ),
    ],
  ),
  // Au retour des premiers souvenirs : avant la visite d'arrivée.
  ChapitreGuide(
    id: 'profil-souvenirs',
    ecran: EcranGuide.profil,
    si: (s) => (s.souvenirs ?? 0) > 0,
    etapes: [
      EtapeGuide(
        id: 'pro-couv-pleine',
        cible: 'couverture',
        titre: _t('Votre couverture'),
        texte: _t(
          'Glissez-la : vos villes, vos pays et votre cuisine sont arrivés '
          'avec vos repas.',
        ),
      ),
      EtapeGuide(
        id: 'pro-ciel',
        cible: 'ma-carte',
        toucher: true,
        indice: 'Touchez Ma carte',
        titre: _t('Votre ciel'),
        texte: _t('Chaque restaurant où vous êtes allé y devient une étoile.'),
      ),
    ],
  ),
  ChapitreGuide(
    id: 'profil-arrivee',
    ecran: EcranGuide.profil,
    fil: true,
    etapes: [
      EtapeGuide(
        id: 'pro-objectif',
        si: (s) => s.profilVide,
        cible: 'top3',
        apercu: ApercuGuide.profil,
        titre: _t('Votre Top 3 vous attend'),
        texte: _t('Il se remplit avec vos repas, même ceux d’avant Tabl.'),
      ),
      EtapeGuide(
        id: 'pro-importer',
        si: (s) => s.profilVide,
        cible: 'ajouter-souvenir',
        toucher: true,
        indice: 'Touchez',
        titre: _t('Vos repas d’avant'),
        texte: _t(
          'Choisissez les photos de vos restos : Tabl les range en repas.',
        ),
      ),
      EtapeGuide(
        id: 'pro-couv',
        si: (s) => !s.profilVide && (s.souvenirs ?? 0) == 0,
        cible: 'couverture',
        titre: _t('Vos chiffres'),
        texte: _t(
          'Vos meilleures adresses, vos villes, vos pays. '
          'Changez son style dans ⋯.',
        ),
      ),
      EtapeGuide(
        id: 'pro-souvenir',
        si: (s) => !s.profilVide && (s.souvenirs ?? 0) == 0,
        cible: 'ajouter-souvenir',
        titre: _t('Vos repas d’avant'),
        texte: _t('Ajoutez-les depuis vos photos : la couverture se remplit.'),
      ),
    ],
  ),
  ChapitreGuide(
    id: 'import-arrivee',
    ecran: EcranGuide.importRepas,
    etapes: [
      EtapeGuide(
        id: 'imp-astuce',
        cible: 'choisir-photos',
        titre: _t('Une astuce'),
        texte: _t(
          'Dans le sélecteur, cherchez « Nourriture » : l’iPhone y '
          'retrouve vos plats.',
        ),
      ),
    ],
  ),
  ChapitreGuide(
    id: 'ciel-arrivee',
    ecran: EcranGuide.constellation,
    fil: true,
    etapes: [
      EtapeGuide(
        id: 'ciel-etoiles',
        cible: 'ciel',
        apercu: ApercuGuide.constellation,
        titre: _t('Votre Constellation'),
        texte: _t(
          'Une étoile par restaurant, rangées par pays : votre ciel grandit '
          'à chaque repas.',
        ),
      ),
    ],
  ),
  ChapitreGuide(
    id: 'explorer-arrivee',
    ecran: EcranGuide.explorer,
    fil: true,
    etapes: [
      EtapeGuide(
        id: 'exp-vues',
        cible: 'vues-explorer',
        apercu: ApercuGuide.carte,
        apercuSi: (s) => !s.avecAbonnements,
        titre: _t('Quatre cartes'),
        texte: (s) => (s.surMesAdresses ?? false)
            ? 'Ici, vos adresses. Celles de vos abonnements viendront dans '
                  '« Abonnements ».'
            : 'Vos abonnements, vos Envies, vos adresses, et votre '
                  'Constellation.',
      ),
      EtapeGuide(
        id: 'exp-recherche',
        si: (s) => !s.aDesAdresses,
        cible: 'recherche-explorer',
        titre: _t('Aller ailleurs'),
        texte: _t(
          'Une ville, un quartier, une rue, ou le nom d’un restaurant.',
        ),
      ),
      _liste,
      _filtres,
    ],
  ),
  ChapitreGuide(
    id: 'explorer-adresses',
    ecran: EcranGuide.explorer,
    si: (s) => s.avecAbonnements && !(s.surMesAdresses ?? false),
    etapes: [_liste, _filtres],
  ),
  ChapitreGuide(
    id: 'camera-arrivee',
    ecran: EcranGuide.camera,
    etapes: [
      EtapeGuide(
        id: 'cam-photo',
        cible: 'camera-bas',
        titre: _t('Le plat d’abord'),
        texte: _t(
          'Prenez l’assiette en photo, ou importez-la depuis vos photos.',
        ),
      ),
      EtapeGuide(
        id: 'cam-emojis',
        cible: 'camera-emojis',
        titre: _t('Comment c’était ?'),
        texte: _t('Glissez le doigt sur les visages, relâchez sur le bon.'),
      ),
      EtapeGuide(
        id: 'cam-lieu',
        cible: 'camera-lieu',
        titre: _t('Le restaurant'),
        texte: _t(
          'Proposé d’après votre position. Touchez-le pour en changer.',
        ),
      ),
    ],
  ),
  ChapitreGuide(
    id: 'camera-photo',
    ecran: EcranGuide.camera,
    declencheur: DeclencheurGuide.photo,
    etapes: [
      EtapeGuide(
        id: 'cam-rail',
        cible: 'camera-rail',
        titre: _t('Si vous voulez'),
        texte: _t('Un mot, des notes, qui était là : tout est facultatif.'),
      ),
      EtapeGuide(
        id: 'cam-audience',
        cible: 'camera-audience',
        titre: _t('Qui peut voir'),
        texte: (s) => (s.profilPrive ?? false)
            ? 'Votre profil est privé : « Tout le monde », ce sont vos '
                  'abonnés.'
            : 'Tout le monde, seulement quelques personnes, ou tout le '
                  'monde sauf certaines.',
      ),
      EtapeGuide(
        id: 'cam-publier',
        cible: 'publier',
        apercu: ApercuGuide.moment,
        titre: _t('Publier'),
        texte: _t('Il s’allume avec une photo, le lieu et un ressenti.'),
      ),
    ],
  ),
];

final _liste = EtapeGuide(
  id: 'exp-liste',
  si: (s) => s.avecAbonnements && !(s.surMesAdresses ?? false),
  cible: 'liste-explorer',
  titre: _t('Leurs adresses'),
  texte: _t(
    'Touchez-en une sur la carte, ou tirez cette poignée vers le haut : '
    'une adresse, puis toute la liste.',
  ),
);

final _filtres = EtapeGuide(
  id: 'exp-filtres',
  si: (s) => s.avecAbonnements && !(s.surMesAdresses ?? false),
  cible: 'filtres-explorer',
  titre: _t('Filtres'),
  texte: _t('Une cuisine, les adresses où l’on revient, le réseau étendu…'),
);

/// Dans l'ordre du fil.
final List<_Relais> _relais = [
  _Relais(
    etape: EtapeGuide(
      id: 'relais-profil',
      cible: 'onglet-profil',
      toucher: true,
      relais: true,
      indice: 'Touchez-le',
      titre: _t('Commencez par vous'),
      texte: _t('Sans abonnements, votre profil peut déjà se remplir.'),
    ),
    ici: (e) => e != EcranGuide.profil,
    fait: (p, _) => p._ecranVu(EcranGuide.profil),
  ),
  // Le ciel se referme sur l'Explorer : le fil, lui, repasse par le profil.
  _Relais(
    etape: EtapeGuide(
      id: 'relais-retour',
      cible: 'onglet-profil',
      toucher: true,
      relais: true,
      indice: 'Touchez-le',
      titre: _t('Retour à votre profil'),
      texte: _t('C’est de là qu’on trouve des personnes à suivre.'),
    ),
    ici: (e) => e == EcranGuide.explorer,
    fait: (p, s) =>
        s.avecAbonnements ||
        p._ecranVu(EcranGuide.explorer) ||
        p._vus.contains('relais-retour') ||
        p._vus.contains('relais-personnes'),
    attend: (s) => (s.souvenirs ?? 0) == 0,
    avantTout: true,
  ),
  _Relais(
    etape: EtapeGuide(
      id: 'relais-personnes',
      cible: 'compteur-abonnements',
      toucher: true,
      relais: true,
      apercu: ApercuGuide.personnes,
      indice: 'Touchez abonnements',
      titre: _t('Et maintenant, des personnes'),
      texte: _t(
        'Suivez celles que vous connaissez : leurs repas rempliront votre Fil.',
      ),
    ),
    ici: (e) => e == EcranGuide.profil,
    fait: (p, s) => s.avecAbonnements || p._vus.contains('relais-personnes'),
    attend: (s) => (s.souvenirs ?? 0) == 0,
  ),
  _Relais(
    etape: EtapeGuide(
      id: 'relais-explorer',
      cible: 'onglet-explorer',
      toucher: true,
      relais: true,
      indice: 'Touchez la boussole',
      titre: _t('Ensuite, l’Explorer'),
      texte: (s) => (s.souvenirs ?? 0) > 0
          ? 'Vos adresses y sont déjà, sur la carte.'
          : 'La carte des adresses de vos abonnements.',
    ),
    ici: (e) => e != EcranGuide.explorer,
    fait: (p, _) => p._ecranVu(EcranGuide.explorer),
  ),
  _Relais(
    etape: EtapeGuide(
      id: 'relais-repas',
      cible: 'publier-barre',
      relais: true,
      fin: true,
      apercu: ApercuGuide.creation,
      titre: _t('Votre prochain repas'),
      texte: _t(
        'Au restaurant, touchez + : une photo, un ressenti, et vos abonnés '
        'le voient.',
      ),
    ),
    ici: (e) => e == EcranGuide.explorer,
    fait: (p, _) => p._vus.contains('relais-repas'),
  ),
];

/// Les éléments montrés, tous posés par un `TablCible`.
Set<String> get ciblesGuide => {
  for (final c in chapitresGuide)
    for (final e in c.etapes) e.cible,
  for (final r in _relais) r.etape.cible,
};

/// Une visite : les bulles d'un écran, l'une après l'autre.
class VisiteGuide {
  VisiteGuide._(this.etapes);

  final List<EtapeGuide> etapes;
  int _i = 0;

  int get index => _i;
  EtapeGuide get etape => etapes[_i];
  bool get derniere => _i == etapes.length - 1;

  /// Les bulles du chapitre (hors relais), pour les points de la bulle.
  List<EtapeGuide> get numerotees => [
    for (final e in etapes)
      if (!e.relais) e,
  ];
}

/// Ce qui suit un geste dans la visite.
enum SuiteGuide {
  /// La bulle suivante de la même visite.
  bulleSuivante,

  /// La visite est finie.
  fermee,

  /// La visite est finie, et avec elle les premiers pas.
  premiersPasFinis,
}

/// L'état des premiers pas d'un compte, sur ce téléphone. Prévient quand
/// les bulles peuvent (de nouveau) se montrer : au démarrage, après
/// « Revoir les explications ».
class PremiersPas extends ChangeNotifier {
  PremiersPas(MemoirePremiersPas this._memoire) : _eteint = false;

  /// Ne montre jamais rien : les tests des écrans, qui ne parlent pas des
  /// premiers pas.
  PremiersPas.eteint() : _memoire = null, _eteint = true;

  final MemoirePremiersPas? _memoire;
  final bool _eteint;

  String? _compte;
  final _vus = <String>{};
  SituationGuide _situation = const SituationGuide();

  /// Une bulle « Ensuite » est due à la prochaine arrivée sur un écran
  /// avec la barre ; retenu : l'app peut se fermer entre-temps.
  bool get _relaisDu => _vus.contains(_idRelaisDu);
  set _relaisDu(bool du) {
    final compte = _compte;
    if (compte == null || du == _relaisDu) return;
    du ? _vus.add(_idRelaisDu) : _vus.remove(_idRelaisDu);
    unawaited(_memoire!.retenir(compte, {..._vus}));
  }

  static const _idRelaisDu = 'relais:du';

  /// Un chapitre du fil, sur un écran sans barre (le ciel) : le relais
  /// viendra après sa fermeture.
  bool _relaisApres = false;

  VisiteGuide? _visite;

  /// Ce que [compteId] a déjà vu sur ce téléphone. Rien ne se montre
  /// avant.
  Future<void> demarrer(String compteId) async {
    if (_eteint || _compte == compteId) return;
    arreter();
    final vus = await _memoire!.vus(compteId);
    // Un autre compte est arrivé entre-temps : c'est le sien qui compte.
    if (_compte != null) return;
    _vus
      ..clear()
      ..addAll(vus);
    _compte = compteId;
    notifyListeners();
  }

  /// Le compte est connu : les bulles peuvent se montrer.
  bool get demarre => _compte != null;

  /// Un compte arrive : ce qu'on savait du précédent ne vaut plus, rien
  /// ne se montre avant [demarrer].
  void arreter() {
    _compte = null;
    _visite = null;
    _vus.clear();
    _situation = const SituationGuide();
    _relaisApres = false;
  }

  /// « Revoir les explications » : tout se rejoue, écran par écran.
  Future<void> reinitialiser() async {
    final compte = _compte;
    if (compte == null) return;
    _vus.clear();
    _relaisApres = false;
    _visite = null;
    await _memoire!.retenir(compte, const {});
    notifyListeners();
  }

  /// La visite ouverte.
  VisiteGuide? get visite => _visite;

  /// La situation connue, toutes sources réunies.
  SituationGuide get situation => _situation;

  /// Ce que sait un écran, sans rien ouvrir (un compteur chargé…).
  void apprendre(SituationGuide s) => _situation = _situation.avec(s);

  bool _ecranVu(EcranGuide e) => _vus.contains('ecran:${e.name}');

  List<EtapeGuide> _dues(ChapitreGuide c, SituationGuide s) => [
    for (final e in c.etapes)
      if (!_vus.contains(e.id) && (e.si?.call(s) ?? true)) e,
  ];

  /// Le premier relais du fil pas encore fait, s'il peut se montrer ici.
  /// Un seul à la fois : celui qu'on touche mène ailleurs, le suivant
  /// attend l'arrivée d'après.
  _Relais? _relaisSuivant(EcranGuide ecran, SituationGuide s) {
    for (final r in _relais) {
      if (r.fait(this, s)) continue;
      // Le retour n'est qu'un détour : ailleurs que là où il sert, le fil
      // continue sans lui.
      if (r.avantTout && !r.ici(ecran)) continue;
      return (r.attend?.call(s) ?? false) || !r.ici(ecran) ? null : r;
    }
    return null;
  }

  /// [ecran] arrive (ou, dans la caméra, la première photo) : la visite à
  /// montrer, ou `null`. Une seule à la fois.
  VisiteGuide? aOuvrir(
    EcranGuide ecran, {
    DeclencheurGuide declencheur = DeclencheurGuide.arrivee,
    SituationGuide situation = const SituationGuide(),
  }) {
    if (_eteint || _compte == null || _visite != null) return null;
    final s = _situation = _situation.avec(situation);
    final arrivee = declencheur == DeclencheurGuide.arrivee;
    final relaisDu = arrivee && _relaisDu && _avecBarre(ecran)
        ? _relaisSuivant(ecran, s)
        : null;
    if (relaisDu != null && relaisDu.avantTout) {
      _relaisDu = false;
      return _visite = VisiteGuide._([relaisDu.etape]);
    }
    ChapitreGuide? chapitre;
    for (final c in chapitresGuide) {
      if (c.ecran == ecran &&
          c.declencheur == declencheur &&
          (c.si?.call(s) ?? true) &&
          _dues(c, s).isNotEmpty) {
        chapitre = c;
        break;
      }
    }
    if (arrivee) _retenir('ecran:${ecran.name}');
    if (chapitre != null) {
      final etapes = _dues(chapitre, s);
      if (chapitre.fil || _relaisDu) {
        if (_avecBarre(ecran)) {
          // Une bulle « Touchez » mène déjà quelque part : pas de relais
          // derrière elle.
          final relais = etapes.any((e) => e.toucher)
              ? null
              : _relaisSuivant(ecran, s);
          if (relais != null) etapes.add(relais.etape);
          _relaisDu = false;
        } else if (chapitre.fil) {
          _relaisApres = true;
        }
      }
      return _visite = VisiteGuide._(etapes);
    }
    // Le relais se montre ailleurs : il reste dû.
    if (relaisDu == null) return null;
    _relaisDu = false;
    return _visite = VisiteGuide._([relaisDu.etape]);
  }

  /// « Suivant », ou un toucher n'importe où sur une bulle sans geste.
  SuiteGuide suivant() => _avancer(touchee: false);

  /// La cible d'une bulle « Touchez » a été touchée : l'écran fait ce
  /// qu'elle fait d'habitude, la visite avance. Après un relais, le fil
  /// reprend à l'arrivée suivante.
  SuiteGuide cibleTouchee() => _avancer(touchee: true);

  SuiteGuide _avancer({required bool touchee}) {
    final v = _visite;
    if (v == null) return SuiteGuide.fermee;
    final e = v.etape;
    _retenir(e.id);
    if (touchee && e.relais) _relaisDu = true;
    if (!v.derniere) {
      v._i++;
      return SuiteGuide.bulleSuivante;
    }
    _visite = null;
    if (_relaisApres) _relaisDu = true;
    _relaisApres = false;
    return e.fin ? SuiteGuide.premiersPasFinis : SuiteGuide.fermee;
  }

  /// « Passer » : la visite de cet écran se ferme, ses bulles comptent
  /// comme vues. Sur un relais (« Plus tard »), seule cette bulle part, et
  /// le fil attend le prochain chapitre.
  void passer() {
    final v = _visite;
    if (v == null) return;
    if (v.etape.relais) {
      _retenir(v.etape.id);
    } else {
      for (final e in v.etapes) {
        if (!e.relais) _retenir(e.id);
      }
    }
    _visite = null;
    _relaisDu = false;
    _relaisApres = false;
  }

  /// La cible de la bulle a disparu (l'écran a changé) : la visite se
  /// referme sans rien retenir, elle reviendra.
  void interrompre() {
    _visite = null;
    _relaisApres = false;
  }

  /// Ce que ses chiffres viennent de franchir, à dire une fois : la
  /// couverture qui prend vie (un restaurant), le Top 3 complet (trois), un
  /// pays de plus. `null` : rien de neuf.
  ///
  /// La première lecture sert seulement de point de départ : un compte qui
  /// a déjà ses adresses n'est félicité de rien. Sans [dire] (le profil
  /// n'est pas devant, une bulle est ouverte), le palier attend.
  String? palier({
    required int restaurants,
    required int pays,
    required bool dire,
  }) {
    if (_eteint || _compte == null) return null;
    final atteints = {
      for (final n in const [1, 3])
        if (restaurants >= n) 'palier:restaurants:$n',
      for (var n = 1; n <= pays; n++) 'palier:pays:$n',
    };
    final depart = !_vus.contains('palier:depart');
    final nouveaux = atteints.difference(_vus);
    if (!depart && (nouveaux.isEmpty || !dire)) return null;
    _retenirTout({'palier:depart', ...nouveaux});
    if (depart) return null;
    if (nouveaux.contains('palier:restaurants:3')) {
      return 'Votre Top 3 est complet';
    }
    if (nouveaux.contains('palier:restaurants:1')) {
      return 'Votre couverture a pris vie';
    }
    return 'Un nouveau drapeau sur votre couverture';
  }

  void _retenir(String id) => _retenirTout({id});

  void _retenirTout(Set<String> ids) {
    final compte = _compte;
    if (compte == null || _vus.containsAll(ids)) return;
    _vus.addAll(ids);
    unawaited(_memoire!.retenir(compte, {..._vus}));
  }
}

// --- Ce qui a été vu --------------------------------------------------------

/// Les bulles vues par un compte, sur ce téléphone (comme le ✕ des
/// encarts : une réinstallation les rejoue). Une erreur de lecture vaut
/// « rien » : au pire, une bulle revient.
abstract interface class MemoirePremiersPas {
  Future<Set<String>> vus(String compteId);

  Future<void> retenir(String compteId, Set<String> vus);
}

/// [MemoirePremiersPas] gardée localement, via `shared_preferences`.
class MemoirePremiersPasPreferences implements MemoirePremiersPas {
  static String _cle(String compteId) => 'premiers_pas_$compteId';

  @override
  Future<Set<String>> vus(String compteId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return {...?prefs.getStringList(_cle(compteId))};
    } catch (_) {
      return {};
    }
  }

  @override
  Future<void> retenir(String compteId, Set<String> vus) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_cle(compteId), [...vus]);
    } catch (_) {
      // Pas de stockage : la bulle reviendra au prochain lancement.
    }
  }
}
