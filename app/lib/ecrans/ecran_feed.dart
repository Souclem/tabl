import '../navigation/fournisseur_services.dart';
import 'dart:async';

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
    this.memoireSuggestions,
    this.memoireEncarts,
    this.onMaCarte,
    this.onMonProfil,
    this.onRepasDAvant,
    this.idMoi,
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

  /// Quand la carte des suggestions est apparue pour la dernière
  /// fois. `null` : retenu sur l'appareil.
  final MemoireSuggestions? memoireSuggestions;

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

  // Chargé une fois au départ : cet écran vit dans l'IndexedStack de
  // EcranPrincipal, un changement d'onglet ne relance rien.
  Future<void> _chargerFeed() async {
    if (await chargerMoments(
          widget.souvenirService.feed,
          vue: VueMoments.feed,
        ) &&
        mounted) {
      // Les Instants se relisent pour la liste fraîche.
      setState(() => _signauxCharges = false);
    }
    unawaited(_lireVisitesEncarts());
    await _lireMesSouvenirs();
    essayerPremiersPas();
  }

  @override
  void quandDevant() => unawaited(_lireMesSouvenirs());

  /// A-t-on déjà des repas d'avant ? Lu dans ce que le profil a gardé
  /// (rien de plus à demander à la base) ; inconnu : non.
  bool _aDesSouvenirs = false;

  Future<void> _lireMesSouvenirs() async {
    final moi = widget.idMoi;
    if (moi == null || widget.onRepasDAvant == null) return;
    try {
      final miens = await widget.souvenirService.dejaVu(VueMoments.de(moi));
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

  /// Une fois par Feed : un Feed vide montre toujours les suggestions ;
  /// sinon, elles s'y glissent de temps en temps (voir
  /// [suggestionsDuesDansLeFeed]).
  Future<void> _deciderSuggestions(List<SouvenirFeed> souvenirs) async {
    if (_suggestionsDecidees) return;
    _suggestionsDecidees = true;
    final memoire =
        widget.memoireSuggestions ?? MemoireSuggestionsPreferences();
    final maintenant = DateTime.now();
    if (souvenirs.isNotEmpty &&
        !suggestionsDuesDansLeFeed(
          derniereApparition: await memoire.derniereApparition(),
          maintenant: maintenant,
        )) {
      return;
    }
    await chargerSuggestions();
    if (!mounted || souvenirs.isEmpty || (suggestions?.isEmpty ?? true)) {
      return;
    }
    setState(() => _suggestionsDansLeFeed = true);
    await memoire.noterApparition(maintenant);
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
    _chargerFeed();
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
        etiquette: v.etiquette,
        coin: v.coin,
        numero: v.numero,
        ville: v.ville,
        legende: v.legende,
        photoLieu: v.souvenir.photoUrl,
        nomLieu: v.souvenir.restaurantNom,
        detailLieu: v.detailLieu,
        libelleAction: 'Voir',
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
              photoUrl: ligne.souvenir.photoUrl,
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
        etiquette: c.etiquette,
        coin: c.coin,
        chiffre: c.chiffre,
        exposant: c.exposant,
        mots: c.mots,
        photo: c.souvenir.photoUrl,
        texte: c.texte,
        libelleAction: c.libelleAction,
        onAction: switch (c.action) {
          ActionEncart.profil => () => ouvrirProfil(c.souvenir),
          _ => () => ouvrirRestaurant(c.souvenir),
        },
        onFermer: fermer,
      ),
      final EncartAstuce a => TablEncartAstuce(
        etiquette: 'Astuce',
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
  void dispose() {
    _veilleNotifications?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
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
    _veilleNotifications = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _verifierNotifications(),
    );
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
    if (service == null || _signauxCharges) return;
    _signauxCharges = true;
    final signaux = await service.signaux(souvenirs.map((s) => s.id).toList());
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
                restaurantNom: c.souvenir.restaurantNom,
                ville: c.souvenir.ville,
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
                'À table maintenant',
                style: TablCouleurs.of(context).titreFeuille,
              ),
            ),
            for (final candidat in candidats)
              TablLigneATableMaintenant(
                auteurPseudo: candidat.souvenir.auteurPseudo,
                restaurantNom: candidat.souvenir.restaurantNom,
                libelleInstants: candidat.signal.nonVus > 1
                    ? '${candidat.signal.nonVus} nouveaux Instants'
                    : candidat.signal.nonVus == 1
                    ? '1 nouvel Instant'
                    : (candidat.signal.total > 1
                          ? '${candidat.signal.total} Instants'
                          : 'vu'),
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
    // publication qui suit sa place.
    final elements = <Widget Function()>[if (entete != null) () => entete];
    var k = 0;
    for (var i = 0; i <= souvenirs.length; i++) {
      while (k < places.length && places[k] == i) {
        // Le sien, et les autres qu'on fait glisser de côté.
        final pages = encartsAGlisser(encarts, k++);
        elements.add(
          () => TablPagesGlissantes(
            key: ValueKey([for (final e in pages) e.id].join(' ')),
            pages: [for (final e in pages) _encart(e, carte)],
          ),
        );
      }
      if (i < souvenirs.length) {
        final souvenir = souvenirs[i];
        elements.add(() => _publication(souvenir));
      }
    }
    elements.add(() => const _PiedDeFeed());
    return RefreshIndicator(
      color: TablCouleurs.of(context).accent,
      edgeOffset: TablEcranVerre.haut(context),
      onRefresh: _rafraichir,
      child: ListView.builder(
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
        itemBuilder: (context, index) => elements[index](),
      ),
    );
  }

  Widget _publication(SouvenirFeed souvenir) {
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
            // Rien encore d'affiché : la roue, ou le message si la lecture
            // a échoué (l'erreur réelle est déjà dans les logs).
            return Padding(
              padding: EdgeInsets.only(top: TablEcranVerre.haut(context)),
              child: Center(
                child: erreurMoments == null
                    ? const CircularProgressIndicator()
                    : Text(
                        messageErreurGenerique,
                        style: c.corps.copyWith(color: c.texteDetail),
                      ),
              ),
            );
          }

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
              libelle: 'Ajouter des abonnements',
              pastille: (demandes.data ?? 0) > 0,
              onPresse: onAjouterAmis,
            ),
          ),
          const SizedBox(width: TablTokens.espaceS),
          TablBoutonVerre(
            icone: Icons.notifications_none_rounded,
            libelle: 'Notifications',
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
      debut: 'Bientôt ici, des',
      mots: const ['dîners', 'brunchs', 'cafés', 'apéros', 'bonnes adresses'],
      texte: 'Les moments des personnes que vous suivez arriveront ici.',
      libelleAction: repas == null
          ? 'Trouver des personnes'
          : 'Ajouter mes repas d’avant',
      onAction: repas ?? onAjouterAmis,
      bulle: invitationRepas(DateTime.now()),
      cibleCartes: 'fil-contenu',
      enDessous: repas == null
          ? suggestions
          : Column(
              children: [
                TablBoutonTexte(
                  libelle: 'Trouver des personnes',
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
          Text('Vous êtes à jour.', style: c.detail),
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
