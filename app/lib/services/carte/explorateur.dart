import 'dart:async';

import 'package:flutter/foundation.dart';

import '../position/position_service.dart';
import '../restaurants/distance.dart';
import 'carte_service.dart';
import 'filtres_carte.dart';
import 'lieu_carte.dart';
import 'presentation_carte.dart';
import '../../l10n/textes.dart';
import 'presentation_carte.dart' as presentation show villeRegardee;

/// Un restaurant posé sur la carte : rien (repliée, la carte en grand)
/// ou sa carte, en bas (entrouverte). Glissée vers le haut, elle ouvre sa
/// fiche ; toute la liste est à part ([Explorateur.enListe]).
enum CranListe { repliee, entrouverte }

/// De près, à partir de ce zoom (un quartier), le réseau étendu s'ajoute
/// de lui-même là où mes abonnements ont moins de
/// [minimumAdressesReseau] adresses à l'écran ; il s'en va quand ils en
/// ont de nouveau [adressesSansReseauEtendu] (en reculant, le plus
/// souvent). L'écart entre les deux évite qu'il clignote au bord.
const zoomReseauEtendu = 14.0;

/// Un restaurant montré sur la carte (sa ville touchée dans le Fil, une
/// recherche) : les rues autour de lui.
const zoomRestaurantMontre = 15.5;
const minimumAdressesReseau = 5;
const adressesSansReseauEtendu = 8;

/// Les lieux d'une vue déjà lus : quand, et combien de fois j'avais écrit.
typedef _Retenus = ({List<LieuCarte> lieux, DateTime lus, int ecritures});

/// Ce que montre l'Explorer, et comment il réagit : les lieux du mode
/// (filtres appliqués par la base), la zone regardée, l'adresse en avant
/// et le cran de la liste, les photos déjà signées.
///
/// L'écran lui transmet les gestes (toucher un lieu, la carte, balayer,
/// changer de mode ou de filtres) et affiche ce qu'il en dit ; quand un
/// geste ouvre un lieu, la méthode le rend, et l'écran y amène la caméra.
/// Tout se vérifie ici sans carte ni écran.
class Explorateur extends ChangeNotifier {
  Explorateur({
    required this._carte,
    this._filtres = const FiltresCarte(),
    this._cran = CranListe.entrouverte,
    this.delaiFermeture = const Duration(milliseconds: 80),
    this._maintenant = DateTime.now,
    this._ecritures = _aucuneEcriture,
  });

  final CarteService _carte;

  /// Un tap sur la carte ferme l'aperçu, mais ce temps-là plus tard : si
  /// ce tap était en fait sur un lieu, son ouverture l'annule.
  final Duration delaiFermeture;

  final DateTime Function() _maintenant;

  /// Combien de fois j'ai écrit dans la base (`EtatReseau.ecritures`) : un
  /// moment publié, une envie… et les lieux déjà lus sont à relire.
  final int Function() _ecritures;
  static int _aucuneEcriture() => 0;

  ModeExplorer _mode = ModeExplorer.cercle;
  FiltresCarte _filtres;
  TriCercle _tri = TriCercle.recents;
  CranListe _cran;

  /// La Belgique tant que la carte n'a pas dit ce qu'elle montre.
  ZoneCarte _zone = const ZoneCarte(
    sud: 49.4,
    ouest: 2.5,
    nord: 51.6,
    est: 6.5,
  );
  double _zoom = 6.5;

  /// Les lieux du mode, tels que la base les a rendus (mon réseau).
  List<LieuCarte> _lieux = const [];

  /// Ceux du réseau étendu autour de la zone regardée ([_zoneEtendue]),
  /// montrés seulement quand [reseauEtenduMontre].
  List<LieuCarte> _etendus = const [];
  ZoneCarte? _zoneEtendue;
  double _zoomEtendu = 0;
  List<String>? _categoriesEtendues;
  int _demandeEtendue = 0;

