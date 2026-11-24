import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import 'actions_publications.dart';
import 'contenu_profil.dart';
import 'ecran_accueil.dart';
import 'ecran_aide.dart';
import 'ecran_abonnes.dart';
import 'ecran_choix_souvenir.dart';

/// Onglet Profil : en haut, la couverture (ses chiffres, dans le style
/// qu'on choisit) et qui on est ; dessous, ses Souvenirs, ses Restaurants
/// et ses Listes (voir [ContenuProfil]). « Ma carte » ouvre la
/// Constellation ; le « ⋯ » mène à la couverture et aux réglages (profil
/// privé, déconnexion, suppression du compte).
class EcranProfil extends StatefulWidget {
  const EcranProfil({
    super.key,
    required this.authService,
    required this.abonnementService,
    required this.souvenirService,
    required this.utilisateur,
    this.tableService,
    this.retourService,
    this.rechercheLieuService,
    this.positionService,
    this.listeService,
    this.onMaCarte,
    this.onPublier,
  });

  final AuthService authService;
  final AbonnementService abonnementService;
  final SouvenirService souvenirService;
  final Utilisateur utilisateur;

  /// `null` par défaut : celui des services de l'app
  /// ([FournisseurServices]), lu au moment de s'en servir (feuille « Qui
  /// peut voir ? »).
  final TableService? tableService;

  /// `null` par défaut : lu à l'ouverture d'« Aide et contact », même
  /// principe que [tableService].
  final RetourService? retourService;

  /// `null` par défaut : lus à l'ouverture d'« Ajouter un souvenir »,
  /// même principe que [tableService].
  final RechercheLieuService? rechercheLieuService;
  final PositionService? positionService;

  /// `null` par défaut : celui des services de l'app.
  final ListeService? listeService;

  /// « Ma carte », sur la couverture : la Constellation de l'Explorer ;
  /// `null` : pas de bouton.
  final VoidCallback? onMaCarte;

  /// « Publier un moment », sur un profil encore vide : le « + » de la
  /// barre ; `null` : pas de bouton.
  final VoidCallback? onPublier;

  @override
  State<EcranProfil> createState() => _EcranProfilState();
}

