import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../config_mapbox.dart';
import '../navigation/fournisseur_services.dart';

import 'ecran_abonnes.dart';
import 'feuille_filtres_explorer.dart';
import 'vues_explorer.dart';
import 'feuille_proposer.dart';
import 'feuille_restaurant.dart';
import 'ouvrir_profil.dart';
import 'premiers_pas.dart';
import 'recherche_explorer.dart';
import 'tables_explorer.dart';

import '../l10n/textes.dart';

/// L'onglet Explorer (refonte du 16 novembre 2026) : « où manger, d'après
/// les gens en qui j'ai confiance ? ». On est toujours sur la carte.
///
/// En haut, sur une ligne : la recherche, les filtres et les vues (Amis,
/// Enregistrement, Moi), qui s'échangent la place quand on cherche. La
/// carte est celle des tables (refonte du 15 décembre 2026) : de près, une
/// étiquette par table ; de loin, des bulles ; du monde entier, la lumière
/// de mes amis, ou mes étoiles dans la vue Moi (l'ancienne Constellation).
/// Sur la carte, la liste des adresses de la zone regardée, qu'on
/// fait glisser entre trois crans : repliée (la barre de navigation se
/// montre), entrouverte (une adresse en grand : celle touchée, sinon la
/// première du tri), ouverte (cette adresse en tête, puis les autres en
/// tuiles). Toucher une tuile la fait monter en tête ; toucher la carte
/// ailleurs replie la liste.
///
/// Suit la charte, et s'ouvre sur la vue où l'on était.
class EcranCarte extends StatefulWidget {
  const EcranCarte({
    super.key,
    required this.carteService,
    this.positionService,
    this.tableService,
    this.abonnementService,
    this.souvenirService,
    this.avisService,
    this.rechercheEndroit,
    this.filtresInitiaux = FiltresCarte.aucun,
    this.estOnglet = true,
    this.afficherCarte = true,
    this.onImmersion,
    this.onDeplacement,
    this.demandesMaCarte = 0,
    this.personneFiltree,
    this.restaurantAMontrer,
    this.cadrage,
  });

  final CarteService carteService;

  /// `null` : la carte démarre sur la Belgique, sans bouton "ma position"
  /// ni distances.
  final PositionService? positionService;

  /// Pour le filtre "Une Table" et la fiche. `null` : pas de filtre.
  final TableService? tableService;

  /// Pour le filtre "Personnes" (celles que je suis). `null` : masqué.
  final AbonnementService? abonnementService;

  /// Pour la fiche d'un restaurant. `null` : pas de fiche.
  final SouvenirService? souvenirService;

  /// Pour « Demander » un avis, dans la fiche. `null` : pas de bouton.
  final AvisService? avisService;

  /// Filtres appliqués à l'ouverture ("Voir sur la carte" depuis une
  /// Table ouvre la carte déjà filtrée sur cette Table).
  /// Pour chercher une ville, un quartier, une adresse. `null` : le
  /// géocodage de Mapbox, construit à la demande (jamais dans les tests).
  final RechercheEndroitService? rechercheEndroit;

  final FiltresCarte filtresInitiaux;

  /// `false` quand l'Explorer est ouvert par-dessus un autre écran :
  /// bouton retour, et pas de barre de navigation à éviter en bas.
  final bool estOnglet;

  /// `false` dans les tests : la carte Mapbox est une vue native,
  /// indisponible hors d'un vrai appareil — le reste de l'écran reste
  /// testable.
  final bool afficherCarte;

  /// `true` quand la liste monte, `false` quand elle se replie : l'écran qui
  /// l'accueille cache alors ce qui l'entoure (la barre de navigation).
  final ValueChanged<bool>? onImmersion;

  /// On se met à déplacer la carte du doigt (`true`, zoom compris), puis
  /// elle s'est arrêtée (`false`) : la barre se resserre, comme quand on
  /// descend dans le Fil.
  final ValueChanged<bool>? onDeplacement;

  /// Augmente à chaque « Ma carte » touché ailleurs (la couverture du
  /// profil, le Fil) : l'Explorer passe à la vue Moi, vue du monde.
  final int demandesMaCarte;

  /// Ouvert depuis le profil de quelqu'un ([filtresInitiaux] sur lui) :
  /// de quoi nommer le filtre, même si je ne le suis pas.
  final ProfilPublic? personneFiltree;

  /// Ouvert depuis la ville d'une publication : la carte s'ouvre sur ce
  /// restaurant, son étiquette en avant.
  final String? restaurantAMontrer;

  /// Ouvert depuis une liste (« Voir sur la carte ») : la carte s'ouvre
  /// cadrée sur ses restaurants, pas sur ma position.
  final ZoneCarte? cadrage;

  @override
  State<EcranCarte> createState() => _EcranCarteState();
}