  /// Le réseau étendu venu de lui-même ([reseauEtenduAuto]), et retiré
  /// par sa puce : il ne revient plus seul, tant qu'on ne le redemande
  /// pas dans les filtres.
  bool _etenduAuto = false;
  bool _etenduRetire = false;
  int _avisEtendu = 0;

  /// Ce qui est montré : [_lieux], puis ceux du réseau étendu qui n'y
  /// sont pas déjà ; recomposé à chaque changement ([_notifier]).
  List<LieuCarte> _tous = const [];

  /// Les lieux déjà lus de chaque vue, avec ces filtres : d'Amis à Moi et
  /// retour, la carte les remontre tout de suite, et la base n'est
  /// relue que s'ils ont plus de [_fraicheur], ou si j'ai écrit quelque
  /// chose depuis ([_aJour]).
  final Map<String, _Retenus> _retenus = {};
  static const _fraicheur = Duration(minutes: 2);

  bool _aJour(_Retenus? r) =>
      r != null &&
      r.ecritures == _ecritures() &&
      _maintenant().difference(r.lus) < _fraicheur;

  bool _chargement = false;
  bool _chargeUneFois = false;
  bool _enErreur = false;
  int _demande = 0;

  Coordonnees? _position;

  LieuCarte? _selection;
  Timer? _fermetureEnAttente;

  /// Les adresses affichables des photos déjà demandées, par chemin.
  final Map<String, String> _photos = {};
  final Set<String> _photosDemandees = {};

  /// Les photos demandées pendant cette image, signées ensemble.
  final Set<String> _photosEnAttente = {};
  Timer? _envoiPhotos;

  bool _enListe = false;

  bool _ferme = false;

  // ---------------------------------------------------------------
  //  Ce qu'il montre
  // ---------------------------------------------------------------

  /// Abonnements, envies, mes adresses, ou la Constellation.
  ModeExplorer get mode => _mode;
  FiltresCarte get filtres => _filtres;
  TriCercle get tri => _tri;

  /// Où en est la liste posée sur la carte.
  CranListe get cran => _cran;

  ZoneCarte get zone => _zone;
  double get zoom => _zoom;

  /// Tous les lieux du mode, chargés d'un coup pour le monde entier : les
  /// bulles chiffrées comptent juste à tous les zooms, et déplacer la
  /// carte ne demande rien de plus à la base. Puis, quand
  /// [reseauEtenduMontre], ceux du réseau étendu autour de la zone
  /// regardée.
  List<LieuCarte> get lieux => _tous;

  /// Le réseau étendu (les abonnements de mes abonnements) s'ajoute à la
  /// vue de mes abonnements : demandé dans les filtres, ou de lui-même
  /// de près ([zoomReseauEtendu]) quand mes abonnements ont moins de
  /// [minimumAdressesReseau] adresses à l'écran. Jamais avec un filtre
  /// qu'il ne sait pas suivre ([FiltresCarte.permetReseauEtendu]).
  bool get reseauEtenduMontre => _reseauEtenduAvec(_filtres, _lieux);

  /// Le réseau étendu est venu de lui-même (peu d'adresses à l'écran),
  /// sans être demandé dans les filtres : sa puce le dit, et le retire
  /// ([retirerReseauEtenduAuto]).
  bool get reseauEtenduAuto =>
      _etenduAuto && !_filtres.reseauEtendu && reseauEtenduMontre;

  /// Grandit chaque fois que le réseau étendu vient de lui-même : l'écran
  /// prévient alors, une fois, pour qu'on ne soit pas perdu.
  int get avisReseauEtendu => _avisEtendu;
  bool get chargement => _chargement;
  bool get chargeUneFois => _chargeUneFois;
  bool get enErreur => _enErreur;
  Coordonnees? get position => _position;

  /// Le lieu qu'on a touché (sur la carte ou dans la liste) ; `null` :
  /// aucun.
  LieuCarte? get selection => _selection;