class _EcranProfilState extends State<EcranProfil>
    with ActionsPublications<EcranProfil>, ContenuProfil<EcranProfil> {
  bool _enCours = false;

  @override
  String? get prenomProfil => null;

  @override
  String get idProfil => widget.utilisateur.id;

  @override
  double get reserveDroiteCouverture =>
      14 +
      (widget.onMaCarte == null
          ? TablEnTeteProfil.hauteurBoutons + 8
          : TablBoutonsCouverture.largeur) +
      12;

  @override
  bool get profilPrive => _profilPrive ?? false;

  @override
  ListeService? get listeServiceFourni => widget.listeService;

  @override
  void Function(SouvenirFeed)? get optionsMoment => optionsPublication;

  @override
  TableService? get tableService => widget.tableService;

  @override
  RechercheLieuService? get rechercheLieuService => widget.rechercheLieuService;

  @override
  PositionService? get positionService => widget.positionService;

  @override
  VoidCallback get onAjouterSouvenir => _ajouterDesSouvenirs;

  @override
  VoidCallback? get onPublierMoment => widget.onPublier;

  /// Le menu « Comment retrouver vos souvenirs ? » ; au retour d'un
  /// souvenir ajouté, ses souvenirs se rechargent et s'affichent.
  Future<void> _ajouterDesSouvenirs() async {
    final ajoutes = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) => EcranChoixSouvenir(
          souvenirService: widget.souvenirService,
          abonnementService: widget.abonnementService,
          tableService: _tableService,
          rechercheLieuService:
              rechercheLieuService ??
              FournisseurServices.of(context).rechercheLieu,
          positionService:
              positionService ?? FournisseurServices.of(context).position,
          photosRecentes: [
            for (final s in souvenirs ?? const <SouvenirFeed>[]) ?s.photoUrl,
          ].take(3).toList(),
        ),
      ),
    );
    if ((ajoutes ?? 0) == 0 || !mounted) return;
    recharger();
    setState(() => onglet = OngletProfil.souvenirs);
    afficherMessage(
      context,
      ajoutes == 1 ? 'Souvenir ajouté.' : '$ajoutes souvenirs ajoutés.',
    );
  }

  /// Remplace la photo de l'utilisateur dès qu'il en a choisi une
  /// nouvelle, sans attendre une reconnexion.
  String? _photoUrl;

  late Future<CompteursProfil> _compteurs = _chargerCompteurs();

  /// Ses propres abonnés et abonnements se lisent directement (la base
  /// laisse chacun voir ses relations) : pas besoin de la fonction qui
  /// compte ceux des autres.
  Future<CompteursProfil> _chargerCompteurs() async {
    final (:abonnes, :abonnements) = await widget.abonnementService
        .abonnesEtAbonnements();
    return (
      moments: 0,
      abonnes: abonnes.length,
      abonnements: abonnements.length,
    );
  }

  @override
  AbonnementService get abonnementService => widget.abonnementService;

  // Même principe que le Feed : chargé une fois (l'écran vit dans
  // l'IndexedStack de EcranPrincipal), rechargé seulement sur demande
  // (tirer vers le bas, retour des commentaires ou du partage).
  late Future<List<SouvenirFeed>> _futurSouvenirs = _chargerSouvenirs();

  Future<List<SouvenirFeed>> _chargerSouvenirs() =>
      widget.souvenirService.souvenirsDe(widget.utilisateur.id);

  @override
  SouvenirService get souvenirService => widget.souvenirService;

  @override
  void recharger() {
    setState(() {
      _futurSouvenirs = _chargerSouvenirs();
      _compteurs = _chargerCompteurs();
      souvenirs = null;
    });
    chargerContenuProfil();
  }

  // `null` tant que le réglage n'est pas chargé : l'interrupteur reste
  // masqué plutôt que d'afficher une valeur fausse.
  bool? _profilPrive;

  @override
  void initState() {
    super.initState();
    _chargerConfidentialite();
    chargerContenuProfil();
  }

  Future<void> _chargerConfidentialite() async {
    try {
      final prive = await widget.abonnementService.monProfilEstPrive();
      if (mounted) setState(() => _profilPrive = prive);
    } catch (e) {
      debugPrint('EcranProfil: confidentialité : $e');
    }
  }

  /// [rafraichir] : redessine la feuille des réglages, qui ne suit pas
  /// les `setState` de l'écran.
  Future<void> _basculerProfilPrive(
    bool prive, {
    VoidCallback? rafraichir,
  }) async {
    if (!prive) {
      final confirme = await showDialog<bool>(
        context: context,
        builder: (contexteDialogue) => AlertDialog(
          title: const Text('Rendre votre profil public ?'),
          content: const Text(
            'Tous les utilisateurs de Tabl pourront voir vos moments '
            'partagés avec "Tout le monde" et vous suivre sans demande. '
            'Les demandes en attente seront acceptées.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(contexteDialogue).pop(false),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () => Navigator.of(contexteDialogue).pop(true),
              child: const Text('Rendre public'),
            ),
          ],
        ),
      );
      if (confirme != true || !mounted) return;
    }
    final avant = _profilPrive;
    setState(() => _profilPrive = prive);
    rafraichir?.call();
    try {
      await widget.abonnementService.definirProfilPrive(prive);
      if (!mounted) return;
      setState(() {
        _nombreDemandes = widget.abonnementService.nombreDemandesEnAttente();
        _compteurs = _chargerCompteurs();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _profilPrive = avant);
      rafraichir?.call();
      afficherMessage(context, messageErreurGenerique);
    }
  }

  TableService get _tableService =>
      widget.tableService ?? FournisseurServices.of(context).tables;

  void _ouvrirAide() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranAide(
          retourService:
              widget.retourService ?? FournisseurServices.of(context).retour,
        ),
      ),
    );
  }

  // Recalculé seulement à la création de l'état et au retour de l'écran
  // Cercle (voir _allerVersAbonnes) — jamais à chaque reconstruction, sans
  // quoi un changement d'onglet dans l'IndexedStack parent ou toute autre
  // reconstruction sans rapport relancerait la requête et ferait
  // clignoter le badge à 0 le temps qu'elle reparte.
  late Future<int> _nombreDemandes = widget.abonnementService
      .nombreDemandesEnAttente();

  Future<void> _allerVersAbonnes({required bool ongletAbonnes}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranAbonnes(
          abonnementService: widget.abonnementService,
          souvenirService: widget.souvenirService,
          ongletAbonnes: ongletAbonnes,
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      _nombreDemandes = widget.abonnementService.nombreDemandesEnAttente();
      _compteurs = _chargerCompteurs();
    });
  }

  /// Le « ⋯ » de la couverture : son menu s'ouvre juste dessous.
  Future<void> _ouvrirMenu(Rect ancre) async {
    final choix = await ouvrirMenuAncre<VoidCallback>(
      context,
      ancre: ancre,
      options: [
        OptionFeuilleMenu(
          valeur: personnaliserCouverture,
          icone: Icons.edit_outlined,
          libelle: 'Personnaliser ma couverture',
        ),
        OptionFeuilleMenu(
          valeur: _ouvrirReglages,
          icone: Icons.settings_outlined,
          libelle: 'Réglages',
        ),
      ],
    );
    if (choix != null && mounted) choix();
  }

  void _ouvrirReglages() {
    showModalBottomSheet<void>(
      context: context,
      builder: (contexteFeuille) => StatefulBuilder(
        builder: (contexteFeuille, redessiner) {
          final c = TablCouleurs.of(contexteFeuille);
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: TablTokens.espaceS),
                  child: TablPoigneeFeuille(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TablTokens.margeFeuille,
                    TablTokens.espaceS,
                    TablTokens.margeFeuille,
                    TablTokens.espaceS,
                  ),
                  child: Text('Réglages', style: c.titreEcran),
                ),
                if (_profilPrive != null)
                  _InterrupteurProfilPrive(
                    prive: _profilPrive!,
                    onChange: (prive) => _basculerProfilPrive(
                      prive,
                      rafraichir: () {
                        if (contexteFeuille.mounted) redessiner(() {});
                      },
                    ),
                  ),
                TablLigneFeuille(
                  icone: Icons.contrast_rounded,
                  libelle: 'Apparence',
                  detail: TablApparence.of(context).libelle,
                  fin: Icon(Icons.chevron_right_rounded, color: c.texteDetail),
                  onPresse: () {
                    Navigator.of(contexteFeuille).pop();
                    _choisirApparence();
                  },
                ),
                TablLigneFeuille(
                  icone: Icons.support_agent_rounded,
                  libelle: 'Aide et contact',
                  detail: 'Un bug, une idée, une question',
                  fin: Icon(Icons.chevron_right_rounded, color: c.texteDetail),
                  onPresse: () {
                    Navigator.of(contexteFeuille).pop();
                    _ouvrirAide();
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TablTokens.margeFeuille,
                    TablTokens.espaceL,
                    TablTokens.margeFeuille,
                    0,
                  ),
                  // Se déconnecter n'est pas l'action qu'on vient faire
                  // ici : un bouton plein, pas l'accent.
                  child: TablBouton(
                    secondaire: true,
                    libelle: 'Se déconnecter',
                    enCours: _enCours,
                    onPresse: () {
                      Navigator.of(contexteFeuille).pop();
                      _seDeconnecter();
                    },
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(contexteFeuille).pop();
                    _supprimerCompte();
                  },
                  child: Text(
                    'Supprimer mon compte',
                    style: c.detail.copyWith(color: c.erreur),
                  ),
                ),
                const SizedBox(height: TablTokens.espaceS),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Clair (le papier), sombre (la nuit), ou comme le téléphone.
  Future<void> _choisirApparence() async {
    final actuelle = TablApparence.of(context);
    final choix = await TablFeuilleMenu.ouvrir<Apparence>(
      context,
      titre: 'Apparence',
      options: [
        for (final apparence in Apparence.values)
          OptionFeuilleMenu(
            valeur: apparence,
            icone: switch (apparence) {
              Apparence.automatique => Icons.brightness_auto_outlined,
              Apparence.clair => Icons.light_mode_outlined,
              Apparence.sombre => Icons.dark_mode_outlined,
            },
            libelle: apparence.libelle,
            detail: apparence.detail,
            choisie: apparence == actuelle,
          ),
      ],
    );
    if (choix != null && mounted) TablApparence.choisir(context, choix);
  }

  Future<void> _modifierProfil() async {
    final choix = await TablFeuilleMenu.ouvrir<VoidCallback>(
      context,
      options: [
        OptionFeuilleMenu(
          valeur: _changerPhoto,
          icone: Icons.photo_camera_outlined,
          libelle: 'Changer la photo de profil',
        ),
      ],
    );
    if (choix != null && mounted) choix();
  }

  Future<void> _changerPhoto() async {
    // Petite et légère : une photo de profil s'affiche au plus en 96 px.
    final fichier = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 600,
      maxHeight: 600,
      imageQuality: 85,
    );
    if (fichier == null || !mounted) return;
    try {
      final url = await widget.abonnementService.definirPhotoProfil(
        await fichier.readAsBytes(),
      );
      if (!mounted) return;
      setState(() => _photoUrl = url);
      afficherMessage(context, 'Photo de profil mise à jour.');
    } catch (e) {
      debugPrint('EcranProfil: photo : $e');
      if (!mounted) return;
      afficherMessage(context, messageErreurGenerique);
    }
  }

  Future<void> _seDeconnecter() async {
    setState(() => _enCours = true);
    try {
      await widget.authService.deconnexion();
      if (!mounted) return;
      _revenirALAccueil();
    } catch (_) {
      if (!mounted) return;
      afficherMessage(context, messageErreurGenerique);
      setState(() => _enCours = false);
    }
  }

  /// Après confirmation : c'est définitif. La fenêtre reste ouverte le
  /// temps de la suppression, puis on revient à l'accueil.
  Future<void> _supprimerCompte() async {
    final supprime = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ConfirmationSuppressionCompte(
        supprimer: widget.authService.supprimerCompte,
      ),
    );
    if (supprime == null || !mounted) return;
    if (!supprime) {
      afficherMessage(context, messageErreurGenerique);
      return;
    }
    // Le message suit sur l'accueil : il appartient à l'app, pas à cet
    // écran.
    afficherMessage(context, 'Votre compte a été supprimé.');
    _revenirALAccueil();
  }

  void _revenirALAccueil() {
    Navigator.of(
      context,
    ).pushAndRemoveUntil(EcranAccueil.route(), (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final onMaCarte = widget.onMaCarte;
    return Scaffold(
      backgroundColor: c.fond,
      body: FutureBuilder<List<SouvenirFeed>>(
        future: _futurSouvenirs,
        builder: (context, snapshot) {
          final termine = snapshot.connectionState == ConnectionState.done;
          if (termine && snapshot.hasError) {
            debugPrint(
              'EcranProfil: ${snapshot.error}\n${snapshot.stackTrace}',
            );
          }
          final mesSouvenirs = termine && !snapshot.hasError
              ? (souvenirs ??= snapshot.data!)
              : null;
          final hauteur = hauteurCouverture(context);
          // Son profil encore vide : une bulle montre le « + » de la barre.
          final bulle =
              mesSouvenirs != null &&
                  mesSouvenirs.isEmpty &&
                  widget.onPublier != null
              ? invitationPremierMoment(DateTime.now())
              : null;
          final page = RefreshIndicator(
            color: c.accent,
            edgeOffset: MediaQuery.paddingOf(context).top + kToolbarHeight,
            onRefresh: () async {
              recharger();
              await _futurSouvenirs;
            },
            child: CustomScrollView(
              controller: defilementProfil,
              slivers: [
                SliverAppBar(
                  pinned: true,
                  expandedHeight: TablEnTeteProfil.hauteurDepliee(
                    context,
                    hauteurCouverture: hauteur,
                    avecAction: false,
                  ),
                  backgroundColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  automaticallyImplyLeading: false,
                  flexibleSpace: _EnTete(
                    utilisateur: widget.utilisateur,
                    photoUrl: _photoUrl ?? widget.utilisateur.photoUrl,
                    couverture: couverture(
                      context,
                      invitation: (
                        libelle: '+ Ajouter ma première adresse',
                        onPresse: _ajouterDesSouvenirs,
                      ),
                    ),
                    hauteurCouverture: hauteur,
                    couvertureSombre: couvertureSombre,
                    chiffres: chiffresProfil(),
                    compteurs: _compteurs,
                    nombreDemandes: _nombreDemandes,
                    onModifier: _modifierProfil,
                    onAbonnes: () => _allerVersAbonnes(ongletAbonnes: true),
                    onAbonnements: () =>
                        _allerVersAbonnes(ongletAbonnes: false),
                    boutons: (surCouverture) => TablBoutonsCouverture(
                      palette: surCouverture ? paletteCouverture : null,
                      onMaCarte: onMaCarte,
                      onPlus: _ouvrirMenu,
                    ),
                  ),
                ),
                if (!termine)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(TablTokens.espaceXl),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  )
                else if (mesSouvenirs == null)
                  const SliverToBoxAdapter(
                    child: _MessageListe(texte: messageErreurGenerique),
                  )
                else
                  ...slivresOnglets(mesSouvenirs),
                // La barre de navigation flotte par-dessus (voir
                // EcranPrincipal).
                const SliverToBoxAdapter(child: SizedBox(height: 120)),
              ],
            ),
          );
          final avecAlbum = pageAvecAlbum(context, page);
          if (bulle == null) return avecAlbum;
          return Stack(
            children: [
              avecAlbum,
              Positioned(
                left: 0,
                right: 0,
                bottom: TablBarreNavigation.hauteurOccupee(context) + 4,
                child: Center(child: TablBulleVersPlus(texte: bulle)),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// L'en-tête de son profil, une fois les chiffres arrivés.
class _EnTete extends StatelessWidget {
  const _EnTete({
    required this.utilisateur,
    required this.photoUrl,
    required this.couverture,
    required this.hauteurCouverture,
    required this.couvertureSombre,
    required this.chiffres,
    required this.compteurs,
    required this.nombreDemandes,
    required this.onModifier,
    required this.onAbonnes,
    required this.onAbonnements,
    required this.boutons,
  });

  final Utilisateur utilisateur;
  final String? photoUrl;
  final Widget couverture;
  final double hauteurCouverture;
  final bool couvertureSombre;
  final List<CompteurProfil> chiffres;
  final Future<CompteursProfil> compteurs;
  final Future<int> nombreDemandes;
  final VoidCallback onModifier;
  final VoidCallback onAbonnes;
  final VoidCallback onAbonnements;
  final Widget Function(bool surCouverture) boutons;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CompteursProfil>(
      future: compteurs,
      builder: (context, nombres) {
        if (nombres.hasError) {
          debugPrint('EcranProfil: compteurs : ${nombres.error}');
        }
        return FutureBuilder<int>(
          future: nombreDemandes,
          builder: (context, demandes) => TablEnTeteProfil(
            pseudo: utilisateur.pseudo,
            photoUrl: photoUrl,
            couverture: couverture,
            hauteurCouverture: hauteurCouverture,
            couvertureSombre: couvertureSombre,
            onModifier: onModifier,
            abonnes: CompteurProfil(
              nombre: nombres.data?.abonnes,
              libelle: 'abonnés',
              onPresse: onAbonnes,
              pastille: (demandes.data ?? 0) > 0,
            ),
            abonnements: CompteurProfil(
              nombre: nombres.data?.abonnements,
              libelle: 'abonnements',
              onPresse: onAbonnements,
            ),
            chiffres: chiffres,
            boutons: boutons,
          ),
        );
      },
    );
  }
}

class _InterrupteurProfilPrive extends StatelessWidget {
  const _InterrupteurProfilPrive({required this.prive, required this.onChange});

  final bool prive;
  final ValueChanged<bool> onChange;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return TablLigneFeuille(
      icone: prive ? Icons.lock_outline_rounded : Icons.public_rounded,
      libelle: 'Profil privé',
      detail: prive
          ? 'Seules les personnes que vous acceptez voient vos moments.'
          : 'Tous les utilisateurs de Tabl peuvent voir vos moments '
                'et vous suivre.',
      fin: Switch.adaptive(
        value: prive,
        onChanged: onChange,
        activeTrackColor: c.accent,
      ),
      onPresse: () => onChange(!prive),
    );
  }
}

/// « Supprimer votre compte ? » : se ferme sur `true` une fois le compte
/// supprimé, `false` si la suppression a échoué, `null` si on annule.
class _ConfirmationSuppressionCompte extends StatefulWidget {
  const _ConfirmationSuppressionCompte({required this.supprimer});

  final Future<void> Function() supprimer;

  @override
  State<_ConfirmationSuppressionCompte> createState() =>
      _ConfirmationSuppressionCompteState();
}

class _ConfirmationSuppressionCompteState
    extends State<_ConfirmationSuppressionCompte> {
  bool _enCours = false;

  Future<void> _supprimer() async {
    setState(() => _enCours = true);
    var supprime = true;
    try {
      await widget.supprimer();
    } catch (e) {
      debugPrint('EcranProfil: suppression du compte : $e');
      supprime = false;
    }
    if (mounted) Navigator.of(context).pop(supprime);
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return AlertDialog(
      backgroundColor: c.plein,
      title: const Text('Supprimer votre compte ?'),
      content: const Text(
        'Vos souvenirs, vos moments et leurs photos, vos abonnés, vos '
        'abonnements, vos commentaires et vos réactions disparaîtront '
        'avec lui. C\'est définitif.',
      ),
      actions: _enCours
          ? [
              Padding(
                padding: const EdgeInsets.all(TablTokens.espaceS),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: c.erreur,
                  ),
                ),
              ),
            ]
          : [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Annuler'),
              ),
              TextButton(
                onPressed: _supprimer,
                child: Text('Supprimer', style: TextStyle(color: c.erreur)),
              ),
            ],
    );
  }
}

class _MessageListe extends StatelessWidget {
  const _MessageListe({required this.texte});

  final String texte;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.all(TablTokens.espaceXl),
      child: Text(
        texte,
        textAlign: TextAlign.center,
        style: c.corps.copyWith(color: c.texteDetail),
      ),
    );
  }
}
