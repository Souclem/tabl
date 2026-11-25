import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import 'ecran_carte.dart';
import 'ecran_feed.dart';
import 'ecran_notifications.dart';
import 'ecran_profil.dart';
import 'ecran_tables.dart';
import 'parcours_creation.dart';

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

  /// La Constellation est ouverte en plein écran : la barre s'efface.
  bool _immersion = false;

  /// Un moment commencé attend d'être terminé : un point sur le « + ».
  bool _brouillonATerminer = false;

  /// Le parcours de création est ouvert (pas deux à la fois).
  bool _enCreation = false;

  /// Change à chaque moment publié : le Feed repart de zéro et le montre.
  int _versionFeed = 0;

  /// La barre se tasse pendant qu'on descend dans une liste, et reprend
  /// sa taille dès qu'on s'arrête un instant.
  bool _barreCompacte = false;
  Timer? _reprise;
  double _derniereHauteur = 0;

  bool _defilement(ScrollUpdateNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    final y = notification.metrics.pixels;
    final descend = y > _derniereHauteur + 2;
    _derniereHauteur = y;
    final compacte = descend && y > 80;
    if (compacte != _barreCompacte) setState(() => _barreCompacte = compacte);
    _reprise?.cancel();
    _reprise = Timer(const Duration(milliseconds: 700), () {
      if (mounted && _barreCompacte) setState(() => _barreCompacte = false);
    });
    return false;
  }

  /// Les notifications du téléphone : autorisées et enregistrées une
  /// fois connecté ; une notification touchée ouvre la cloche, un rappel de
  /// brouillon rouvre ce brouillon.
  StreamSubscription<NotificationTouchee>? _touchees;

  @override
  void initState() {
    super.initState();
    final systeme = _services.notificationsSysteme;
    if (systeme != null) {
      _touchees = systeme.touchees.listen(
        (touchee) => touchee.type == typeNotificationBrouillon
            ? _reprendreBrouillon(touchee.brouillonId)
            : _ouvrirNotifications(),
      );
      // Après le premier affichage : la question d'iOS arrive sur l'app,
      // pas sur un écran blanc.
      WidgetsBinding.instance.addPostFrameCallback((_) => systeme.activer());
    }
    WidgetsBinding.instance.addObserver(this);
    // L'app avait été fermée en plein parcours : on y retourne.
    WidgetsBinding.instance.addPostFrameCallback((_) => _rouvrirBrouillon());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState etat) {
    if (etat == AppLifecycleState.resumed) unawaited(_compterBrouillons());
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
    WidgetsBinding.instance.removeObserver(this);
    _reprise?.cancel();
    _touchees?.cancel();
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

  // Les onglets Tables et Carte ne sont construits qu'une fois réellement
  // ouverts : IndexedStack construit sinon tous ses enfants dès le
  // premier affichage, ce qui déclencherait des appels réseau même pour
  // qui ne les visite jamais — et la carte Mapbox est lourde à démarrer.
  // L'onglet Tables est en construction : il montre seulement une page
  // d'attente. L'écran des Tables (EcranTables) reste tel quel, prêt :
  // repasser à `false` pour le retrouver.
  static const _tablesEnConstruction = true;

  final Set<TablOnglet> _ongletsConstruits = {
    TablOnglet.feed,
    TablOnglet.profil,
  };

  /// Voir [EcranCarte.demandesMaCarte].
  int _demandesMaCarte = 0;

  /// « Ma carte », sur la couverture du profil : l'Explorer, en
  /// Constellation.
  void _ouvrirMaCarte() {
    _demandesMaCarte++;
    _selectionnerOnglet(TablOnglet.carte);
  }

  void _selectionnerOnglet(TablOnglet onglet) {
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
    return ParcoursCreation.ouvrir(
      context,
      souvenirService: services.souvenirs,
      abonnementService: services.abonnements,
      camera: services.nouvelleCamera(),
      envois: services.envois,
      tableService: services.tables,
      rechercheLieuService: services.rechercheLieu,
      positionService: services.position,
    );
  }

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
            child: IndexedStack(
              index: _onglet.index,
              children: [
                EcranFeed(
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
                ),
                !_ongletsConstruits.contains(TablOnglet.tables)
                    ? const SizedBox.shrink()
                    : _tablesEnConstruction
                    ? const TablEnConstruction(
                        titre: 'Vos Tables',
                        message:
                            'Cette page est en construction.\n'
                            'Elle arrive bientôt.',
                      )
                    : EcranTables(
                        tableService: services.tables,
                        abonnementService: services.abonnements,
                        souvenirService: services.souvenirs,
                        estOnglet: true,
                      ),
                _ongletsConstruits.contains(TablOnglet.carte)
                    // Hors de l'onglet, le ciel de la Constellation s'arrête.
                    ? TickerMode(
                        enabled: _onglet == TablOnglet.carte,
                        child: EcranCarte(
                          carteService: services.carte,
                          positionService: services.position,
                          tableService: services.tables,
                          abonnementService: services.abonnements,
                          souvenirService: services.souvenirs,
                          avisService: services.avis,
                          demandesMaCarte: _demandesMaCarte,
                          onImmersion: (immersion) {
                            if (immersion != _immersion) {
                              setState(() => _immersion = immersion);
                            }
                          },
                        ),
                      )
                    : const SizedBox.shrink(),
                EcranProfil(
                  authService: services.auth,
                  abonnementService: services.abonnements,
                  souvenirService: services.souvenirs,
                  utilisateur: widget.utilisateur,
                  tableService: services.tables,
                  onMaCarte: _ouvrirMaCarte,
                  onPublier: _publier,
                ),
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
                      child: TablBarreNavigation(
                        ongletActif: _onglet,
                        onSelection: _selectionnerOnglet,
                        onPublier: _publier,
                        compacte: _barreCompacte,
                        brouillonATerminer: _brouillonATerminer,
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