  /// L'adresse en avant, en grand en tête de la liste : celle qu'on a
  /// touchée, sinon la première de la zone regardée dans l'ordre du tri.
  LieuCarte? get enAvant => _selection ?? lieuxListe.firstOrNull;

  /// Toute la liste de la zone, en lignes, à la place de la carte : le
  /// bouton « Liste » l'ouvre, « Carte » ramène (maquette « Explorer,
  /// carte et liste », piste C, 2026-12-22).
  bool get enListe => _enListe;

  /// Les lieux dans la zone regardée.
  List<LieuCarte> get lieuxVisibles => [
    for (final l in _tous)
      if (_zone.contient(l.latitude, l.longitude)) l,
  ];

  /// Les lieux hors de la zone regardée.
  List<LieuCarte> get lieuxAilleurs => [
    for (final l in _tous)
      if (!_zone.contient(l.latitude, l.longitude)) l,
  ];

  List<VilleCercle> get villes => villesDuCercle(_lieux);

  /// La ville regardée : la plus proche du centre de la carte, si on est
  /// assez près pour que ça ait un sens.
  VilleCercle? get villeRegardee {
    if (_zoom < 8) return null;
    return presentation.villeRegardee(
      villes,
      (_zone.sud + _zone.nord) / 2,
      (_zone.ouest + _zone.est) / 2,
    );
  }

  /// Ce que dit la liste quand elle n'a aucune adresse à mettre en avant ;
  /// `null` quand elle en a une.
  String? get messageVide {
    if (enAvant != null) return null;
    if (_enErreur && !_chargeUneFois) {
      return tr.lesAdressesNOntPas;
    }
    if (!_chargeUneFois) return tr.chargement;
    if (_tous.isEmpty) return rienDuTout;
    return compte(0);
  }

  /// Les débuts : on ne suit encore personne qui ait partagé une adresse
  /// (vue de ses abonnements, sans filtre, chargée sans erreur). L'écran
  /// montre alors la carte floutée et une invitation, plutôt qu'une liste
  /// vide.
  bool get debuts =>
      _mode == ModeExplorer.cercle &&
      _chargeUneFois &&
      _lieux.isEmpty &&
      _filtres.nombreActifs == 0;

  /// Rien dans la zone regardée, mais des adresses ailleurs : de quoi aller
  /// voir ses villes.
  bool get rienIciMaisAilleurs =>
      enAvant == null && _chargeUneFois && _tous.isNotEmpty;

  /// « 12 adresses de votre cercle », selon le mode.
  String compte(int n) => switch (_mode) {
    ModeExplorer.cercle => adressesDuCercle(n),
    ModeExplorer.envies => switch (n) {
      0 => tr.aucuneEnvieIci,
      1 => tr.n1AdresseGardeePourPlus,
      _ => tr.nAdressesGardeesPourPlus(n),
    },
    ModeExplorer.mesAdresses || ModeExplorer.maCarte => switch (n) {
      0 => tr.vousNEtesEncoreAlle,
      1 => tr.n1AdresseOuVousEtes,
      _ => tr.nAdressesOuVousEtes(n),
    },
  };

  /// Rien du tout dans ce mode (pas seulement ici).
  String get rienDuTout => switch (_mode) {
    ModeExplorer.cercle =>
      _filtres.nombreActifs > 0
          ? tr.aucuneAdresseDeVosProches
          : tr.vosProchesNOntEncore,
    ModeExplorer.envies => tr.aucuneEnviePourLInstant,
    ModeExplorer.mesAdresses ||
    ModeExplorer.maCarte => tr.vosSouvenirsApparaitrontIciA,
  };

  /// La grille : les lieux de la zone regardée, dans l'ordre du tri ;
  /// pour la Constellation, tous (elle raconte toute mon histoire, ville par
  /// ville).
  List<LieuCarte> get lieuxListe => trierLieux(
    _mode == ModeExplorer.maCarte ? _lieux : lieuxVisibles,
    _tri,
    position: _position,
  );