class _EcranCarteState extends State<EcranCarte>
    with PremiersPasDeLEcran<EcranCarte> {
  static const _cleMode = 'explorer_mode';

  @override
  EcranGuide get ecranGuide => EcranGuide.explorer;

  @override
  SituationGuide? get situationGuide {
    // L'onglet seulement (pas l'Explorer ouvert depuis une Table), une
    // fois ses adresses lues.
    if (!widget.estOnglet || !_explo.chargeUneFois || _explo.chargement) {
      return null;
    }
    final mode = _explo.mode;
    // La liste levée, la barre de navigation est cachée : les premiers pas
    // attendent qu'elle se replie.
    if (_immersion) return null;
    return SituationGuide(
      surMesAdresses: mode == ModeExplorer.mesAdresses,
      adressesDesAbonnements: mode == ModeExplorer.cercle
          ? _explo.lieux.isNotEmpty
          : null,
    );
  }

  /// Le mode et la lecture où en étaient les premiers pas : un changement
  /// (adresses lues, autre vue) les relance.
  (ModeExplorer, bool)? _etatGuide;

  /// La liste est du côté replié : la barre de navigation se montre. Elle
  /// suit le doigt ([TablFeuilleExplorer.onBasse]), et le cran dès qu'il
  /// change ([_cranVu]).
  late bool _listeBasse = _explo.cran == CranListe.repliee;
  late CranListe _cranVu = _explo.cran;

  /// Ce qu'on en a dit à l'écran qui nous accueille.
  bool _immersionDite = false;

  bool get _immersion =>
      _galaxie.ouverte.value || !_explo.debuts && !_listeBasse;

  void _direImmersion() {
    final immersion = _immersion;
    if (immersion == _immersionDite) return;
    _immersionDite = immersion;
    widget.onImmersion?.call(immersion);
    essayerPremiersPas();
  }

  /// Place occupée en bas par la barre de navigation flottante.
  double get _margeBarre => widget.estOnglet
      ? TablBarreNavigation.hauteurOccupee(context)
      : MediaQuery.paddingOf(context).bottom;

  final _controleur = ControleurCarte();

  /// Hauteur de la barre du haut (et des filtres actifs), mesurée à chaque
  /// image : la liste ouverte s'arrête dessous.
  final _cleEnTete = GlobalKey();
  double _hauteurEnTete = 120;

  /// On cherche : la recherche s'allonge, les vues se rangent en un rond.
  bool _rechercheOuverte = false;

  /// Ce que l'Explorer montre et comment il réagit aux gestes : les
  /// lieux, la zone, l'adresse en avant, le cran de la liste
  /// ([Explorateur]). L'écran l'affiche, et amène la caméra où il dit.
  late final _explo = Explorateur(
    carte: widget.carteService,
    filtres: widget.filtresInitiaux,
    // Dans son onglet, la barre de navigation d'abord : la liste se lève
    // quand on touche une adresse, ou sa poignée.
    cran: widget.estOnglet ? CranListe.repliee : CranListe.entrouverte,
    ecritures: () =>
        FournisseurServices.maybeOf(context)?.reseau.ecritures ?? 0,
  )..addListener(_rafraichir);

  void _rafraichir() {
    if (!mounted) return;
    _donnerLesTables();
    setState(() {
      if (_explo.cran != _cranVu) {
        _cranVu = _explo.cran;
        _listeBasse = _cranVu == CranListe.repliee;
      }
    });
    _direImmersion();
    final etat = (_explo.mode, _explo.chargeUneFois && !_explo.chargement);
    if (etat != _etatGuide) {
      _etatGuide = etat;
      essayerPremiersPas();
    }
    // Le réseau étendu vient de lui-même : on le dit, une fois, pour ne
    // pas perdre qui zoome ; sa puce, sous la barre, le retire.
    if (_explo.avisReseauEtendu != _avisReseauEtenduVu) {
      _avisReseauEtenduVu = _explo.avisReseauEtendu;
      afficherMessage(
        context,
        messageReseauEtenduAuto,
        action: (
          libelle: tr.annulerUndo,
          onPresse: _explo.retirerReseauEtenduAuto,
        ),
      );
    }
  }

  /// Le dernier [Explorateur.avisReseauEtendu] dit à l'écran.
  int _avisReseauEtenduVu = 0;

  /// La carte des tables : ce qu'elle montre des lieux, placé à chaque
  /// mouvement, et le style de son fond.
  final _tablesCarte = TablesExplorer();
  List<LieuCarte>? _lieuxDonnes;
  ModeExplorer? _modeDonne;
  StyleCarte _styleCarte = StyleCarte.duo;
  static const _cleStyleCarte = 'carte_style_essai';

  /// Les lieux de l'Explorer vont à la carte des tables quand ils changent.
  void _donnerLesTables() {
    // L'adresse en avant dans la liste porte son nom sur la carte ; liste
    // repliée, seule celle qu'on a touchée.
    final touchee = _explo.selection;
    _tablesCarte.choisir(
      (_explo.cran == CranListe.repliee ? touchee : _explo.enAvant)?.cle,
      touchee: touchee != null,
    );
    if (identical(_explo.lieux, _lieuxDonnes) && _explo.mode == _modeDonne) {
      return;
    }
    _lieuxDonnes = _explo.lieux;
    _modeDonne = _explo.mode;
    _tablesCarte.presentateur.lieux(
      _explo.lieux,
      mode: _explo.mode,
      sansFiltre: _explo.filtres.nombreActifs == 0,
      personneSeule: _explo.filtres.personneSeule != null,
    );
  }

  /// Plus loin que la Terre : les planètes de mes abonnements, demandées
  /// quand on voit la Terre entière.
  late final _galaxie = ControleurGalaxie()
    ..ouverte.addListener(_galaxieOuverte);

  /// Entre les planètes : plus aucun bouton, rien que le ciel (décision du
  /// propriétaire, 2026-12-17). Tout revient quand on se pose.
  void _galaxieOuverte() {
    if (!mounted) return;
    setState(() {});
    _direImmersion();
  }

  MaGalaxie _maGalaxie = MaGalaxie.vide;
  List<PlaneteVue> _planetesVues = const [];
  List<Float64List> _terres = const [];
  DateTime? _planetesLues;
  PlaneteVue _maPlanete = const PlaneteVue(
    cle: '',
    nom: '',
    photoUrl: null,
    etoiles: [],
    liens: [],
  );

  /// Tous les lieux des vues Amis et Moi, pour montrer tout de suite ceux
  /// de la planète où l'on arrive.
  List<LieuCarte> _lieuxAmis = const [];
  List<LieuCarte> _mesLieux = const [];

  Future<void> _preparerPlanetes() async {
    if (!_tablesCarte.terreEntiere.value || _personnes.isEmpty) return;
    final lues = _planetesLues;
    final maintenant = DateTime.now();
    if (lues != null &&
        maintenant.difference(lues) < const Duration(minutes: 10)) {
      return;
    }
    _planetesLues = maintenant;
    try {
      final (lieux, miens, photo, terres) = await (
        _explo.tousLesLieux(ModeExplorer.cercle),
        _explo.tousLesLieux(ModeExplorer.mesAdresses),
        _maPhoto(),
        _terres.isEmpty ? chargerTerres() : Future.value(_terres),
      ).wait;
      if (!mounted) return;
      setState(() {
        _terres = terres;
        _lieuxAmis = lieux;
        _mesLieux = [
          for (final l in miens)
            if (l.visiteParMoi) l,
        ];
        _maPlanete = _maPlaneteVue(photo);
        final g = _maGalaxie = maGalaxie(_personnes, lieux);
        _planetesVues = [
          for (final (i, p) in g.planetes.indexed)
            PlaneteVue(
              cle: p.profil.id,
              nom: p.profil.pseudo,
              photoUrl: p.profil.photoUrl,
              etoiles: p.etoiles,
              liens: p.liens,
              place: g.places[i],
              groupe: g.groupes[i],
              centre: p.centre,
            ),
        ];
      });
    } catch (e) {
      // Sans elles, on s'arrête devant sa Terre ; on réessaiera.
      _planetesLues = null;
      debugPrint('EcranCarte: planètes : $e');
    }
  }

  /// Ma photo de profil, pour ma planète ; sans elle tant pis.
  Future<String?> _maPhoto() async {
    final id = FournisseurServices.monProfilDe(context)?.id;
    final service = widget.abonnementService;
    if (id == null || service == null) return null;
    try {
      return (service.profilDejaVu(id) ?? await service.profil(id)).photoUrl;
    } catch (_) {
      return null;
    }
  }

  PlaneteVue _maPlaneteVue(String? photo) {
    final endroits = [
      for (final l in _mesLieux) (latitude: l.latitude, longitude: l.longitude),
    ];
    final etoiles = etoilesDeLoin(endroits);
    return PlaneteVue(
      cle: '',
      nom: ModeExplorer.mesAdresses.libelle,
      photoUrl: photo,
      etoiles: etoiles,
      liens: liensLegers([for (final e in etoiles) (e.latitude, e.longitude)]),
      centre: centreDesTables(endroits),
    );
  }

  /// Une planète touchée : pendant qu'on y vole, la carte devient la
  /// sienne. `''` : la mienne (la vue Moi) ; sinon la vue Amis, avec cette
  /// personne pour seul filtre.
  void _allerChez(String cle) {
    final chezMoi = cle.isEmpty;
    final centre = chezMoi
        ? _maPlanete.centre
        : _maGalaxie.planetes
              .where((p) => p.profil.id == cle)
              .firstOrNull
              ?.centre;
    if (centre == null) return;
    if (cle != _foyer) {
      _direSiEchec(
        _explo.voirSeulement(
          chezMoi ? null : cle,
          enAttendant: chezMoi
              ? _mesLieux
              : [
                  for (final l in _lieuxAmis)
                    if (l.idsVisages.contains(cle)) l,
                ],
        ),
      );
      _retenirMode(_explo.mode);
    }
    _controleur.placer(centre.latitude, centre.longitude, zoomTerreEntiere);
  }

  /// De qui la carte montre la Constellation : `''` pour moi, une personne,
  /// ou `null` (la vue Amis, les envies).
  String? get _foyer => _explo.mode == ModeExplorer.mesAdresses
      ? ''
      : _explo.mode == ModeExplorer.cercle
      ? _explo.filtres.personneSeule
      : null;

  ProfilPublic? get _personneSeule {
    final id = _foyer;
    return _personnes.where((p) => p.id == id).firstOrNull;
  }

  List<ResumeTable> _tables = const [];
  late List<ProfilPublic> _personnes = _avecPersonneFiltree(const []);

  List<ProfilPublic> _avecPersonneFiltree(List<ProfilPublic> personnes) {
    final p = widget.personneFiltree;
    if (p == null || personnes.any((x) => x.id == p.id)) return personnes;
    return [...personnes, p];
  }

  @override
  void initState() {
    super.initState();
    _tablesCarte.terreEntiere.addListener(_preparerPlanetes);
    _restaurerMode();
    if (kDebugMode) _restaurerStyleCarte();
    _chargerTables();
    _chargerPersonnes();
    final restaurant = widget.restaurantAMontrer;
    final cadrage = widget.cadrage;
    _localiser(recentrer: restaurant == null && cadrage == null);
    if (restaurant != null) _montrerRestaurant(restaurant);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _mesurerEnTete();
      // Une fois l'en-tête mesuré : les restaurants ne passent pas dessous.
      if (cadrage != null && mounted) _allerVers(cadrage);
    });
  }

  @override
  void dispose() {
    _explo.dispose();
    _tablesCarte.dispose();
    super.dispose();
  }

  void _mesurerEnTete() {
    final boite = _cleEnTete.currentContext?.findRenderObject() as RenderBox?;
    if (boite == null || !boite.hasSize) return;
    final h = boite.size.height;
    if ((h - _hauteurEnTete).abs() > 1 && mounted) {
      setState(() => _hauteurEnTete = h);
    }
  }

  // ---------------------------------------------------------------
  //  Données
  // ---------------------------------------------------------------

  Future<void> _restaurerMode() async {
    // Ouvert depuis une Table : toujours sur les abonnements.
    if (widget.estOnglet) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final nom = prefs.getString(_cleMode);
        if (widget.demandesMaCarte > 0) {
          if (mounted) _ouvrirMaCarte();
          return;
        }
        // La Constellation retenue (avant le 15 décembre 2026) : la vue
        // Moi, où elle est passée.
        final retenu = nom == ModeExplorer.maCarte.name
            ? ModeExplorer.mesAdresses
            : ModeExplorer.values.where((m) => m.name == nom).firstOrNull;
        if (retenu != null && retenu != ModeExplorer.cercle && mounted) {
          _direSiEchec(_explo.choisirMode(retenu));
          return;
        }
      } catch (_) {
        // Pas de préférence lisible : les abonnements.
      }
      // Les abonnements, ou ses adresses tant qu'ils n'ont rien.
      if (mounted) _direSiEchec(_explo.ouvrirSurLesAbonnements());
      return;
    }
    if (mounted) _charger();
  }

  @override
  void didUpdateWidget(EcranCarte ancien) {
    super.didUpdateWidget(ancien);
    if (widget.demandesMaCarte != ancien.demandesMaCarte) _ouvrirMaCarte();
  }

  Future<void> _choisirMode(ModeExplorer mode) async {
    if (mode == _explo.mode) return;
    _galaxie.fermer();
    final chargement = _explo.choisirMode(mode);
    _direSiEchec(chargement);
    await _retenirMode(mode);
    await chargement;
  }

  Future<void> _retenirMode(ModeExplorer mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cleMode, mode.name);
    } catch (_) {}
  }

  /// « Ma carte » : la vue Moi, du monde entier, sur mes étoiles.
  Future<void> _ouvrirMaCarte() async {
    _explo.fermer();
    await _choisirMode(ModeExplorer.mesAdresses);
    if (!mounted) return;
    final centre = centreDesTables([
      for (final l in _explo.lieux)
        if (l.visiteParMoi) (latitude: l.latitude, longitude: l.longitude),
    ]);
    await _controleur.centrerSur(
      centre.latitude,
      centre.longitude,
      zoom: zoomTerreEntiere,
    );
  }

  void _charger() => _direSiEchec(_explo.charger());

  void _appliquerFiltres(FiltresCarte filtres) =>
      _direSiEchec(_explo.appliquerFiltres(filtres));

  /// Si la base refuse les lieux, on le dit.
  Future<void> _direSiEchec(Future<bool> chargement) async {
    if (!await chargement && mounted) {
      afficherErreur(context);
    }
  }

  Future<void> _chargerTables() async {
    try {
      final tables = await widget.tableService?.mesTables() ?? const [];
      if (mounted) setState(() => _tables = tables);
    } catch (e) {
      debugPrint('EcranCarte: tables : $e');
    }
  }

  Future<void> _chargerPersonnes() async {
    try {
      final listes = await widget.abonnementService?.abonnesEtAbonnements();
      if (mounted && listes != null) {
        setState(() => _personnes = _avecPersonneFiltree(listes.abonnements));
        _preparerPlanetes();
      }
    } catch (e) {
      debugPrint('EcranCarte: personnes : $e');
    }
  }

  Future<void> _localiser({bool recentrer = true}) async {
    final position = await widget.positionService?.positionActuelle();
    if (!mounted || position == null) return;
    _explo.positionConnue(position);
    if (recentrer) {
      await _controleur.centrerSur(
        position.latitude,
        position.longitude,
        zoom: 13,
      );
    }
  }

  // ---------------------------------------------------------------
  //  Ce qu'on regarde
  // ---------------------------------------------------------------

  void _zoneVisible(
    double sud,
    double ouest,
    double nord,
    double est,
    double zoom,
  ) => _explo.voirZone(
    ZoneCarte(sud: sud, ouest: ouest, nord: nord, est: est),
    zoom,
  );

  /// « Rechercher » : la recherche s'allonge, puis sa page se pose
  /// par-dessus, avec la même barre. Un endroit où aller (par défaut), ou
  /// un restaurant par son nom, dont la fiche s'ouvre.
  Future<void> _ouvrirRecherche() async {
    if (_rechercheOuverte) return;
    setState(() => _rechercheOuverte = true);
    await Future<void>.delayed(const Duration(milliseconds: 260));
    if (!mounted) return;
    final p = _explo.position;
    final choix = await ouvrirRechercheExplorer(
      context,
      ici: _explo.lieuxVisibles,
      ailleurs: _explo.lieuxAilleurs,
      villes: _explo.villes,
      rechercheEndroit:
          widget.rechercheEndroit ?? RechercheEndroitMapbox(ConfigMapbox.token),
      compte: _explo.compte,
      filtresActifs: _explo.filtres.nombreActifs,
      mode: _explo.mode,
      position: p == null
          ? null
          : (latitude: p.latitude, longitude: p.longitude),
    );
    if (!mounted) return;
    setState(() => _rechercheOuverte = false);
    if (choix == null) return;
    if (choix is! FiltresDemandes) _explo.fermer();
    switch (choix) {
      // Personne n'est allé là : on recule un peu, jusqu'aux adresses les
      // plus proches.
      case EndroitChoisi(:final zone):
        await _allerVers(zoneAvecDesLieux(zone, _explo.lieux));
      case AutourDeMoiChoisi():
        if (p != null) {
          await _controleur.centrerSur(p.latitude, p.longitude, zoom: 13.5);
        }
      case AdresseChoisie(:final lieu):
        _ouvrirFiche(lieu);
      case FiltresDemandes():
        await _ouvrirFiltres();
    }
  }

  /// Cadre [zone] : la carte s'y rend, la grille montre ce qui s'y trouve.
  Future<void> _allerVers(ZoneCarte zone) async {
    // Sans carte (tests), la zone se règle d'elle-même.
    if (!widget.afficherCarte) _explo.voirZone(zone, 12);
    await _controleur.cadrer(
      sud: zone.sud,
      ouest: zone.ouest,
      nord: zone.nord,
      est: zone.est,
      haut: _hauteurEnTete,
      bas: _explo.cran == CranListe.repliee
          ? TablFeuilleExplorer.hauteurRepliee + _margeBarre
          : TablFeuilleExplorer.hauteurEntrouverte,
    );
  }

  Future<void> _ouvrirOuChercher() async {
    final choix = await ouvrirOuChercher(
      context,
      villes: _explo.villes,
      villeActuelle: _explo.villeRegardee?.nom,
      positionConnue: _explo.position != null,
      compte: _explo.compte,
    );
    if (!mounted || choix == null) return;
    _explo.fermer();
    if (choix == autourDeMoi) {
      final p = _explo.position;
      if (p != null) {
        await _controleur.centrerSur(p.latitude, p.longitude, zoom: 13.5);
      }
      return;
    }
    if (choix is VilleCercle) await _allerVers(choix.zone);
  }

  // ---------------------------------------------------------------
  //  Un lieu
  // ---------------------------------------------------------------

  void _tapLieu(String cle) {
    _tablesCarte.presentateur.ouvrir(cle);
    _recentrerSur(_explo.toucherLieu(cle));
  }

  /// Une bulle touchée s'ouvre : la carte descend juste assez pour la
  /// défaire ; un pays, jusqu'à ses villes.
  void _tapBulle(String id) {
    if (_tablesCarte.galaxie(id) case final a?) {
      // Une galaxie s'ouvre sur tout ce qu'elle réunit.
      final c = a.cadre;
      _controleur.cadrer(
        sud: c.sud,
        ouest: c.ouest,
        nord: c.nord,
        est: c.est,
        haut: _hauteurEnTete,
        bas: TablFeuilleExplorer.hauteurRepliee + _margeBarre,
        zoomMax: zoomVille,
      );
      return;
    }
    switch (_tablesCarte.repere(id)) {
      case CiblePays(:final latitude, :final longitude):
        _controleur.centrerSur(latitude, longitude, zoom: zoomPays);
      case BulleTables(:final latitude, :final longitude, :final zoomOuverture):
        _controleur.centrerSur(
          latitude,
          longitude,
          zoom: zoomOuverture ?? (_tablesCarte.zoom ?? 10) + 2,
        );
      case _:
        break;
    }
  }

  /// Un lieu passe en avant (touché sur la carte ou dans la liste, ou
  /// atteint d'un glissé) : la carte se recentre dessus, au milieu de la
  /// largeur, et en hauteur au milieu de ce qui reste visible entre la
  /// barre du haut et la liste entrouverte.
  void _recentrerSur(LieuCarte? lieu) {
    if (lieu == null) return;
    final ecran = MediaQuery.sizeOf(context).height;
    final bas = ecran - TablFeuilleExplorer.hauteurEntrouverte;
    _controleur.amenerA(
      lieu.latitude,
      lieu.longitude,
      hauteur: (_hauteurEnTete + bas) / 2 / ecran,
    );
  }

  Future<void> _ouvrirFiche(LieuCarte lieu) async {
    final souvenirs = widget.souvenirService;
    if (souvenirs == null) return;
    _tablesCarte.presentateur.ouvrir(lieu.cle);
    await ouvrirFeuilleRestaurant(
      context,
      nom: lieu.nom,
      sousTitre: lieu.description,
      restaurantId: lieu.restaurantId,
      estEnvie: lieu.estEnvie,
      latitude: lieu.latitude,
      longitude: lieu.longitude,
      surLaCarte: true,
      personnesReseauEtendu: lieu.duReseauEtendu ? lieu.etendus : 0,
      souvenirService: souvenirs,
      abonnementService: widget.abonnementService,
      avisService: widget.avisService,
      entrerDansTabl: () => widget.carteService.idRestaurant(lieu),
      onVoirSurLaCarte: widget.afficherCarte
          ? () => _montrerSurLaCarte(lieu)
          : null,
    );
    if (mounted) _direSiEchec(_explo.revenir());
  }

  /// Une tête touchée : son profil (docs/regles.md) ; `null` : la base n'a
  /// pas dit à qui elles sont.
  ValueChanged<int>? _versProfil(LieuCarte lieu) =>
      lieu.idsVisages.length < lieu.visages.length
      ? null
      : (i) => ouvrirProfilDePersonne(
          context,
          id: lieu.idsVisages[i],
          pseudo: lieu.visages[i].pseudo,
        );

  /// « Proposer » : à une ou plusieurs personnes que je suis.
  Future<void> _proposer(LieuCarte lieu) async {
    final fiche = FournisseurServices.maybeOf(context)?.ficheRestaurant;
    if (fiche == null) return;
    await proposerUnRestaurant(
      context,
      fiche: fiche,
      restaurantId: () => widget.carteService.idRestaurant(lieu),
      nom: lieu.nom,
      personnes: personnesAProposer([
        for (final p in _personnes)
          if (p.statut == StatutAbonnement.abonne) p,
      ]),
    );
  }

  /// Optimiste : l'étiquette change tout de suite, et revient si la base
  /// refuse ([Explorateur.basculerEnvie]).
  Future<void> _basculerEnvie(LieuCarte lieu) async {
    final envie = await _explo.basculerEnvie(lieu);
    if (!mounted) return;
    if (envie == null) {
      afficherErreur(context);
    } else {
      afficherMessage(context, messageEnvie(envie: envie));
    }
  }

  /// Sur la carte, de près, ce lieu en avant dans la liste entrouverte.
  Future<void> _montrerRestaurant(String restaurantId) async {
    try {
      final lieu = await widget.carteService.lieuDuRestaurant(restaurantId);
      if (lieu != null && mounted) await _montrerSurLaCarte(lieu);
    } catch (e) {
      debugPrint('EcranCarte: restaurant à montrer : $e');
    }
  }

  Future<void> _montrerSurLaCarte(LieuCarte lieu) async {
    await _controleur.centrerSur(
      lieu.latitude,
      lieu.longitude,
      zoom: zoomRestaurantMontre,
    );
    if (!mounted) return;
    _explo.montrerSurLaCarte(lieu);
    _recentrerSur(lieu);
  }

  // ---------------------------------------------------------------
  //  Filtres
  // ---------------------------------------------------------------

  /// Chaque choix s'applique aussitôt à la carte, derrière la feuille.
  Future<void> _ouvrirFiltres() => ouvrirFiltresExplorer(
    context,
    filtres: _explo.filtres,
    personnes: _personnes,
    compter: _explo.compterAvec,
    onChanger: (filtres) {
      if (mounted) _appliquerFiltres(filtres);
    },
  );

  // ---------------------------------------------------------------
  //  Affichage
  // ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _mesurerEnTete();
      // Les repères restent entre la recherche et la liste.
      _tablesCarte.zoneLibre(
        haut: _hauteurEnTete,
        bas: switch (_explo.cran) {
          CranListe.repliee => TablFeuilleExplorer.hauteurRepliee + _margeBarre,
          CranListe.entrouverte => TablFeuilleExplorer.hauteurEntrouverte,
          CranListe.ouverte => MediaQuery.sizeOf(context).height,
        },
      );
    });
    final ecran = Scaffold(
      backgroundColor: _palette.fond,
      body: Stack(
        children: [
          Positioned.fill(child: _carte()),
          Positioned.fill(child: _ciel()),
          Positioned.fill(child: _autresPlanetes()),
          // Sur un iPad, la carte reste d'un bord à l'autre ; la liste et
          // la barre du haut gardent la largeur d'une colonne.
          Positioned.fill(
            child: _quiSEfface(
              versLeHaut: false,
              TablColonne(child: _explo.debuts ? _debuts() : _liste()),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: _quiSEfface(versLeHaut: true, TablColonne(child: _enTete())),
          ),
          if (kDebugMode && widget.afficherCarte)
            Positioned(
              left: TablTokens.espaceM,
              top: _hauteurEnTete + TablTokens.espaceS,
              child: _quiSEfface(
                versLeHaut: true,
                _BoutonStyleCarte(
                  style: _styleCarte,
                  onPresse: _changerStyleCarte,
                ),
              ),
            ),
        ],
      ),
    );

    // L'heure et la batterie, lisibles sur le fond de l'écran.
    return ValueListenableBuilder(
      valueListenable: _tablesCarte.nuitTombee,
      builder: (_, nuit, enfant) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: nuit ? SystemUiOverlayStyle.light : _palette.c.barreEtat,
        child: enfant!,
      ),
      // Le retour du téléphone nous repose d'abord sur la planète.
      child: PopScope(
        canPop: !_galaxie.ouverte.value,
        onPopInvokedWithResult: (sorti, _) {
          if (!sorti) _galaxie.revenir();
        },
        child: ecran,
      ),
    );
  }

  /// Ce qui s'en va quand on est entre les planètes : il glisse hors de
  /// l'écran, et ne répond plus.
  Widget _quiSEfface(Widget quoi, {required bool versLeHaut}) {
    final cache = _galaxie.ouverte.value;
    return IgnorePointer(
      ignoring: cache,
      child: ExcludeSemantics(
        excluding: cache,
        child: TweenAnimationBuilder(
          tween: Tween(end: cache ? 1.0 : 0.0),
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
          builder: (_, t, enfant) => Transform.translate(
            offset: Offset(0, (versLeHaut ? -70 : 130) * t),
            child: Opacity(opacity: 1 - t, child: enfant),
          ),
          child: quoi,
        ),
      ),
    );
  }

  /// Vue Moi, de loin : mes restaurants en étoiles au-dessus de la carte
  /// (toujours là, vide dans les autres vues) ; et, devant la Terre
  /// entière, ce que compte ma constellation.
  Widget _ciel() {
    final bas = TablFeuilleExplorer.hauteurRepliee + _margeBarre;
    return ListenableBuilder(
      listenable: _tablesCarte.presentateur,
      builder: (context, _) => Stack(
        fit: StackFit.expand,
        children: [
          TablCielDeNuit(
            ciel: _tablesCarte.ciel,
            camera: _tablesCarte.vueCamera,
            nuit: TablesExplorer.nuit,
            margeHaut: _hauteurEnTete,
            margeBas: bas,
          ),
          Positioned(
            left: TablTokens.espaceL,
            right: TablTokens.espaceL,
            top: _hauteurEnTete + TablTokens.espaceM,
            child: ValueListenableBuilder(
              valueListenable: _tablesCarte.terreEntiere,
              builder: (_, visible, enfant) => IgnorePointer(
                child: AnimatedOpacity(
                  opacity: visible ? 1 : 0,
                  duration: Duration(milliseconds: visible ? 500 : 120),
                  child: enfant,
                ),
              ),
              child: TablNuit(
                child: TablTitreConstellation(
                  personne: switch (_personneSeule) {
                    final p? => (pseudo: p.pseudo, photoUrl: p.photoUrl),
                    null => null,
                  },
                  compteurs: compteursDuCiel(
                    _tablesCarte.presentateur.ciel,
                    pays: _tablesCarte.presentateur.paysAllumes.length,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Plus loin encore : ma Terre parmi celles des personnes que je suis.
  Widget _autresPlanetes() => ListenableBuilder(
    listenable: _tablesCarte.presentateur,
    builder: (context, _) => TablGalaxie(
      controleur: _galaxie,
      moi: _maPlanete,
      foyer: _foyer,
      zoomArrivee: zoomTerreEntiere,
      autres: _planetesVues,
      filaments: _maGalaxie.liens,
      terres: _terres,
      camera: _tablesCarte.vueCamera,
      onPlanete: _allerChez,
      // Les boutons sont partis : elle a tout l'écran.
      margeHaut: MediaQuery.paddingOf(context).top,
      margeBas: MediaQuery.paddingOf(context).bottom,
    ),
  );

  /// La palette du thème : le papier ou la nuit.
  PaletteExplorer get _palette => PaletteExplorer.of(context);

  /// En haut, sur la carte : les filtres, la recherche et les vues ;
  /// dessous, les filtres actifs à retirer.
  Widget _enTete() {
    final actifs = <({String libelle, FiltresCarte? sans})>[
      ...filtresActifs(_explo.filtres, personnes: _personnes, tables: _tables),
      // Venu de lui-même : sa puce le retire (sans toucher aux filtres).
      if (_explo.reseauEtenduAuto) (libelle: libelleReseauEtendu, sans: null),
    ];
    return SafeArea(
      key: _cleEnTete,
      bottom: false,
      child: Padding(
        // Au même endroit que la barre de la page de recherche.
        padding: const EdgeInsets.only(top: TablTokens.espaceS),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TablTokens.espaceM,
              ),
              child: Row(
                children: [
                  if (!widget.estOnglet) ...[
                    TablBoutonRetour(
                      onPresse: () => Navigator.of(context).pop(),
                    ),
                    const SizedBox(width: TablTokens.espaceS),
                  ],
                  Expanded(
                    child: TablBarreHautExplorer(
                      rechercheOuverte: _rechercheOuverte,
                      onRechercher: _ouvrirRecherche,
                      onFiltres: _ouvrirFiltres,
                      filtresActifs: _explo.filtres.nombreActifs,
                      vues: vuesBarreExplorer,
                      vueChoisie: modesBarreExplorer
                          .indexOf(_explo.mode)
                          .clamp(0, modesBarreExplorer.length - 1),
                      onVue: (i) {
                        if (!_rechercheOuverte) {
                          _choisirMode(modesBarreExplorer[i]);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            if (actifs.isNotEmpty) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: TablTokens.hauteurPastille,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: TablTokens.espaceM,
                  ),
                  itemCount: actifs.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) => TablPuceRetirable(
                    libelle: actifs[i].libelle,
                    onRetirer: () => actifs[i].sans == null
                        ? _explo.retirerReseauEtenduAuto()
                        : _appliquerFiltres(actifs[i].sans!),
                  ),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TablTokens.espaceL,
                TablTokens.espaceS,
                TablTokens.espaceL,
                0,
              ),
              child: SizedBox(
                height: 2,
                child: _explo.chargement
                    ? const LinearProgressIndicator(
                        backgroundColor: Colors.transparent,
                      )
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _carte() {
    if (!widget.afficherCarte) {
      return ColoredBox(color: _palette.surface);
    }
    return TablCarteMapbox(
      // La carte des tables : ses repères sont placés par l'écran
      // ([TablesExplorer]), pas par les points d'une source.
      geojsonLieux: TablCarteMapbox.geojsonVide,
      tables: _tablesCarte.configuration(
        style: _styleCarte,
        sombre: _palette.c.estSombre,
        langue: Localizations.localeOf(context).languageCode,
        onTapBulle: _tapBulle,
        onEloigner: _galaxie.eloigner,
        onEloignerFini: _galaxie.relacher,
      ),
      // Belgique, avant de connaître la position ; ouverte pour montrer
      // un restaurant, l'entrée descend jusqu'à lui (elle redescendait à
      // toute la Belgique, 2026-12-07).
      latitudeInitiale: 50.5,
      longitudeInitiale: 4.6,
      zoomInitial: widget.restaurantAMontrer != null
          ? zoomRestaurantMontre
          : 6.5,
      margeBas: _margeBarre,
      // Sans service de position, pas de point bleu.
      avecMaPosition: widget.positionService != null,
      clair: !_palette.c.estSombre,
      controleur: _controleur,
      onTapLieu: _tapLieu,
      onZoneVisible: _zoneVisible,
      onTapCarte: _explo.toucherCarte,
      onDeplacement: widget.onDeplacement,
    );
  }

  /// Pour essayer les fonds de carte (en debug seulement) : le suivant,
  /// gardé pour la prochaine fois.
  Future<void> _changerStyleCarte() async {
    final suivant =
        StyleCarte.values[(_styleCarte.index + 1) % StyleCarte.values.length];
    setState(() => _styleCarte = suivant);
    afficherMessage(context, suivant.nomEssai);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cleStyleCarte, suivant.name);
    } catch (_) {}
  }

  Future<void> _restaurerStyleCarte() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final nom = prefs.getString(_cleStyleCarte);
      final style = StyleCarte.values.where((s) => s.name == nom).firstOrNull;
      if (style != null && mounted) setState(() => _styleCarte = style);
    } catch (_) {}
  }

  /// Les débuts : la carte floutée derrière, et l'invitation à suivre des
  /// personnes à la place de la liste.
  Widget _debuts() {
    final c = _palette.c;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 9, sigmaY: 9),
        child: ColoredBox(
          color: c.fond.withValues(alpha: 0.55),
          child: Padding(
            padding: EdgeInsets.only(top: _hauteurEnTete),
            child: TablDebuts(
              debut: tr.bientotSurLaCarteDes,
              mots: [
                tr.diners,
                tr.brunchs,
                tr.cafes,
                tr.aperos,
                tr.bonnesAdresses,
              ],
              texte: tr.lesAdressesDesPersonnesQue,
              libelleAction: tr.trouverDesPersonnes,
              onAction: _trouverDesPersonnes,
              bulle: invitationRepas(DateTime.now()),
            ),
          ),
        ),
      ),
    );
  }

  void _trouverDesPersonnes() {
    final abonnements = widget.abonnementService;
    final souvenirs = widget.souvenirService;
    if (abonnements == null || souvenirs == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranAbonnes(
          abonnementService: abonnements,
          souvenirService: souvenirs,
        ),
      ),
    );
  }

  /// La liste posée sur la carte : l'adresse en avant, puis les autres en
  /// tuiles, deux par rangée.
  Widget _liste() {
    final enAvant = _explo.enAvant;
    final autres = _explo.autres;
    return TablFeuilleExplorer(
      cran: switch (_explo.cran) {
        CranListe.repliee => CranFeuille.repliee,
        CranListe.entrouverte => CranFeuille.entrouverte,
        CranListe.ouverte => CranFeuille.ouverte,
      },
      onCran: (cran) => _explo.choisirCran(switch (cran) {
        CranFeuille.repliee => CranListe.repliee,
        CranFeuille.entrouverte => CranListe.entrouverte,
        CranFeuille.ouverte => CranListe.ouverte,
      }),
      onBasse: (basse) {
        if (basse == _listeBasse) return;
        setState(() => _listeBasse = basse);
        _direImmersion();
      },
      cleEnAvant: enAvant?.cle,
      onSuivant: _explo.voisin(1) == null
          ? null
          : () => _recentrerSur(_explo.glisser(1)),
      onPrecedent: _explo.voisin(-1) == null
          ? null
          : () => _recentrerSur(_explo.glisser(-1)),
      enAvant: enAvant == null
          ? _MessageListe(
              texte: _explo.messageVide ?? '',
              action: _explo.rienIciMaisAilleurs ? tr.voirMesVilles : null,
              onAction: _ouvrirOuChercher,
            )
          : _carteEnAvant(enAvant),
      nombreTuiles: autres.length,
      cleTuile: (i) => autres[i].cle,
      tuile: (i) => _tuile(autres[i]),
      margeHaut: _hauteurEnTete + TablTokens.espaceS,
      margeBas: _margeBarre,
      avantLesRangees: autres.isEmpty
          ? null
          : Align(
              alignment: Alignment.centerLeft,
              child: TablMenuTri(
                options: [
                  for (final t in TriCercle.values)
                    (libelle: t.libelle, description: t.description),
                ],
                choisi: _explo.tri.index,
                onChoisir: (i) => _explo.choisirTri(TriCercle.values[i]),
              ),
            ),
      auDessus: widget.positionService == null
          ? null
          : TablBoutonVerre(
              icone: Icons.near_me_rounded,
              libelle: tr.meRecentrer,
              onPresse: () {
                final p = _explo.position;
                if (p == null) {
                  _localiser();
                } else {
                  _controleur.centrerSur(p.latitude, p.longitude, zoom: 13.5);
                }
              },
            ),
    );
  }

  Widget _carteEnAvant(LieuCarte lieu) {
    final note = noteLieu(lieu);
    final metres = _explo.distance(lieu);
    final lien = lienItineraireIci(
      latitude: lieu.latitude,
      longitude: lieu.longitude,
      nom: lieu.nom,
    );
    return TablCarteEnAvant(
      // C'est cette clé qui fait glisser une adresse sur l'autre.
      key: ValueKey('en-avant-${lieu.cle}'),
      nom: lieu.nom,
      detail: sousLeNom(lieu, metres: metres),
      note: note == null ? null : noteLisible(note.note),
      titreNote: note?.titre,
      visages: [
        for (final v in lieu.visages.take(4))
          (pseudo: v.pseudo, photoUrl: v.photoUrl),
      ],
      onVisage: _versProfil(lieu),
      qui: quiYEstAlle(lieu),
      distance: distanceSurTuile(metres),
      envie: lieu.estEnvie,
      onProposer: () => _proposer(lieu),
      onItineraire: lien == null
          ? null
          : () => allerAuRestaurant(context, lien),
      onEnvie: () => _basculerEnvie(lieu),
      onOuvrir: () => _ouvrirFiche(lieu),
    );
  }

  /// Toucher une tuile la fait monter en tête de la liste.
  Widget _tuile(LieuCarte lieu) {
    final note = noteLieu(lieu);
    return TablTuileLieu(
      key: ValueKey('tuile-${lieu.cle}'),
      nom: lieu.nom,
      detail: sousLeNomDUneTuile(lieu, metres: _explo.distance(lieu)),
      visages: [
        for (final v in lieu.visages.take(3))
          (pseudo: v.pseudo, photoUrl: v.photoUrl),
      ],
      onVisage: _versProfil(lieu),
      qui: quiYEstAlle(lieu),
      note: note == null ? null : noteLisible(note.note),
      envie: lieu.estEnvie,
      etendu: lieu.duReseauEtendu,
      onPresse: () => _recentrerSur(_explo.choisirDansListe(lieu.cle)),
      onEnvie: () => _basculerEnvie(lieu),
    );
  }
}

/// Ce que dit la liste quand elle n'a aucune adresse à mettre en avant
/// (chargement, rien ici, rien du tout), avec de quoi aller ailleurs.
class _MessageListe extends StatelessWidget {
  const _MessageListe({required this.texte, this.action, this.onAction});

  final String texte;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TablTokens.espaceL,
        TablTokens.espaceS,
        TablTokens.espaceL,
        TablTokens.espaceL,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(texte, textAlign: TextAlign.center, style: c.titreFeuille),
          if (action case final action?)
            TablBoutonTexte(libelle: action, onPresse: onAction),
        ],
      ),
    );
  }
}

/// Le petit bouton qui change le fond de la carte, pour essayer (en debug
/// seulement, comme le sélecteur de la maquette).
class _BoutonStyleCarte extends StatelessWidget {
  const _BoutonStyleCarte({required this.style, required this.onPresse});

  final StyleCarte style;
  final VoidCallback onPresse;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Material(
      color: c.verreBarreHaut,
      shape: const CircleBorder(),
      elevation: 2,
      child: IconButton(
        tooltip: style.nomEssai,
        visualDensity: VisualDensity.compact,
        icon: Icon(Icons.palette_outlined, size: 18, color: c.texte),
        onPressed: onPresse,
      ),
    );
  }
}
