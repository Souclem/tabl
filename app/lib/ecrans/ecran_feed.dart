import '../navigation/fournisseur_services.dart';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'actions_publications.dart';
import 'ecran_abonnes.dart';
import 'ecran_creer_instant.dart';
import 'ecran_notifications.dart';
import 'ecran_viewer_instants.dart';
import 'gestion_suggestions.dart';
import 'premiers_pas.dart';
import 'sans_reseau.dart';

import '../l10n/textes.dart';

/// Onglet Feed : les souvenirs des gens qu'on suit (et les siens), du
/// plus récent au plus ancien, avec réaction, commentaires et wishlist.
///
/// Structure et copie reprises du prototype fonctionnel
/// (`instruction/Clément (2)/Tabl.dc.html`, bloc `isFeed`) : pas de
/// carte encadrée, pas d'onglets "Récent"/"Pour toi" (jamais réellement
/// dans le prototype — une erreur corrigée en cours de route).
class EcranFeed extends StatefulWidget {
  const EcranFeed({
    required this.souvenirService,
    required this.abonnementService,
    this.instantService,
    this.notificationService,
    this.tableService,
    this.rechercheLieuService,
    this.positionService,
    this.memoireEncarts,
    this.onMaCarte,
    this.onMonProfil,
    this.onRepasDAvant,
    this.idMoi,
    this.remonter,
    super.key,
  });

  final SouvenirService souvenirService;
  final AbonnementService abonnementService;

  /// `null` désactive entièrement les Instants sur cet écran (megaprompt
  /// Bloc 2, règle 52 — feature flag : pas de CTA, pas de module "À
  /// table maintenant", pas de signal, pas de trou UI). C'est aussi ce
  /// que les tests existants obtiennent par défaut, sans rien changer à
  /// leur comportement.
  final InstantService? instantService;

  /// Pour la cloche. `null` : pas de pastille, et le service est celui
  /// des services de l'app ([FournisseurServices]) à l'ouverture des
  /// notifications.
  final NotificationService? notificationService;

  /// Pour modifier ses propres moments et choisir qui les voit. `null` :
  /// ceux des services de l'app ([FournisseurServices]).
  final TableService? tableService;
  final RechercheLieuService? rechercheLieuService;
  final PositionService? positionService;

  /// Les encarts fermés (✕). `null` : retenus sur l'appareil.
  final MemoireEncarts? memoireEncarts;

  /// L'Explorer en Constellation (l'astuce qui la montre). `null` :
  /// l'astuce n'a pas de bouton.
  final VoidCallback? onMaCarte;

  /// L'onglet Profil : sa tête touchée sur sa propre publication.
  final VoidCallback? onMonProfil;

  /// « Ajouter mes repas d'avant », dans le Fil vide de qui n'a encore
  /// aucun souvenir ; `null` : seulement « Trouver des personnes ».
  final VoidCallback? onRepasDAvant;

  /// Mon compte : l'encart « À tester » lit mes repas pour ne proposer
  /// que des restaurants où je ne suis jamais allé. `null` : il se tait.
  final String? idMoi;

  /// Sonne quand on retouche l'onglet du Fil déjà ouvert : le Fil remonte
  /// tout en haut, comme sur Instagram.
  final Listenable? remonter;

  @override
  State<EcranFeed> createState() => _EcranFeedState();
}