  /// À quelle distance de moi, si ma position est connue.
  double? distance(LieuCarte lieu) {
    final p = _position;
    if (p == null) return null;
    return distanceEnMetres(
      p.latitude,
      p.longitude,
      lieu.latitude,
      lieu.longitude,
    );
  }

  /// La photo de [lieu] dans sa ligne de la liste (sa miniature), une
  /// fois signée. Pas encore : elle est demandée, avec toutes celles des
  /// lignes qui s'affichent en même temps, en une seule fois ; seulement
  /// pour ce qui s'affiche.
  String? photo(LieuCarte lieu) {
    final chemin = lieu.cheminPhoto;
    if (chemin == null) return null;
    final lien = _photos[chemin];
    if (lien == null && !_ferme && _photosDemandees.add(chemin)) {
      _photosEnAttente.add(chemin);
      _envoiPhotos ??= Timer(Duration.zero, _signerPhotos);
    }
    return lien;
  }

  // ---------------------------------------------------------------
  //  Les gestes
  // ---------------------------------------------------------------

  /// Recharge les lieux du mode avec les filtres actuels. Rend `false` si
  /// la base a refusé (l'écran le dit) ; une réponse arrivée après une
  /// demande plus récente est ignorée.
  Future<bool> charger() => _chargerAvec(() async {
    final mode = _mode;
    return (
      mode,
      await _carte.lieuxReseau(ZoneCarte.monde, _filtres, mode: mode),
    );
  });

  /// L'Explorer s'ouvre (ou la Constellation se referme) sur les
  /// abonnements. S'ils n'ont encore rien à montrer mais qu'on a ses
  /// propres adresses : « Mes adresses », plutôt qu'une carte floutée
  /// (toucher « Amis » les montre quand même). Même retour que
  /// [charger].
  Future<bool> ouvrirSurLesAbonnements() {
    if (_mode != ModeExplorer.cercle) {
      _mode = ModeExplorer.cercle;
      _selection = null;
      _lieux = const [];
      // Pas encore lus : ni « débuts », ni « rien ici » en attendant.
      _chargeUneFois = false;
    }
    if (_filtres.nombreActifs > 0) return charger();
    return _chargerAvec(() async {
      final cercle = await _carte.lieuxReseau(
        ZoneCarte.monde,
        _filtres,
        mode: ModeExplorer.cercle,
      );
      if (cercle.isNotEmpty) return (ModeExplorer.cercle, cercle);
      final miens = await _carte.lieuxReseau(
        ZoneCarte.monde,
        _filtres,
        mode: ModeExplorer.mesAdresses,
      );
      return miens.isEmpty
          ? (ModeExplorer.cercle, cercle)
          : (ModeExplorer.mesAdresses, miens);
    });
  }

  /// Lit les lieux (et le mode où les montrer) ; une réponse arrivée
  /// après une demande plus récente est ignorée.
  Future<bool> _chargerAvec(
    Future<(ModeExplorer, List<LieuCarte>)> Function() lire,
  ) async {
    final numero = ++_demande;
    // Avant de lire : ce que j'écris pendant la lecture n'y est pas.
    final ecritures = _ecritures();
    _chargement = true;
    _notifier();
    try {
      final (mode, lieux) = await lire();
      if (_ferme || numero != _demande) return true;
      _mode = mode;
      _lieux = lieux;
      _retenus[mode.valeur] = (
        lieux: lieux,
        lus: _maintenant(),
        ecritures: ecritures,
      );
      _chargeUneFois = true;
      _enErreur = false;
      _reevaluerReseauEtenduAuto();
      // Le lieu ouvert, à jour (ou fermé s'il n'est plus là).
      final s = _selection;
      if (s != null) {
        _selection = [
          ...lieux,
          ..._etendus,
        ].where((l) => l.cle == s.cle).firstOrNull;
      }
      _notifier();
      _suivreReseauEtendu();
      return true;
    } catch (e) {
      debugPrint('Explorateur: chargement : $e');
      if (_ferme || numero != _demande) return true;
      _enErreur = true;
      return false;
    } finally {
      if (!_ferme && numero == _demande) {
        _chargement = false;
        _notifier();
      }
    }
  }

