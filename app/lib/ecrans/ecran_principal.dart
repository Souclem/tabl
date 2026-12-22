import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import '../navigation/mon_profil.dart';
import '../navigation/vers_la_carte.dart';
import 'ecran_accueil.dart';
import 'ecran_carte.dart';
import 'ecran_feed.dart';
import 'ecran_notifications.dart';
import 'ecran_profil.dart';
import 'ecran_tables.dart';
import 'feuille_publication_partagee.dart';
import 'parcours_creation.dart';

import '../l10n/textes.dart';

/// Coquille de l'app une fois connecté : barre de navigation en bas
/// (Feed, Explorer, publier, Wishlist, Profil). Wishlist attend encore
/// son écran.
class EcranPrincipal extends StatefulWidget {
  const EcranPrincipal({
    super.key,
    required this.utilisateur,
    this.ouvrirParcours,
  });

  final Utilisateur utilisateur;

  /// Remplace le parcours de création (caméra, finalisation, cloche) : un
  /// test rend directement le [ResultatCloche] dont il veut voir la suite.
  final Future<ResultatCloche?> Function(
    BuildContext context,
    Brouillon? reprise,
  )?
  ouvrirParcours;

  /// Route vers l'écran principal, une fois connecté : la même pour tous
  /// les écrans qui y amènent (connexion, inscription, choix du pseudo,
  /// attente de confirmation...). Les services, il les lit lui-même
  /// ([FournisseurServices]).
  static Route<void> route({required Utilisateur utilisateur}) =>
      MaterialPageRoute<void>(
        builder: (_) => EcranPrincipal(utilisateur: utilisateur),
      );

  @override
  State<EcranPrincipal> createState() => _EcranPrincipalState();
}