class _EcranFeedState extends State<EcranFeed>
    with
        ActionsPublications<EcranFeed>,
        GestionSuggestions<EcranFeed>,
        PremiersPasDeLEcran<EcranFeed>,
        WidgetsBindingObserver {
  @override
  EcranGuide get ecranGuide => EcranGuide.fil;

  @override
  SituationGuide? get situationGuide => switch (souvenirs) {
    null => null,
    final liste => SituationGuide(
      publicationsDuFil: liste.length,
      publicationsDesAutres: liste.where((s) => !s.estAMoi).length,
    ),
  };

  @override
  SouvenirService get souvenirService => widget.souvenirService;

  @override
  AbonnementService get abonnementService => widget.abonnementService;

  @override
  TableService? get tableService => widget.tableService;

  @override
  RechercheLieuService? get rechercheLieuService => widget.rechercheLieuService;

  @override
  PositionService? get positionService => widget.positionService;

  @override
  VoidCallback? get ouvrirMonProfil => widget.onMonProfil;

  // Chargé une fois au départ : cet écran vit dans les onglets de
  // EcranPrincipal, un changement d'onglet ne relance rien.
  Future<void> _chargerFeed() async {
    final frais = await chargerMoments(
      widget.souvenirService.feed,
      vue: VueMoments.feed,
    );
    if (!mounted) return;
    // Les Instants se lisent pour la liste fraîche, une fois : pas déjà
    // pour celle d'avant, montrée en attendant.
    setState(() {
      _feedLu = true;
      if (frais) _signauxCharges = false;
    });
    unawaited(_lireVisitesEncarts());
    await _lireMesSouvenirs();
    essayerPremiersPas();
  }

  @override
  void quandDevant() => unawaited(_lireMesSouvenirs());

  /// La base a répondu au moins une fois (ou le réseau manque).
  bool _feedLu = false;

  /// A-t-on déjà des repas d'avant ? Lu dans ce que le profil a gardé
  /// (rien de plus à demander à la base). Seul un Fil vide le montre :
  /// le profil pas encore ouvert sur ce téléphone, il le demande.
  bool _aDesSouvenirs = false;

  Future<void> _lireMesSouvenirs() async {
    final moi = widget.idMoi;
    if (moi == null || widget.onRepasDAvant == null) return;
    try {
      final miens =
          await widget.souvenirService.dejaVu(VueMoments.de(moi)) ??
          (_feedLu && (souvenirs?.isEmpty ?? false)
              ? await widget.souvenirService.souvenirsDe(moi)
              : null);
      final aDesSouvenirs = miens?.any((m) => m.estSouvenir) ?? false;
      if (mounted && aDesSouvenirs != _aDesSouvenirs) {
        setState(() => _aDesSouvenirs = aDesSouvenirs);
      }
    } catch (e) {
      debugPrint('EcranFeed: mes souvenirs : $e');
    }
  }

  /// Tirer vers le bas, ou revenir d'une page où ce qui est visible a pu
  /// changer : la liste affichée reste jusqu'à ce que la nouvelle arrive.
  Future<void> _rafraichir() {
    _verifierNotifications();
    // La carte reste où elle est ; ses boutons, eux, se remettent à
    // jour (on a pu suivre quelqu'un depuis son profil).
    if (_suggestionsDansLeFeed) chargerSuggestions();
    return _chargerFeed();
  }

  @override
  void recharger() => _rafraichir();

  @override
  Future<void> ouvrirProfilSuggere(String profilId, String pseudo) =>
      ouvrirProfilDe(profilId, pseudo);

  @override
  void apresSuiviSuggere(StatutAbonnement statut) {
    // Un Feed vide se remplit dès qu'on suit quelqu'un de public.
    if (statut == StatutAbonnement.abonne && (souvenirs?.isEmpty ?? false)) {
      recharger();
    }
  }

  /// La place des suggestions a été décidée pour ce Feed.
  bool _suggestionsDecidees = false;

  /// Les suggestions ont leur carte au milieu des publications.
  bool _suggestionsDansLeFeed = false;

  /// Les suggestions demandées dès l'ouverture, en même temps que le Feed
  /// (elles attendaient sa réponse : sur un Feed vide, elles sont
  /// l'essentiel de l'écran).
  Future<void>? _suggestionsLues;

  /// Une fois par Feed : un Feed vide montre les suggestions sous son
  /// invitation ; sinon, elles se glissent après la 4ᵉ publication (voir
  /// [positionSuggestionsDansLeFeed]), dans chaque Feed qui en a.
  Future<void> _deciderSuggestions(List<SouvenirFeed> souvenirs) async {
    if (_suggestionsDecidees) return;
    _suggestionsDecidees = true;
    await (_suggestionsLues ??= chargerSuggestions());
    _suggestionsLues = null;
    if (!mounted || souvenirs.isEmpty || (suggestions?.isEmpty ?? true)) {
      return;
    }
    setState(() => _suggestionsDansLeFeed = true);
  }

  /// Combien de nouvelles notifications : le nombre sur la cloche.
  int _nouveautes = 0;

  /// Le point sur le bouton d'ajout d'abonnements : des demandes
  /// attendent (même source que le badge du Profil).
  late final Future<int> _futurDemandes = widget.abonnementService
      .nombreDemandesEnAttente();

  /// La cloche se revérifie chaque minute tant que l'app est ouverte,
  /// et dès qu'on y revient.
  Timer? _veilleNotifications;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.remonter?.addListener(_remonter);
    _chargerFeed();
    _suggestionsLues = chargerSuggestions();
    _verifierNotifications();
    _veiller();
    _memoireEncarts.fermes().then((fermes) {
      if (mounted) setState(() => _encartsFermes.addAll(fermes));
    });
  }

  // --- Les encarts (voir encarts_feed.dart) -------------------------------

  late final MemoireEncarts _memoireEncarts =
      widget.memoireEncarts ?? MemoireEncartsPreferences();
  final _encartsFermes = <String>{};

  void _fermerEncart(EncartFeed encart) {
    setState(() => _encartsFermes.add(encart.id));
    unawaited(_memoireEncarts.fermer(encart.id));
  }

  VoidCallback? _actionAstuce(ActionEncart? action) => switch (action) {
    ActionEncart.trouverDesPersonnes => _allerVersAbonnes,
    ActionEncart.maCarte => widget.onMaCarte,
    _ => null,
  };

  /// Les repas lus en plus du Feed pour deux statistiques (« Nouvelle
  /// ville », « À tester ») ; mes repas, une fois pour toutes.
  VisitesEncarts _visitesEncarts = (mesVisites: null, visitesDe: const {});

  Future<void> _lireVisitesEncarts() async {
    final liste = souvenirs;
    if (liste == null) return;
    final visites = await lireVisitesEncarts(
      widget.souvenirService,
      moi: widget.idMoi,
      souvenirs: liste,
      maintenant: DateTime.now(),
      deja: _visitesEncarts,
    );
    if (mounted) setState(() => _visitesEncarts = visites);
  }

  Widget _encart(EncartFeed encart, Widget? carteSuggestions) {
    void fermer() => _fermerEncart(encart);
    return switch (encart.forme) {
      null => Padding(
        padding: const EdgeInsets.symmetric(vertical: TablTokens.espaceL),
        child: carteSuggestions,
      ),
      EncartPodium(
        :final etiquette,
        :final coin,
        :final titre,
        :final marches,
      ) =>
        TablEncartPodium(
          etiquette: etiquette,
          coin: coin,
          titre: titre,
          marches: [
            for (final m in marches)
              MarchePodium(
                nom: m.souvenir.restaurantNom,
                detail: m.detail,
                onTap: () => ouvrirRestaurant(m.souvenir),
              ),
          ],
          onFermer: fermer,
        ),
      final EncartVille v => TablEncartVille(
        pseudo: v.souvenir.auteurPseudo,
        photoPersonne: v.souvenir.auteurPhotoUrl,
        onPresseAuteur: () => ouvrirProfil(v.souvenir),
        etiquette: v.etiquette,
        coin: v.coin,
        numero: v.numero,
        ville: v.ville,
        legende: v.legende,
        photoLieu: v.souvenir.photoPetite,
        nomLieu: v.souvenir.restaurantNom,
        detailLieu: v.detailLieu,
        libelleAction: tr.voir,
        onAction: () => ouvrirRestaurant(v.souvenir),
        onFermer: fermer,
      ),
      final EncartListe l => TablEncartListe(
        etiquette: l.etiquette,
        coin: l.coin,
        titre: l.titre,
        titreAccent: l.titreAccent,
        texte: l.texte,
        lignes: [
          for (final ligne in l.lignes)
            LigneEncartListe(
              photoUrl: ligne.souvenir.photoPetite,
              nom: ligne.souvenir.restaurantNom,
              detail: ligne.detail,
              emoji: ligne.emoji,
              enregistre: _momentAJour(ligne.souvenir).estEnvie,
              onTap: () => ouvrirRestaurant(ligne.souvenir),
              onEnregistrer: () => basculerEnvie(_momentAJour(ligne.souvenir)),
            ),
        ],
        onFermer: fermer,
      ),
      final EncartChiffre c => TablEncartChiffre(
        pseudo: c.souvenir.auteurPseudo,
        photoPersonne: c.souvenir.auteurPhotoUrl,
        onPresseAuteur: () => ouvrirProfil(c.souvenir),
        etiquette: c.etiquette,
        coin: c.coin,
        chiffre: c.chiffre,
        exposant: c.exposant,
        mots: c.mots,
        photo: c.souvenir.photoPetite,
        texte: c.texte,
        libelleAction: c.libelleAction,
        onAction: switch (c.action) {
          ActionEncart.profil => () => ouvrirProfil(c.souvenir),
          _ => () => ouvrirRestaurant(c.souvenir),
        },
        onFermer: fermer,
      ),
      final EncartAstuce a => TablEncartAstuce(
        etiquette: tr.astuce,
        emoji: a.emoji,
        titre: a.titre,
        texte: a.texte,
        libelleAction: a.libelleAction,
        onAction: _actionAstuce(a.action),
        onFermer: fermer,
      ),
    };
  }

  /// Le moment tel qu'il est maintenant dans la liste (une envie a pu
  /// changer depuis le calcul de l'encart).
  SouvenirFeed _momentAJour(SouvenirFeed s) =>
      souvenirs?.firstWhere((m) => m.id == s.id, orElse: () => s) ?? s;

  @override
  void didUpdateWidget(EcranFeed ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.remonter != widget.remonter) {
      ancien.remonter?.removeListener(_remonter);
      widget.remonter?.addListener(_remonter);
    }
  }

  /// Le réseau revient : le Fil se relit tout seul (il restait sur sa
  /// dernière version, ou sur l'erreur, jusqu'à un geste).
  EtatReseau? _reseau;
  bool _sansReseau = false;

  void _surReseau() {
    final sans = _reseau?.sansReseau.value ?? false;
    if (_sansReseau && !sans && mounted) _rafraichir();
    _sansReseau = sans;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reseau != null) return;
    _reseau = FournisseurServices.maybeOf(context)?.reseau;
    _sansReseau = _reseau?.sansReseau.value ?? false;
    _reseau?.sansReseau.addListener(_surReseau);
  }

  @override
  void dispose() {
    _reseau?.sansReseau.removeListener(_surReseau);
    widget.remonter?.removeListener(_remonter);
    _defilement.dispose();
    _veilleNotifications?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// La liste du Fil, pour la ramener en haut ([EcranFeed.remonter]).
  final _defilement = ScrollController();

  void _remonter() {
    if (!_defilement.hasClients || _defilement.offset <= 0) return;
    // De très loin, on saute près du haut d'abord : l'animation garde
    // alors la même vitesse, quelle que soit la distance.
    final limite = MediaQuery.sizeOf(context).height * 2;
    if (_defilement.offset > limite) _defilement.jumpTo(limite);
    _defilement.animateTo(
      0,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState etat) {
    if (etat == AppLifecycleState.resumed) {
      _verifierNotifications();
      _veiller();
    } else if (etat == AppLifecycleState.paused) {
      _veilleNotifications?.cancel();
    }
  }

  void _veiller() {
    _veilleNotifications?.cancel();
    if (widget.notificationService == null) return;
    _veilleNotifications = Timer.periodic(const Duration(minutes: 1), (_) {
      // Déjà « 9+ » : une de plus ne changerait rien, la base n'est pas
      // redemandée avant qu'on ouvre la cloche.
      if (_nouveautes <= nombreMaxNouveautesComptees) _verifierNotifications();
    });
  }

  Future<void> _verifierNotifications() async {
    final service = widget.notificationService;
    if (service == null) return;
    try {
      final nouveautes = await service.nombreDeNouveautes();
      // Rien ne change : pas de reconstruction du Feed chaque minute.
      if (!mounted || nouveautes == _nouveautes) return;
      setState(() => _nouveautes = nouveautes);
    } catch (e) {
      debugPrint('EcranFeed: notifications : $e');
    }
  }

  Future<void> _ouvrirNotifications() async {
    final services = FournisseurServices.of(context);
    setState(() => _nouveautes = 0);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranNotifications(
          notificationService:
              widget.notificationService ?? services.notifications,
          abonnementService: widget.abonnementService,
          souvenirService: widget.souvenirService,
          avisService: services.avis,
          carteService: services.carte,
          tableService: widget.tableService ?? services.tables,
        ),
      ),
    );
    if (!mounted) return;
    // Une demande acceptée, un moment ouvert : de quoi revoir le Feed.
    recharger();
  }

  // Instants : chargés en un seul appel groupé une fois le Feed connu
  // (même principe que réactions/commentaires/amis tagués), pas une
  // requête par post. Vide et jamais rechargé si `instantService` est
  // absent (règle 52).
  Map<String, SignalInstants> _signaux = {};
  bool _signauxCharges = false;

  Future<void> _chargerSignaux(List<SouvenirFeed> souvenirs) async {
    final service = widget.instantService;
    if (service == null || !_feedLu || _signauxCharges) return;
    _signauxCharges = true;
    final Map<String, SignalInstants> signaux;
    try {
      signaux = await service.signaux(souvenirs.map((s) => s.id).toList());
    } catch (e) {
      // Sans réseau (rien de gardé : la lecture dépend de l'heure) : pas
      // d'Instants pour l'instant ; le prochain rafraîchissement réessaie.
      debugPrint('EcranFeed: Instants : $e');
      return;
    }
    if (!mounted) return;
    setState(() => _signaux = signaux);
  }

  List<_CandidatATableMaintenant> get _candidatsATableMaintenant {
    final souvenirs = this.souvenirs;
    if (souvenirs == null) return const [];
    final candidats = [
      for (final s in souvenirs)
        if (_signaux[s.id]?.aDesInstants ?? false)
          _CandidatATableMaintenant(souvenir: s, signal: _signaux[s.id]!),
    ];
    // Règle 13 : non vu d'abord, puis activité la plus récente — jamais
    // de classement social.
    candidats.sort((a, b) {
      final nonVuA = a.signal.nonVus > 0;
      final nonVuB = b.signal.nonVus > 0;
      if (nonVuA != nonVuB) return nonVuA ? -1 : 1;
      final dateA = a.signal.plusRecentActifLe ?? DateTime(0);
      final dateB = b.signal.plusRecentActifLe ?? DateTime(0);
      return dateB.compareTo(dateA);
    });
    return candidats;
  }

  Future<void> _ouvrirInstants(String experienceId) async {
    final candidats = _candidatsATableMaintenant;
    var index = candidats.indexWhere((c) => c.souvenir.id == experienceId);
    List<_CandidatATableMaintenant> contextes = candidats;
    if (index == -1) {
      // Un seul Instant actif (règle 11 : le signal du post suffit,
      // pas d'entrée "À table maintenant") — le contexte se limite à
      // cette expérience.
      final souvenir = souvenirs!.firstWhere((s) => s.id == experienceId);
      contextes = [
        _CandidatATableMaintenant(
          souvenir: souvenir,
          signal: _signaux[experienceId] ?? SignalInstants.aucun,
        ),
      ];
      index = 0;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranViewerInstants(
          instantService: widget.instantService!,
          contextes: [
            for (final c in contextes)
              ContexteInstant(
                experienceId: c.souvenir.id,
                auteurPseudo: c.souvenir.auteurPseudo,
                auteurId: c.souvenir.auteurId,
                restaurantNom: c.souvenir.restaurantNom,
                ville: nomVilleLisible(c.souvenir.ville),
              ),
          ],
          indexInitial: index,
          onVoirExperience: (_) => Navigator.of(context).pop(),
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _signauxCharges = false);
    _chargerSignaux(souvenirs!);
  }

  void _ouvrirSheetATableMaintenant() {
    final candidats = _candidatsATableMaintenant;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: TablCouleurs.of(context).plein,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TablTokens.espaceM,
                TablTokens.espaceS,
                TablTokens.espaceM,
                TablTokens.espaceS,
              ),
              child: Text(
                tr.aTableMaintenant,
                style: TablCouleurs.of(context).titreFeuille,
              ),
            ),
            for (final candidat in candidats)
              TablLigneATableMaintenant(
                auteurPseudo: candidat.souvenir.auteurPseudo,
                restaurantNom: candidat.souvenir.restaurantNom,
                libelleInstants: candidat.signal.nonVus > 1
                    ? tr.nonVusNouveauxInstants(candidat.signal.nonVus)
                    : candidat.signal.nonVus == 1
                    ? tr.n1NouvelInstant
                    : (candidat.signal.total > 1
                          ? tr.totalInstants(candidat.signal.total)
                          : tr.vu),
                nonVu: candidat.signal.nonVus > 0,
                onTap: () {
                  Navigator.of(context).pop();
                  _ouvrirInstants(candidat.souvenir.id);
                },
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _ajouterInstant(String experienceId) async {
    final service = widget.instantService;
    if (service == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranCreerInstant(
          instantService: service,
          experienceId: experienceId,
        ),
      ),
    );
    if (!mounted) return;
    setState(() => _signauxCharges = false);
    _chargerSignaux(souvenirs!);
  }

  void _allerVersAbonnes() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranAbonnes(
          abonnementService: widget.abonnementService,
          souvenirService: widget.souvenirService,
        ),
      ),
    );
  }

  Widget _liste(List<SouvenirFeed> souvenirs, {Widget? entete}) {
    final carte = _suggestionsDansLeFeed ? carteSuggestions : null;
    final encarts = encartsDuFeed(
      souvenirs: souvenirs,
      maintenant: DateTime.now(),
      fermes: _encartsFermes,
      avecSuggestions: carte != null,
      visites: _visitesEncarts,
    );
    final places = placesEncarts(souvenirs.length, encarts.length);
    // Ce que montre la liste, dans l'ordre : chaque encart avant la
    // publication qui suit sa place. Chacun a sa clé : une liste plus
    // fraîche qui arrive par-dessus garde chaque publication à sa place,
    // avec son état. L'en-tête (« À table maintenant ») est toujours là,
    // sa hauteur grandit quand il arrive : le Fil glisse au lieu de sauter.
    final elements = <({Key cle, Widget Function() construire})>[
      (
        cle: const ValueKey('entete'),
        construire: () => AnimatedSize(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: entete ?? const SizedBox(width: double.infinity),
        ),
      ),
    ];
    var k = 0;
    for (var i = 0; i <= souvenirs.length; i++) {
      while (k < places.length && places[k] == i) {
        // Le sien, et les autres qu'on fait glisser de côté.
        final pages = encartsAGlisser(encarts, k++);
        final cle = ValueKey([for (final e in pages) e.id].join(' '));
        elements.add((
          cle: cle,
          construire: () => TablPagesGlissantes(
            key: cle,
            pages: [for (final e in pages) _encart(e, carte)],
          ),
        ));
      }
      if (i < souvenirs.length) {
        final souvenir = souvenirs[i];
        final rang = i;
        // Après les squelettes, les premières montent en fondu, l'une
        // après l'autre ; jamais ensuite (toujours le même widget autour :
        // la publication garde son état).
        final cle = ValueKey('moment ${souvenir.id}');
        elements.add((
          cle: cle,
          construire: () => TablApparition(
            key: cle,
            anime: _reveler && rang < 3,
            retard: Duration(milliseconds: 80 * rang),
            duree: const Duration(milliseconds: 550),
            montee: 10,
            child: _publication(souvenir),
          ),
        ));
      }
    }
    elements.add((cle: const ValueKey('pied'), construire: _PiedDeFeed.new));
    return TablRafraichir(
      decalage: TablEcranVerre.haut(context),
      onRefresh: rafraichirEnLeDisant(context, _rafraichir),
      child: ListView.builder(
        controller: _defilement,
        // Même un Feed court se tire vers le bas.
        physics: const AlwaysScrollableScrollPhysics(),
        // Le haut défile sous la barre de verre ; la barre de navigation
        // flotte par-dessus le bas (voir EcranPrincipal) : une marge basse
        // généreuse évite qu'elle ne masque le dernier post.
        padding: EdgeInsets.fromLTRB(
          0,
          TablEcranVerre.haut(context) + TablTokens.espaceS,
          0,
          TablTokens.espaceXxl + TablTokens.espaceL,
        ),
        itemCount: elements.length,
        itemBuilder: (context, index) => KeyedSubtree(
          key: elements[index].cle,
          child: elements[index].construire(),
        ),
        findChildIndexCallback: (cle) {
          final i = elements.indexWhere((e) => e.cle == cle);
          return i < 0 ? null : i;
        },
      ),
    );
  }

  /// Depuis quand les squelettes sont là ; `null` : pas montrés.
  Stopwatch? _squelette;

  /// La première liste arrive après les squelettes : elle monte en fondu.
  bool _reveler = false;

  /// La première liste est posée : les squelettes, s'ils ont eu le temps
  /// d'être vus, laissent la place en fondu.
  void _apresSquelettes() {
    final squelette = _squelette;
    if (squelette == null) return;
    _squelette = null;
    _reveler = squelette.elapsed >= TablSqueletteFil.delai;
    // Seulement cette fois : une publication qui revient à l'écran en
    // remontant n'a pas à refaire son entrée.
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveler = false);
  }

  /// Les photos déjà demandées d'avance.
  final _prechargees = <String>{};

  /// Les photos des trois publications qui suivent [souvenir], chargées
  /// d'avance : en descendant, elles sont déjà là.
  void _prechargerApres(SouvenirFeed souvenir) {
    final liste = souvenirs;
    if (liste == null) return;
    final i = liste.indexWhere((s) => s.id == souvenir.id);
    if (i < 0) return;
    // La largeur de la colonne du Fil (`TablColonne`), comme à l'affichage.
    final taille = TablPublication.taillePhoto(
      math.min(MediaQuery.sizeOf(context).width, TablTokens.largeurColonne),
    );
    for (final suivant in liste.skip(i + 1).take(3)) {
      final url = suivant.photoUrl;
      if (url == null || !_prechargees.add(url)) continue;
      unawaited(TablImageReseau.precharger(context, url, taille));
    }
  }

  Widget _publication(SouvenirFeed souvenir) {
    _prechargerApres(souvenir);
    final signal = _signaux[souvenir.id];
    return construirePublication(
      souvenir,
      contexte: ContextePublication.feed,
      onOuvrirLieu: () => ouvrirRestaurant(souvenir),
      // Ses propres moments : les modifier, choisir qui les voit,
      // les supprimer, depuis le Feed aussi. Un moment chez moi : en
      // retirer mon nom.
      onOptions: () => optionsPublication(souvenir),
      signal: signal,
      onOuvrirInstants: (signal?.aDesInstants ?? false)
          ? () => _ouvrirInstants(souvenir.id)
          : null,
      onAjouterInstant:
          (souvenir.estAMoi && (signal?.fenetreCreationOuverte ?? false))
          ? () => _ajouterInstant(souvenir.id)
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    // Charte « verre » : le Fil défile sous une barre de verre, sur le fond
    // de nuit.
    return TablEcranVerre(
      barre: _BarreSuperieure(
        nouveautes: libelleNouveautes(_nouveautes),
        futurDemandes: _futurDemandes,
        onAjouterAmis: _allerVersAbonnes,
        onNotifications: _ouvrirNotifications,
      ),
      corps: Builder(
        builder: (context) {
          final souvenirs = this.souvenirs;
          if (souvenirs == null) {
            if (erreurMoments == null) {
              // Rien encore d'affiché : deux publications grises, à leur
              // place exacte, jamais une roue.
              _squelette ??= Stopwatch()..start();
              return ListView(
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.only(
                  top: TablEcranVerre.haut(context) + TablTokens.espaceS,
                ),
                children: const [TablSqueletteFil()],
              );
            }
            // La lecture a échoué (l'erreur réelle est déjà dans les logs) :
            // de quoi réessayer (sans, un premier lancement sans réseau
            // restait là).
            return Padding(
              padding: EdgeInsets.only(top: TablEcranVerre.haut(context)),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      messageErreurGenerique,
                      textAlign: TextAlign.center,
                      style: c.corps.copyWith(color: c.texteDetail),
                    ),
                    const SizedBox(height: TablTokens.espaceM),
                    TablBouton(
                      secondaire: true,
                      libelle: tr.reessayer,
                      onPresse: recharger,
                    ),
                  ],
                ),
              ),
            );
          }
          _apresSquelettes();

          _deciderSuggestions(souvenirs);
          if (souvenirs.isEmpty) {
            return Padding(
              padding: EdgeInsets.only(top: TablEcranVerre.haut(context)),
              child: _EtatVide(
                onAjouterAmis: _allerVersAbonnes,
                onRepasDAvant: _aDesSouvenirs ? null : widget.onRepasDAvant,
                suggestions: carteSuggestions,
              ),
            );
          }
          _chargerSignaux(souvenirs);

          final candidats = _candidatsATableMaintenant;
          // Charte « verre » : la photo du dernier moment, floutée, derrière
          // tout le Fil.
          return _liste(
            souvenirs,
            // Règle 11 : seulement à partir de 2 expériences
            // actives — sinon le signal du post lui-même suffit,
            // pas la peine d'un module en plus.
            entete: candidats.length >= 2
                ? TablRaccourciATableMaintenant(
                    nombre: candidats.length,
                    onPresse: _ouvrirSheetATableMaintenant,
                  )
                : null,
          );
        },
      ),
    );
  }
}