  /// De retour d'une page ouverte depuis la carte (la fiche d'un
  /// restaurant) : les lieux ne sont relus que si quelque chose a pu y
  /// changer. Même retour que [charger].
  Future<bool> revenir() =>
      !_enErreur && _aJour(_retenus[_mode.valeur]) && !_chargement
      ? Future.value(true)
      : charger();

  /// Change de mode : ce qui était ouvert se ferme, les lieux du nouveau
  /// mode se chargent. Même retour que [charger].
  Future<bool> choisirMode(ModeExplorer mode) {
    if (mode == _mode) return Future.value(true);
    // Mes adresses et la Constellation montrent les mêmes lieux : rien à
    // recharger.
    final memesLieux =
        mode.valeur == _mode.valeur && _chargeUneFois && !_enErreur;
    _mode = mode;
    _selection = null;
    if (memesLieux) {
      _reevaluerReseauEtenduAuto();
      _notifier();
      _suivreReseauEtendu();
      return Future.value(true);
    }
    final retenus = _retenus[mode.valeur];
    _lieux = retenus?.lieux ?? const [];
    if (retenus != null) {
      // Une lecture partie pour l'autre vue ne doit pas la ramener.
      _demande++;
      _chargement = false;
      _enErreur = false;
      _reevaluerReseauEtenduAuto();
      _notifier();
      _suivreReseauEtendu();
      if (_aJour(retenus)) return Future.value(true);
    } else {
      _notifier();
    }
    return charger();
  }

  /// Une carte demandée d'un autre écran (une liste, une personne, une
  /// Table) : les abonnements, avec ces filtres. Même retour que
  /// [charger].
  Future<bool> ouvrirAvec(FiltresCarte filtres) {
    // On l'a demandée pour la voir : la carte, pas la liste.
    _enListe = false;
    if (_mode != ModeExplorer.cercle) {
      _mode = ModeExplorer.cercle;
      _lieux = const [];
      // Pas encore lus : ni « débuts », ni « rien ici » en attendant.
      _chargeUneFois = false;
    }
    return appliquerFiltres(filtres);
  }

  /// D'autres filtres : ce qui était ouvert se ferme, les lieux se
  /// rechargent. Même retour que [charger].
  Future<bool> appliquerFiltres(FiltresCarte filtres) {
    // Redemandé dans les filtres : il pourra de nouveau venir seul.
    if (filtres.reseauEtendu) _etenduRetire = false;
    _filtres = filtres;
    _retenus.clear();
    _selection = null;
    _reevaluerReseauEtenduAuto();
    _notifier();
    return charger();
  }

  /// La puce du réseau étendu venu de lui-même, touchée : il s'en va et
  /// ne revient plus seul.
  void retirerReseauEtenduAuto() {
    if (!_etenduAuto) return;
    _etenduAuto = false;
    _etenduRetire = true;
    if (_selection?.duReseauEtendu ?? false) _selection = null;
    _notifier();
  }

  /// Combien d'adresses l'en-tête compterait avec [filtres], dans la
  /// zone regardée : « Voir 12 adresses » tient parole.
  Future<int> compterAvec(FiltresCarte filtres) async {
    final lieux = await _carte.lieuxReseau(
      ZoneCarte.monde,
      filtres,
      mode: _mode,
    );
    final ici = lieux
        .where((l) => _zone.contient(l.latitude, l.longitude))
        .length;
    if (!_reseauEtenduAvec(filtres, lieux)) return ici;
    try {
      final deja = {for (final l in lieux) l.cle};
      final etendus = await _carte.lieuxReseauEtendu(
        _zone,
        categories: filtres.categories,
      );
      return ici +
          etendus
              .where(
                (l) =>
                    !deja.contains(l.cle) &&
                    _zone.contient(l.latitude, l.longitude),
              )
              .length;
    } catch (e) {
      debugPrint('Explorateur: compte du réseau étendu : $e');
      return ici;
    }
  }

