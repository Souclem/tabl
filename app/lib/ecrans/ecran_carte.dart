import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../config_mapbox.dart';

import 'ecran_abonnes.dart';
import 'feuille_filtres_explorer.dart';
import 'vue_constellation.dart';
import 'vues_explorer.dart';
import 'feuille_restaurant.dart';
import 'recherche_explorer.dart';

/// L'onglet Explorer (refonte du 16 novembre 2026) : « où manger, d'après
/// les gens en qui j'ai confiance ? ». On est toujours sur la carte.
///
/// En haut, sur une ligne : la recherche, les filtres et « ✦
/// Constellation » (ma carte à moi), qui s'échangent la place quand on
/// cherche. Sur la carte, la liste des adresses de la zone regardée, qu'on
/// fait glisser entre trois crans : repliée, entrouverte (une adresse en
/// grand : celle touchée, sinon la première du tri), ouverte (cette
/// adresse en tête, puis les autres en tuiles). Toucher une tuile la fait
/// monter en tête ; toucher la carte ailleurs replie la liste.
///
/// Suit la charte ; la Constellation reste de nuit. S'ouvre sur la carte,
/// ou sur la Constellation si c'est là qu'on était.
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
    this.demandesMaCarte = 0,
    this.personneFiltree,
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

  /// `true` quand la Constellation s'ouvre en plein écran, `false` quand on
  /// en sort : l'écran qui l'accueille cache alors ce qui l'entoure.
  final ValueChanged<bool>? onImmersion;

  /// Augmente à chaque « Ma carte » touché ailleurs (la couverture du
  /// profil) : l'Explorer passe à la Constellation.
  final int demandesMaCarte;

  /// Ouvert depuis le profil de quelqu'un ([filtresInitiaux] sur lui) :
  /// de quoi nommer le filtre, même si je ne le suis pas.
  final ProfilPublic? personneFiltree;

  @override
  State<EcranCarte> createState() => _EcranCarteState();
}

class _EcranCarteState extends State<EcranCarte> {
  static const _cleMode = 'explorer_mode';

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

  /// La vue d'où l'on est entré dans la Constellation : on y revient en
  /// la quittant.
  ModeExplorer _modeAvantCiel = ModeExplorer.cercle;

  /// Là où s'ouvre la Constellation : ce que montrait la carte quand on l'a
  /// touchée ; `null` (ouverte d'ailleurs) : sur toutes mes étoiles.
  ({double latitude, double longitude, double zoom})? _departCiel;

  /// Ce que l'Explorer montre et comment il réagit aux gestes : les
  /// lieux, la zone, l'adresse en avant, le cran de la liste
  /// ([Explorateur]). L'écran l'affiche, et amène la caméra où il dit.
  late final _explo = Explorateur(
    carte: widget.carteService,
    filtres: widget.filtresInitiaux,
  )..addListener(_rafraichir);

  void _rafraichir() {
    if (mounted) setState(() {});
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
    _restaurerMode();
    _chargerTables();
    _chargerPersonnes();
    _localiser();
    WidgetsBinding.instance.addPostFrameCallback((_) => _mesurerEnTete());
  }