/// Le haut du Fil : « Tabl. », le bouton d'ajout d'abonnements (un point
/// quand des demandes attendent) et la cloche avec le nombre de nouvelles.
class _BarreSuperieure extends StatelessWidget {
  const _BarreSuperieure({
    required this.nouveautes,
    required this.futurDemandes,
    required this.onAjouterAmis,
    required this.onNotifications,
  });

  /// « 4 », « 9+ » ; `null` : rien de neuf.
  final String? nouveautes;
  final Future<int> futurDemandes;
  final VoidCallback onAjouterAmis;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: TablTokens.espaceM),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text('Tabl.', style: c.marque),
            ),
          ),
          FutureBuilder<int>(
            future: futurDemandes,
            builder: (context, demandes) => TablBoutonVerre(
              icone: Icons.person_add_alt_1_outlined,
              libelle: tr.ajouterDesAbonnements,
              pastille: (demandes.data ?? 0) > 0,
              onPresse: onAjouterAmis,
            ),
          ),
          const SizedBox(width: TablTokens.espaceS),
          TablBoutonVerre(
            icone: Icons.notifications_none_rounded,
            libelle: tr.notifications,
            compte: nouveautes,
            onPresse: onNotifications,
          ),
        ],
      ),
    );
  }
}

/// Un Feed vide : les débuts (« Bientôt ici, des… brunchs »), et des
/// personnes à suivre quand on en a à proposer.
class _EtatVide extends StatelessWidget {
  const _EtatVide({
    required this.onAjouterAmis,
    this.onRepasDAvant,
    this.suggestions,
  });