  /// La carte dit ce qu'elle montre.
  void voirZone(ZoneCarte zone, double zoom) {
    _zone = zone;
    _zoom = zoom;
    _reevaluerReseauEtenduAuto();
    _notifier();
    _suivreReseauEtendu();
  }

  /// Le téléphone dit où l'on est (pour trier et dire les distances,
  /// jamais pour l'enregistrer).
  void positionConnue(Coordonnees position) {
    _position = position;
    _notifier();
  }

  /// Le bouton « Liste » (`true`) ou « Carte » : toute la liste, ou la
  /// carte. La liste cache la carte d'un restaurant touché.
  void montrerListe(bool enListe) {
    if (enListe == _enListe) return;
    _enListe = enListe;
    if (enListe) {
      _fermetureEnAttente?.cancel();
      _cran = CranListe.repliee;
    }
    _notifier();
  }

  /// La carte du restaurant se montre ou se cache (glissée vers le bas) ;
  /// l'adresse en avant reste la même.
  void choisirCran(CranListe cran) {
    if (cran == _cran) return;
    _cran = cran;
    _notifier();
  }

  void choisirTri(TriCercle tri) {
    _tri = tri;
    _notifier();
  }

  /// Un tap sur la carte, ailleurs que sur un lieu : la liste se replie et
  /// l'adresse en avant redevient la plus pertinente, après
  /// [delaiFermeture] (si ce tap était en fait sur un lieu, son ouverture
  /// l'annule).
  void toucherCarte() {
    _fermetureEnAttente?.cancel();
    _fermetureEnAttente = Timer(delaiFermeture, () {
      if (_selection == null && _cran == CranListe.repliee) return;
      _selection = null;
      _cran = CranListe.repliee;
      _notifier();
    });
  }

  /// Un tap sur un lieu de la carte : il passe en avant, la liste
  /// entrouverte. Rend le lieu, où amener la caméra ; `null` s'il n'est
  /// plus là.
  LieuCarte? toucherLieu(String cle) {
    _fermetureEnAttente?.cancel();
    final lieu = _trouver(cle);
    if (lieu == null) return null;
    _enListe = false;
    _cran = CranListe.entrouverte;
    _choisir(lieu);
    return lieu;
  }

  /// Une ligne touchée dans la liste : la carte revient, ce restaurant
  /// en avant, sa carte montrée. Rend le lieu, où amener la caméra ;
  /// `null` s'il n'est plus là.
  LieuCarte? choisirDansListe(String cle) {
    final lieu = _trouver(cle);
    if (lieu == null) return null;
    _enListe = false;
    _cran = CranListe.entrouverte;
    _choisir(lieu);
    return lieu;
  }

  /// L'adresse d'à côté dans la liste, dans l'ordre du tri : la suivante
  /// ([sens] = 1) ou la précédente (-1). La liste boucle : après la
  /// dernière revient la première. `null` s'il n'y en a pas d'autre.
  LieuCarte? voisin(int sens) {
    final liste = lieuxListe;
    if (liste.isEmpty) return null;
    final ici = liste.indexWhere((l) => l.cle == enAvant?.cle);
    // En avant mais hors de la zone regardée : on entre dans la liste.
    if (ici < 0) return sens > 0 ? liste.first : liste.last;
    if (liste.length < 2) return null;
    return liste[(ici + sens) % liste.length];
  }