class _EcranPrincipalState extends State<EcranPrincipal>
    with WidgetsBindingObserver {
  ServicesTabl get _services => FournisseurServices.of(context);

  TablOnglet _onglet = TablOnglet.feed;

  /// La Constellation est ouverte en plein écran, ou la liste de l'Explorer
  /// est levée : la barre s'efface.
  bool _immersion = false;

  /// Un moment commencé attend d'être terminé : un point sur le « + ».
  bool _brouillonATerminer = false;

  /// Le parcours de création est ouvert (pas deux à la fois).
  bool _enCreation = false;

  /// Change à chaque moment publié : le Feed repart de zéro et le montre.
  int _versionFeed = 0;

  /// Sonne quand on retouche l'onglet du Fil déjà ouvert : il remonte en
  /// haut.
  final _remonterFil = ValueNotifier(0);

  /// La barre se resserre en suivant le doigt quand on descend dans une
  /// liste, et reprend sa taille quand on remonte ; arrêtée entre les deux,
  /// elle finit d'un côté ou de l'autre.
  final _barre = ValueNotifier<({double tassement, bool suitLeDoigt})>((
    tassement: 0,
    suitLeDoigt: false,
  ));
  Timer? _arret;

  /// Ce qu'il faut défiler pour qu'elle se resserre, et pour qu'elle
  /// revienne.
  static const _courseTasser = 70.0;
  static const _courseRevenir = 40.0;

  bool _defilement(ScrollUpdateNotification notification) {
    final m = notification.metrics;
    final dy = notification.scrollDelta ?? 0;
    if (m.axis != Axis.vertical || dy == 0) return false;
    var t = _barre.value.tassement;
    if (m.pixels < 12) {
      t = 0;
    } else if (m.pixels <= m.maxScrollExtent) {
      // Le rebond du bas de la liste ne compte pas.
      t = (t + dy / (dy > 0 ? _courseTasser : _courseRevenir)).clamp(0.0, 1.0);
    }
    _barre.value = (tassement: t, suitLeDoigt: true);
    _arret?.cancel();
    _arret = Timer(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      _barre.value = (tassement: t > 0.5 ? 1 : 0, suitLeDoigt: false);
    });
    return false;
  }

  /// Un autre onglet, une autre page : la barre reprend sa taille.
  void _deplierBarre() {
    _arret?.cancel();
    _retourBarre?.cancel();
    _barre.value = (tassement: 0, suitLeDoigt: false);
  }

  Timer? _retourBarre;

  /// Sur la carte de l'Explorer, comme dans le Fil : la barre se resserre
  /// quand on déplace ou zoome la carte du doigt, et reprend sa taille un
  /// instant après que la carte s'est arrêtée.
  void _carteDeplacee(bool enCours) {
    _arret?.cancel();
    _retourBarre?.cancel();
    if (enCours) {
      _barre.value = (tassement: 1, suitLeDoigt: false);
      return;
    }
    _retourBarre = Timer(const Duration(milliseconds: 600), () {
      if (mounted && _onglet == TablOnglet.carte) _deplierBarre();
    });
  }

  /// Les notifications du téléphone : autorisées et enregistrées une
  /// fois connecté ; une notification touchée ouvre la cloche, un rappel de
  /// brouillon rouvre ce brouillon.
  StreamSubscription<NotificationTouchee>? _touchees;

  /// La session a pris fin ailleurs (révoquée, compte supprimé sur un
  /// autre téléphone) : retour à l'accueil.
  StreamSubscription<void>? _sessionPerdue;

  /// Suivi du réseau, gardé pour se désabonner au [dispose].
  EtatReseau? _reseau;
  DateTime? _sansReseauDitLe;

  /// Le réseau vient de manquer : on le dit une fois (« Aucune connexion
  /// internet »), comme Instagram ; ce qui est gardé reste affiché.
  void _surReseau() {
    final reseau = _reseau;
    if (!mounted || reseau == null || !reseau.sansReseau.value) return;
    final dit = _sansReseauDitLe;
    final maintenant = DateTime.now();
    if (dit != null &&
        maintenant.difference(dit) < const Duration(seconds: 20)) {
      return;
    }
    _sansReseauDitLe = maintenant;
    afficherErreur(context, tr.aucuneConnexionInternet);
  }

  @override
  void initState() {
    super.initState();
    // Ma tête touchée n'importe où : mon onglet Profil.
    _monProfil = FournisseurServices.monProfilDe(context)
      ?..brancher(id: widget.utilisateur.id, ouvrirOnglet: _ouvrirMonProfil);
    // Une carte demandée n'importe où : l'onglet Carte.
    _versLaCarte = FournisseurServices.versLaCarteDe(context)
      ?..brancher(_ouvrirLaCarte);
    // Repartie d'un changement de langue : on rouvre sur le profil.
    if (_monProfil?.aRouvrir() ?? false) {
      _onglet = TablOnglet.profil;
      _ongletsConstruits.add(TablOnglet.profil);
    }
    _reseau = _services.reseau..sansReseau.addListener(_surReseau);
    // Ce que la file d'envoi a fait en notre absence : on le dit, une fois
    // (personne ne le lisait).
    try {
      _envois = _services.envois;
      _envois!.aMontrer.addListener(_montrerEnvois);
      WidgetsBinding.instance.addPostFrameCallback((_) => _montrerEnvois());
    } catch (e) {
      // Sans file d'envoi (un test d'écran), rien à montrer.
      _envois = null;
    }
    // Lancée sans réseau : on le dit dès l'ouverture.
    WidgetsBinding.instance.addPostFrameCallback((_) => _surReseau());
    _sessionPerdue = _services.auth.sessionPerdue.listen((_) {
      if (!mounted) return;
      afficherMessage(context, tr.votreSessionAPrisFin);
      Navigator.of(
        context,
        rootNavigator: true,
      ).pushAndRemoveUntil(EcranAccueil.route(), (route) => false);
    });
    final systeme = _services.notificationsSysteme;
    if (systeme != null) {
      _touchees = systeme.touchees.listen(
        (touchee) => touchee.type == typeNotificationBrouillon
            ? _reprendreBrouillon(touchee.brouillonId)
            : _ouvrirNotifications(),
      );
    }
    // Après le premier affichage : la question d'iOS arrive sur l'app,
    // pas sur un écran blanc. Les premiers pas attendent sa réponse.
    WidgetsBinding.instance.addPostFrameCallback((_) => _demarrer());
    WidgetsBinding.instance.addObserver(this);
    // L'app avait été fermée en plein parcours : on y retourne.
    WidgetsBinding.instance.addPostFrameCallback((_) => _rouvrirBrouillon());
    // Une publication partagée depuis TikTok, Instagram… a ouvert l'app.
    WidgetsBinding.instance.addPostFrameCallback((_) => _ouvrirPartages());
  }

  bool _partagesOuverts = false;

  /// Ce que les autres apps ont partagé vers Tabl : une feuille par
  /// publication, l'une après l'autre (« C'est quel restaurant ? »).
  Future<void> _ouvrirPartages() async {
    if (_partagesOuverts) return;
    _partagesOuverts = true;
    try {
      final recus = await _services.partage.prendreRecus();
      for (final recu in recus) {
        if (!mounted) return;
        final publication = lirePartage(recu);
        if (publication == null) {
          afficherMessage(context, tr.aucunLienDansCePartage);
          continue;
        }
        await ouvrirPublicationPartagee(context, publication);
      }
    } catch (e) {
      debugPrint('EcranPrincipal: partages : $e');
    } finally {
      _partagesOuverts = false;
    }
  }

  Future<void> _demarrer() async {
    final services = _services;
    services.premiersPas.arreter();
    await services.notificationsSysteme?.activer();
    // Déconnecté pendant la question : ce compte n'est plus là.
    if (!mounted) return;
    await services.premiersPas.demarrer(widget.utilisateur.id);
    if (mounted && services.premiersPas.attendLeProfil) {
      setState(() => _ongletsConstruits.add(TablOnglet.profil));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState etat) {
    if (etat == AppLifecycleState.resumed) {
      unawaited(_compterBrouillons());
      unawaited(_ouvrirPartages());
    }
  }

  /// Y a-t-il un moment commencé à terminer (le point sur le « + ») ?
  Future<void> _compterBrouillons() async {
    try {
      final envois = _services.envois;
      final enAttente = {
        for (final e in await envois.enAttenteDEnvoi()) e.brouillonId,
      };
      final aReprendre = brouillonsAReprendre(
        await envois.brouillons.lister(),
        enAttente: enAttente,
      );
      if (mounted) {
        setState(() => _brouillonATerminer = aReprendre.isNotEmpty);
      }
    } catch (e) {
      debugPrint('EcranPrincipal: brouillons : $e');
    }
  }

  /// Le brouillon resté ouvert quand l'app a été fermée (on était dans la
  /// caméra ou la finalisation) : l'app s'ouvre directement dessus, pour
  /// le terminer. Sinon, elle s'ouvre normalement.
  Future<void> _rouvrirBrouillon() async {
    try {
      final envois = _services.envois;
      final ouvert = await envois.brouillons.brouillonOuvert();
      if (ouvert != null && mounted) {
        final enAttente = {
          for (final e in await envois.enAttenteDEnvoi()) e.brouillonId,
        };
        final aRouvrir = brouillonARouvrir(
          ouvert,
          await envois.brouillons.lister(),
          enAttente: enAttente,
        );
        if (aRouvrir == null) {
          await envois.brouillons.fermerBrouillonOuvert();
        } else if (mounted) {
          await _publier(reprise: aRouvrir);
          return;
        }
      }
    } catch (e) {
      debugPrint('EcranPrincipal: brouillon ouvert : $e');
    }
    await _compterBrouillons();
  }

  @override
  void dispose() {
    _envois?.aMontrer.removeListener(_montrerEnvois);
    _monProfil?.debrancher(_ouvrirMonProfil);
    _versLaCarte?.debrancher(_ouvrirLaCarte);
    WidgetsBinding.instance.removeObserver(this);
    _arret?.cancel();
    _retourBarre?.cancel();
    _barre.dispose();
    _remonterFil.dispose();
    _touchees?.cancel();
    _sessionPerdue?.cancel();
    _reseau?.sansReseau.removeListener(_surReseau);
    super.dispose();
  }

  /// Un rappel de brouillon touché : ce qui était ouvert se referme, puis
  /// ce brouillon se rouvre dans la caméra. Déjà publié ou supprimé (ou un
  /// rappel d'avant l'identifiant) : « + », comme d'habitude.
  Future<void> _reprendreBrouillon(String? brouillonId) async {
    if (!mounted) return;
    final ici = ModalRoute.of(context);
    Navigator.of(context).popUntil((route) => ici == null || route == ici);
    Brouillon? brouillon;
    if (brouillonId != null) {
      try {
        brouillon = await _services.envois.brouillons.charger(brouillonId);
      } catch (e) {
        debugPrint('EcranPrincipal: rappel de brouillon : $e');
      }
    }
    if (!mounted) return;
    await _publier(
      reprise: brouillon == null
          ? null
          : (brouillon: brouillon, etape: EtapeCreation.camera),
    );
  }

  Future<void> _ouvrirNotifications() async {
    if (!mounted) return;
    final services = _services;
    _selectionnerOnglet(TablOnglet.feed);
    // Ce qui était ouvert par-dessus se referme : la notification passe
    // devant.
    final ici = ModalRoute.of(context);
    Navigator.of(context).popUntil((route) => ici == null || route == ici);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranNotifications(
          notificationService: services.notifications,
          abonnementService: services.abonnements,
          souvenirService: services.souvenirs,
          avisService: services.avis,
          carteService: services.carte,
          tableService: services.tables,
        ),
      ),
    );
  }

  // À part le Fil, un onglet n'est construit qu'une fois réellement ouvert
  // (ou approché) : les onglets construisent sinon tous leurs écrans dès le
  // premier affichage, ce qui déclencherait des appels réseau même pour
  // qui ne les visite jamais — et la carte Mapbox est lourde à démarrer.
  // Le profil, construit d'avance, faisait la moitié des demandes de
  // chaque lancement, en même temps que celles du Fil (2026-12-17). Seuls
  // les premiers pas le demandent d'avance ([PremiersPas.attendLeProfil]).
  // L'onglet Tables est en construction : il montre seulement une page
  // d'attente. L'écran des Tables (EcranTables) reste tel quel, prêt :
  // repasser à `false` pour le retrouver.
  static const _tablesEnConstruction = true;

  final Set<TablOnglet> _ongletsConstruits = {TablOnglet.feed};

  /// Voir [EcranCarte.demandesMaCarte].
  int _demandesMaCarte = 0;

  /// Voir [EcranProfil.demandesImport].
  int _demandesImport = 0;

  /// « Ajouter mes repas d'avant », dans le Fil vide : le profil, et
  /// l'import de ses repas.
  void _importerDesRepas() {
    _demandesImport++;
    _selectionnerOnglet(TablOnglet.profil);
  }

  /// « Ma carte », sur la couverture du profil : l'Explorer, en
  /// Constellation.
  void _ouvrirMaCarte() {
    _demandesMaCarte++;
    _selectionnerOnglet(TablOnglet.carte);
  }

  VersLaCarte? _versLaCarte;

  /// Voir [EcranCarte.demande].
  DemandeCarte? _demandeCarte;

  /// « Voir sur la carte », d'une liste, d'un profil, d'une Table, d'une
  /// publication (les pages par-dessus sont déjà refermées).
  void _ouvrirLaCarte(DemandeCarte demande) {
    _demandeCarte = demande;
    _selectionnerOnglet(TablOnglet.carte);
  }

  /// Un onglet qui arrive du bord se montre déjà construit — sauf
  /// l'Explorer : sa carte, lourde à créer, figerait le glissement ; elle
  /// se crée une fois l'onglet posé.
  void _approcherOnglet(int index) {
    final onglet = TablOnglet.values[index];
    if (onglet == TablOnglet.carte || _ongletsConstruits.contains(onglet)) {
      return;
    }
    setState(() => _ongletsConstruits.add(onglet));
  }

  MonProfil? _monProfil;
  EnvoiPublications? _envois;

  void _montrerEnvois() {
    final envois = _envois;
    if (envois == null) return;
    final resultats = envois.aMontrer.value;
    if (!mounted || resultats.isEmpty) return;
    final dernier = resultats.last;
    for (final r in resultats) {
      envois.acquitter(r);
    }
    afficherMessage(context, switch (dernier.issue) {
      IssueReprise.publiee => tr.momentPublieEnVotreAbsence,
      IssueReprise.interrompue => tr.publicationInterrompueBrouillonGarde,
    });
  }

  void _ouvrirMonProfil() => _selectionnerOnglet(TablOnglet.profil);

  void _selectionnerOnglet(TablOnglet onglet) {
    if (onglet == _onglet && onglet == TablOnglet.feed) _remonterFil.value++;
    _deplierBarre();
    setState(() {
      _onglet = onglet;
      _ongletsConstruits.add(onglet);
    });
  }

  /// « + » : le parcours de création ; [reprise] : directement ce
  /// brouillon, à cette étape (l'app avait été fermée dessus).
  Future<void> _publier({
    ({Brouillon brouillon, EtapeCreation etape})? reprise,
  }) async {
    if (_enCreation) return;
    _enCreation = true;
    final ResultatCloche? resultat;
    try {
      resultat = await _ouvrirParcours(reprise);
    } finally {
      _enCreation = false;
    }
    unawaited(_compterBrouillons());
    if (resultat == null || !mounted) return;
    final suite = suiteApresCloche(resultat);
    if (suite.montrerLeFil) {
      setState(() {
        _versionFeed++;
        _onglet = TablOnglet.feed;
      });
    }
    final message = suite.message;
    if (message != null) afficherMessage(context, message);
    // Un moment publié : peut-être le moment de proposer de noter l'app
    // (la fenêtre du système vient par-dessus le Fil).
    if (suite.montrerLeFil) {
      unawaited(_services.demandeDeNote.apresUnePublication());
    }
  }

  Future<ResultatCloche?> _ouvrirParcours(
    ({Brouillon brouillon, EtapeCreation etape})? reprise,
  ) {
    final remplace = widget.ouvrirParcours;
    if (remplace != null) return remplace(context, reprise?.brouillon);
    final services = _services;
    if (reprise != null) {
      return ParcoursCreation.reprendre(
        context,
        brouillon: reprise.brouillon,
        etape: reprise.etape,
        souvenirService: services.souvenirs,
        abonnementService: services.abonnements,
        camera: services.nouvelleCamera(),
        envois: services.envois,
        tableService: services.tables,
        rechercheLieuService: services.rechercheLieu,
        positionService: services.position,
      );
    }
    return ParcoursCreation.avecLesServices(context);
  }

  Widget _feed(ServicesTabl services) => EcranFeed(
    key: ValueKey(_versionFeed),
    souvenirService: services.souvenirs,
    abonnementService: services.abonnements,
    instantService: services.instants,
    notificationService: services.notifications,
    tableService: services.tables,
    rechercheLieuService: services.rechercheLieu,
    positionService: services.position,
    onMaCarte: _ouvrirMaCarte,
    onMonProfil: () => _selectionnerOnglet(TablOnglet.profil),
    onRepasDAvant: _importerDesRepas,
    idMoi: widget.utilisateur.id,
    remonter: _remonterFil,
  );

  Widget _tables(ServicesTabl services) =>
      !_ongletsConstruits.contains(TablOnglet.tables)
      ? const SizedBox.shrink()
      : _tablesEnConstruction
      ? TablEnConstruction(
          titre: tr.vosTables,
          message: tr.cettePageEstEnConstruction,
        )
      : EcranTables(
          tableService: services.tables,
          abonnementService: services.abonnements,
          souvenirService: services.souvenirs,
          estOnglet: true,
        );

  Widget _carte(ServicesTabl services) =>
      !_ongletsConstruits.contains(TablOnglet.carte)
      ? const SizedBox.shrink()
      : EcranCarte(
          carteService: services.carte,
          positionService: services.position,
          tableService: services.tables,
          abonnementService: services.abonnements,
          souvenirService: services.souvenirs,
          avisService: services.avis,
          demandesMaCarte: _demandesMaCarte,
          demande: _demandeCarte,
          onImmersion: (immersion) {
            if (immersion != _immersion) {
              _deplierBarre();
              setState(() => _immersion = immersion);
            }
          },
          onDeplacement: _carteDeplacee,
        );

  Widget _profil(ServicesTabl services) =>
      !_ongletsConstruits.contains(TablOnglet.profil)
      ? const SizedBox.shrink()
      : EcranProfil(
          authService: services.auth,
          abonnementService: services.abonnements,
          souvenirService: services.souvenirs,
          utilisateur: widget.utilisateur,
          tableService: services.tables,
          onMaCarte: _ouvrirMaCarte,
          onPublier: _publier,
          demandesImport: _demandesImport,
        );

  @override
  Widget build(BuildContext context) {
    final services = _services;
    return Scaffold(
      backgroundColor: TablCouleurs.of(context).fond,
      // La barre flotte au-dessus du contenu (Stack), plutôt que
      // `bottomNavigationBar` qui la coincerait pleine largeur contre le
      // bord — voir la note de classe de TablBarreNavigation.
      body: Stack(
        children: [
          NotificationListener<ScrollUpdateNotification>(
            onNotification: _defilement,
            // Hors de son onglet, un écran s'arrête (TickerMode) : ses
            // animations, et ses premiers pas. Depuis le bord de l'écran,
            // on glisse jusqu'à l'onglet d'à côté — sauf depuis la carte :
            // un doigt qui la pince près du bord la quittait (retour d'un
            // testeur, 2026-12-20).
            child: TablOngletsGlissants(
              index: _onglet.index,
              sansGlissement: {TablOnglet.carte.index},
              onGlisse: (i) => _selectionnerOnglet(TablOnglet.values[i]),
              onApproche: _approcherOnglet,
              pages: [
                for (final (onglet, ecran) in [
                  (TablOnglet.feed, _feed(services)),
                  (TablOnglet.tables, _tables(services)),
                  (TablOnglet.carte, _carte(services)),
                  (TablOnglet.profil, _profil(services)),
                ])
                  TickerMode(enabled: _onglet == onglet, child: ecran),
              ],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Builder(
              builder: (_) {
                final cachee = _immersion && _onglet == TablOnglet.carte;
                return IgnorePointer(
                  ignoring: cachee,
                  child: AnimatedSlide(
                    offset: cachee ? const Offset(0, 1.2) : Offset.zero,
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    child: AnimatedOpacity(
                      opacity: cachee ? 0 : 1,
                      duration: const Duration(milliseconds: 240),
                      child: ValueListenableBuilder(
                        valueListenable: _barre,
                        builder: (_, barre, _) => TablBarreNavigation(
                          ongletActif: _onglet,
                          onSelection: _selectionnerOnglet,
                          onPublier: _publier,
                          tassement: barre.tassement,
                          suitLeDoigt: barre.suitLeDoigt,
                          brouillonATerminer: _brouillonATerminer,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