  final VoidCallback onAjouterAmis;

  /// Ses repas d'avant d'abord, tant qu'il n'y en a aucun ; « Trouver des
  /// personnes » passe alors en lien dessous.
  final VoidCallback? onRepasDAvant;

  /// Des gens à suivre, sous l'invitation ; `null` : personne à proposer.
  final Widget? suggestions;

  @override
  Widget build(BuildContext context) {
    final repas = onRepasDAvant;
    final suggestions = this.suggestions;
    return TablDebuts(
      debut: tr.bientotIciDes,
      mots: [tr.diners, tr.brunchs, tr.cafes, tr.aperos, tr.bonnesAdresses],
      texte: tr.lesMomentsDesPersonnesQue,
      libelleAction: repas == null
          ? tr.trouverDesPersonnes
          : tr.ajouterMesRepasDAvant,
      onAction: repas ?? onAjouterAmis,
      bulle: invitationRepas(DateTime.now()),
      cibleCartes: 'fil-contenu',
      enDessous: repas == null
          ? suggestions
          : Column(
              children: [
                TablBoutonTexte(
                  libelle: tr.trouverDesPersonnes,
                  onPresse: onAjouterAmis,
                ),
                if (suggestions != null) ...[
                  const SizedBox(height: TablTokens.espaceS),
                  suggestions,
                ],
              ],
            ),
    );
  }
}

class _PiedDeFeed extends StatelessWidget {
  const _PiedDeFeed();

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.all(TablTokens.espaceL),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            size: 18,
            color: c.texteDetail,
          ),
          const SizedBox(width: TablTokens.espaceS),
          Text(tr.vousEtesAJour, style: c.detail),
        ],
      ),
    );
  }
}

/// Une expérience candidate à "À table maintenant" — le souvenir Feed
/// déjà chargé, plus son signal Instants.
class _CandidatATableMaintenant {
  const _CandidatATableMaintenant({
    required this.souvenir,
    required this.signal,
  });

  final SouvenirFeed souvenir;
  final SignalInstants signal;
}