  /// Un glissé sur l'adresse en avant : sa voisine ([voisin]) passe en
  /// avant, la liste reste où elle est. Rend le lieu, où amener la caméra.
  LieuCarte? glisser(int sens) {
    final lieu = voisin(sens);
    if (lieu != null) _choisir(lieu);
    return lieu;
  }

  /// Montrer [lieu] sur la carte, de près, en avant dans la liste
  /// entrouverte.
  void montrerSurLaCarte(LieuCarte lieu) {
    _enListe = false;
    _cran = CranListe.entrouverte;
    _choisir(lieu);
  }

  /// Plus de lieu touché : l'adresse en avant redevient la plus
  /// pertinente.
  void fermer() {
    if (_selection == null) return;
    _selection = null;
    _notifier();
  }

  /// « Enregistrer » : le lieu entre dans mes envies ou en sort. Optimiste :
  /// l'étiquette change tout de suite, et revient si la base refuse.
  /// Rend le nouvel état enregistré, ou `null` si la base a refusé.
  Future<bool?> basculerEnvie(LieuCarte lieu) async {
    final envie = !lieu.estEnvie;
    _marquerEnvie(lieu.cle, envie);
    try {
      final id = await _carte.idRestaurant(lieu);
      await _carte.basculerEnvie(id, envie: envie);
      return envie;
    } catch (e) {
      debugPrint('Explorateur: envie : $e');
      if (!_ferme) _marquerEnvie(lieu.cle, !envie);
      return null;
    }
  }

  @override
  void dispose() {
    _ferme = true;
    _fermetureEnAttente?.cancel();
    _envoiPhotos?.cancel();
    super.dispose();
  }

  // ---------------------------------------------------------------
  //  Dedans
  // ---------------------------------------------------------------

  LieuCarte? _trouver(String cle) =>
      _tous.where((l) => l.cle == cle).firstOrNull;

  /// [reseauEtenduMontre], pour [filtres] et les lieux de mon réseau
  /// [reseau] : demandé, venu de lui-même, ou qui viendrait avec ces
  /// lieux-là.
  bool _reseauEtenduAvec(FiltresCarte filtres, List<LieuCarte> reseau) {
    if (_mode != ModeExplorer.cercle || !_chargeUneFois) return false;
    if (!filtres.permetReseauEtendu) return false;
    if (filtres.reseauEtendu) return true;
    if (_etenduRetire) return false;
    if (identical(reseau, _lieux)) return _etenduAuto;
    return _vientDeLuiMeme(
      _etenduAuto,
      _adressesIci(reseau, adressesSansReseauEtendu),
    );
  }

  /// La règle du réseau étendu venu de lui-même, avec son écart : déjà
  /// là, il reste tant que mes abonnements ont moins de
  /// [adressesSansReseauEtendu] adresses ici ; sinon, il vient de près
  /// sous [minimumAdressesReseau].
  bool _vientDeLuiMeme(bool dejaLa, int ici) => dejaLa
      ? ici < adressesSansReseauEtendu
      : _zoom >= zoomReseauEtendu && ici < minimumAdressesReseau;

  /// Combien de [lieux] dans la zone regardée, compté jusqu'à [jusqua].
  int _adressesIci(List<LieuCarte> lieux, int jusqua) {
    var ici = 0;
    for (final l in lieux) {
      if (_zone.contient(l.latitude, l.longitude) && ++ici >= jusqua) break;
    }
    return ici;
  }

  /// Le réseau étendu vient de lui-même de près, là où mes abonnements
  /// ont moins de [minimumAdressesReseau] adresses à l'écran (l'écran est
  /// prévenu : [avisReseauEtendu]), et s'en va quand ils en ont de
  /// nouveau [adressesSansReseauEtendu].
  void _reevaluerReseauEtenduAuto() {
    // Hors de la vue Abonnements, il attend : en y revenant, il est
    // encore là, sans nouvel avis.
    if (_mode != ModeExplorer.cercle || !_chargeUneFois) return;
    if (!_filtres.permetReseauEtendu ||
        _filtres.reseauEtendu ||
        _etenduRetire) {
      _etenduAuto = false;
      return;
    }
    final avant = _etenduAuto;
    _etenduAuto = _vientDeLuiMeme(
      avant,
      _adressesIci(_lieux, adressesSansReseauEtendu),
    );
    if (_etenduAuto && !avant) _avisEtendu++;
  }