  @override
  void dispose() {
    _explo.dispose();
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
        final retenu = widget.demandesMaCarte > 0
            ? ModeExplorer.maCarte
            : ModeExplorer.values.where((m) => m.name == nom).firstOrNull;
        if (retenu != null && retenu != ModeExplorer.cercle && mounted) {
          if (retenu == ModeExplorer.maCarte) widget.onImmersion?.call(true);
          _direSiEchec(_explo.choisirMode(retenu));
          return;
        }
      } catch (_) {
        // Pas de préférence lisible : les abonnements.
      }
    }
    if (mounted) _charger();
  }

  @override
  void didUpdateWidget(EcranCarte ancien) {
    super.didUpdateWidget(ancien);
    if (widget.demandesMaCarte != ancien.demandesMaCarte) {
      _choisirMode(ModeExplorer.maCarte);
    }
  }

  /// [depuisLaCarte] : la Constellation s'ouvre là où est la carte.
  Future<void> _choisirMode(
    ModeExplorer mode, {
    bool depuisLaCarte = false,
  }) async {
    if (mode == _explo.mode) return;
    final ciel = mode == ModeExplorer.maCarte;
    if (ciel) {
      _modeAvantCiel = _explo.mode;
      _departCiel = depuisLaCarte ? await _controleur.vue() : null;
      if (!mounted || mode == _explo.mode) return;
    }
    // Seulement en entrant dans le ciel ou en en sortant.
    if (ciel || _explo.mode == ModeExplorer.maCarte) {
      widget.onImmersion?.call(ciel);
    }
    _direSiEchec(_explo.choisirMode(mode));
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cleMode, mode.name);
    } catch (_) {}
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
      // La liste entrouverte couvre à peu près le bas de l'écran.
      bas: MediaQuery.sizeOf(context).height * 0.42,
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

  void _tapLieu(String cle) => _recentrerSur(_explo.toucherLieu(cle));

  /// Un lieu passe en avant (touché sur la carte ou dans la liste, ou
  /// atteint d'un glissé) : la carte se recentre dessus, au milieu de la
  /// largeur, et en hauteur au milieu de ce qui reste visible entre la
  /// barre du haut et la liste entrouverte.
  void _recentrerSur(LieuCarte? lieu) {
    if (lieu == null) return;
    _controleur.amenerA(lieu.latitude, lieu.longitude, hauteur: 0.35);
  }

  Future<void> _ouvrirFiche(LieuCarte lieu) async {
    final souvenirs = widget.souvenirService;
    if (souvenirs == null) return;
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
      tableService: widget.tableService,
      avisService: widget.avisService,
      entrerDansTabl: () => widget.carteService.idRestaurant(lieu),
      onVoirSurLaCarte: widget.afficherCarte
          ? () => _montrerSurLaCarte(lieu)
          : null,
    );
    if (mounted) _charger();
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
  Future<void> _montrerSurLaCarte(LieuCarte lieu) async {
    await _controleur.centrerSur(lieu.latitude, lieu.longitude, zoom: 15.5);
    if (!mounted) return;
    _explo.montrerSurLaCarte(lieu);
    _recentrerSur(lieu);
  }

  // ---------------------------------------------------------------
  //  Filtres
  // ---------------------------------------------------------------

  Future<void> _ouvrirFiltres() async {
    final choisis = await ouvrirFiltresExplorer(
      context,
      filtres: _explo.filtres,
      personnes: _personnes,
      tables: _tables,
      compter: _explo.compterAvec,
    );
    if (choisis != null && mounted) _appliquerFiltres(choisis);
  }

  // ---------------------------------------------------------------
  //  Affichage
  // ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _mesurerEnTete());
    // La Constellation, en plein écran : rien d'autre que le ciel. La
    // carte reste dessous, pour ne pas la recréer en revenant.
    final constellation = _explo.mode == ModeExplorer.maCarte;
    final ecran = Scaffold(
      backgroundColor: _palette.fond,
      body: Stack(
        children: [
          Positioned.fill(child: _carte()),
          // L'Explorer s'efface en fondu derrière la Constellation, et
          // revient de même.
          Positioned.fill(
            child: IgnorePointer(
              ignoring: constellation,
              child: AnimatedOpacity(
                opacity: constellation ? 0 : 1,
                duration: const Duration(milliseconds: 300),
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: _explo.debuts ? _debuts() : _liste(),
                    ),
                    Positioned(left: 0, right: 0, top: 0, child: _enTete()),
                  ],
                ),
              ),
            ),
          ),
          if (constellation)
            Positioned.fill(
              child: VueConstellation(
                lieux: _explo.lieux,
                chargement: _explo.chargement || !_explo.chargeUneFois,
                anime: widget.afficherCarte,
                carte: widget.afficherCarte ? _controleur : null,
                depart: _departCiel,
                onQuitter: () => _choisirMode(_modeAvantCiel),
                onOuvrirLieu: _ouvrirFiche,
              ),
            ),
        ],
      ),
    );

    // L'heure et la batterie, lisibles sur le fond de l'écran.
    final barreEtat = AnnotatedRegion<SystemUiOverlayStyle>(
      value: _palette.c.barreEtat,
      child: ecran,
    );
    // La Constellation reste dans la nuit, quelle que soit la charte :
    // c'est un ciel d'étoiles. Posée en permanence et seulement allumée,
    // pour que l'arbre (et la carte) gardent leur état.
    return TablNuit(
      active: _explo.mode == ModeExplorer.maCarte,
      child: barreEtat,
    );
  }

  /// La palette du thème (le papier ou la nuit) ; la Constellation, un
  /// ciel, toujours de nuit.
  PaletteExplorer get _palette => _explo.mode == ModeExplorer.maCarte
      ? PaletteExplorer.nuit
      : PaletteExplorer.of(context);

  /// En haut, sur la carte : les filtres, la recherche et les vues ;
  /// dessous, les filtres actifs à retirer.
  Widget _enTete() {
    final actifs = filtresActifs(
      _explo.filtres,
      personnes: _personnes,
      tables: _tables,
    );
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
                          _choisirMode(
                            modesBarreExplorer[i],
                            depuisLaCarte: true,
                          );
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
                    onRetirer: () => _appliquerFiltres(actifs[i].sans),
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
    final constellation = _explo.mode == ModeExplorer.maCarte;
    return TablCarteMapbox(
      // Tous les lieux : la carte les regroupe elle-même selon le zoom.
      // « Ma carte » a sa propre façon de les montrer. L'adresse en avant
      // se voit sur la carte.
      geojsonLieux: constellation
          ? TablCarteMapbox.geojsonVide
          : geojsonLieux(_explo.lieux, cleChoisie: _explo.enAvant?.cle),
      // Belgique, avant de connaître la position.
      latitudeInitiale: 50.5,
      longitudeInitiale: 4.6,
      zoomInitial: 6.5,
      margeBas: _margeBarre,
      // La Constellation garde sa nuit (voir [_palette]).
      clair: !_palette.c.estSombre,
      controleur: _controleur,
      onTapLieu: _tapLieu,
      onZoneVisible: _zoneVisible,
      onTapCarte: _explo.toucherCarte,
    );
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
              debut: 'Bientôt sur la carte, des',
              mots: const [
                'dîners',
                'brunchs',
                'cafés',
                'apéros',
                'bonnes adresses',
              ],
              texte:
                  'Les adresses des personnes que vous suivez se poseront '
                  'ici, à leur place.',
              libelleAction: 'Trouver des personnes',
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
              action: _explo.rienIciMaisAilleurs ? 'Voir mes villes' : null,
              onAction: _ouvrirOuChercher,
            )
          : _carteEnAvant(enAvant),
      nombreRangees: (autres.length + 1) ~/ 2,
      rangee: (_, i) => _rangee(autres, i),
      margeHaut: _hauteurEnTete + TablTokens.espaceS,
      margeBas: _margeBarre,
      actionOuverte: TablMenuTri(
        options: [
          for (final t in TriCercle.values)
            (libelle: t.libelle, description: t.description),
        ],
        choisi: _explo.tri.index,
        onChoisir: (i) => _explo.choisirTri(TriCercle.values[i]),
      ),
      auDessus: widget.positionService == null
          ? null
          : TablBoutonVerre(
              icone: Icons.near_me_rounded,
              libelle: 'Me recentrer',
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
    final autres = autresQueLesVisages(lieu);
    final note = noteSurCinq(lieu.ressentis);
    final lien = lienItineraireIci(
      latitude: lieu.latitude,
      longitude: lieu.longitude,
      nom: lieu.nom,
    );
    return TablCarteEnAvant(
      key: ValueKey('en-avant-${lieu.cle}'),
      nom: lieu.nom,
      detail: [
        if (lieu.duReseauEtendu) libelleReseauEtendu,
        ?cuisineOuLieu(lieu),
        ?distanceSurTuile(_explo.distance(lieu)),
      ].join(' · '),
      note: note == null ? null : noteLisible(note),
      visages: [
        for (final v in lieu.visages) (pseudo: v.pseudo, photoUrl: v.photoUrl),
      ],
      autres: autres?.texte,
      signal:
          signalLieu(lieu, DateTime.now()) ??
          (lieu.amis > 0 || lieu.duReseauEtendu
              ? quiLaConnait(lieu)
              : lieu.estEnvie
              ? 'Dans vos envies'
              : 'Vous y êtes allé'),
      envie: lieu.estEnvie,
      onPresse: () => _ouvrirFiche(lieu),
      onEnvie: () => _basculerEnvie(lieu),
      onItineraire: lien == null
          ? null
          : () => allerAuRestaurant(context, lien),
    );
  }

  /// Une rangée de deux tuiles, de la même hauteur.
  Widget _rangee(List<LieuCarte> autres, int i) {
    final gauche = autres[2 * i];
    final droite = 2 * i + 1 < autres.length ? autres[2 * i + 1] : null;
    return Padding(
      padding: const EdgeInsets.only(bottom: TablTokens.espaceS),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: _tuile(gauche)),
            const SizedBox(width: TablTokens.espaceS),
            Expanded(
              child: droite == null ? const SizedBox.shrink() : _tuile(droite),
            ),
          ],
        ),
      ),
    );
  }

  /// Toucher une tuile la fait monter en tête de la liste.
  Widget _tuile(LieuCarte lieu) {
    final autres = autresQueLesVisages(lieu);
    final note = noteSurCinq(lieu.ressentis);
    void monter() => _recentrerSur(_explo.choisirDansListe(lieu.cle));
    return TablTuileLieu(
      key: ValueKey('tuile-${lieu.cle}'),
      nom: lieu.nom,
      genre: switch (teinteLieu(lieu)) {
        TeinteLieu.cercle => GenreTuile.cercle,
        TeinteLieu.retour => GenreTuile.retour,
        TeinteLieu.vous => GenreTuile.vous,
        TeinteLieu.etendu => GenreTuile.etendu,
      },
      visages: [
        for (final v in lieu.visages) (pseudo: v.pseudo, photoUrl: v.photoUrl),
      ],
      autres: autres?.texte,
      autresNombreux: autres?.nombreux ?? false,
      etVous: lieu.visiteParMoi && lieu.amis > 0,
      enGras: distanceSurTuile(_explo.distance(lieu)),
      detail: detailTuile(lieu),
      note: note == null ? null : noteLisible(note),
      envie: lieu.estEnvie,
      onPresse: monter,
      onVisages: monter,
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
        TablTokens.espaceS,
        TablTokens.espaceS,
        TablTokens.espaceS,
        0,
      ),
      child: Column(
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