  /// Demande le réseau étendu autour de la zone regardée quand il doit
  /// être montré et que ce qu'on a ne la couvre plus : sortie de la zone
  /// déjà demandée, zoom de deux crans plus près (de loin, la base n'a
  /// rendu que les plus connus), ou une autre cuisine.
  void _suivreReseauEtendu() {
    if (!reseauEtenduMontre) return;
    final categories = _filtres.categories;
    final deja = _zoneEtendue;
    if (deja != null &&
        deja.contientZone(_zone) &&
        _zoom - _zoomEtendu < 2 &&
        listEquals(_categoriesEtendues, categories)) {
      return;
    }
    _chargerReseauEtendu(_zone.elargie(0.5), categories);
  }

  Future<void> _chargerReseauEtendu(
    ZoneCarte zone,
    List<String>? categories,
  ) async {
    final numero = ++_demandeEtendue;
    _zoneEtendue = zone;
    _zoomEtendu = _zoom;
    _categoriesEtendues = categories;
    try {
      final lieux = await _carte.lieuxReseauEtendu(
        zone,
        categories: categories,
      );
      if (_ferme || numero != _demandeEtendue) return;
      _etendus = lieux;
      _notifier();
    } catch (e) {
      debugPrint('Explorateur: réseau étendu : $e');
      // À redemander au prochain mouvement.
      if (numero == _demandeEtendue) _zoneEtendue = null;
    }
  }

  /// [lieux] : ceux de mon réseau, puis, quand [reseauEtenduMontre],
  /// ceux du réseau étendu qui n'y sont pas déjà.
  List<LieuCarte> _composer() {
    if (_etendus.isEmpty || !reseauEtenduMontre) return _lieux;
    final deja = {for (final l in _lieux) l.cle};
    return [
      ..._lieux,
      for (final l in _etendus)
        if (!deja.contains(l.cle)) l,
    ];
  }

  void _choisir(LieuCarte lieu) {
    _selection = lieu;
    _notifier();
  }

  void _marquerEnvie(String cle, bool envie) {
    List<LieuCarte> marquer(List<LieuCarte> lieux) => [
      for (final l in lieux)
        if (l.cle == cle) l.copierAvec(estEnvie: envie) else l,
    ];
    _lieux = marquer(_lieux);
    _etendus = marquer(_etendus);
    // Les autres vues le savent aussi ; celle des envies est à relire, un
    // lieu y entre ou en sort.
    _retenus.remove(ModeExplorer.envies.valeur);
    _retenus.updateAll(
      (_, r) => (lieux: marquer(r.lieux), lus: r.lus, ecritures: r.ecritures),
    );
    final s = _selection;
    if (s != null && s.cle == cle) _selection = s.copierAvec(estEnvie: envie);
    _notifier();
  }

  /// Signe d'un coup les photos demandées par [photo] ; une photo que la
  /// base refuse de signer n'est pas redemandée.
  Future<void> _signerPhotos() async {
    _envoiPhotos = null;
    final chemins = {..._photosEnAttente};
    _photosEnAttente.clear();
    if (chemins.isEmpty || _ferme) return;
    try {
      final liens = await _carte.photos(chemins);
      if (_ferme) return;
      _photos.addAll(liens);
      notifyListeners();
    } catch (e) {
      debugPrint('Explorateur: photos : $e');
      _photosDemandees.removeAll(chemins);
    }
  }

  void _notifier() {
    if (_ferme) return;
    _tous = _composer();
    notifyListeners();
  }
}
