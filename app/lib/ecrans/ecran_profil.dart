import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'actions_publications.dart';
import 'contenu_profil.dart';
import 'ecran_accueil.dart';
import 'ecran_aide.dart';
import 'ecran_abonnes.dart';
import 'ecran_choix_souvenir.dart';

/// Onglet Profil : en haut, qui on est (photo, prénom, moments, abonnés,
/// abonnements) ; dessous, son journal en grille par mois et son bilan
/// de l'année (voir [ContenuProfil]). Les réglages (profil privé,
/// déconnexion, suppression du compte) sont derrière le bouton en haut à
/// droite.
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
  });

  final AuthService authService;
  final AbonnementService abonnementService;
  final SouvenirService souvenirService;
  final Utilisateur utilisateur;

  /// `null` par défaut : construit à la demande (feuille "Qui peut
  /// voir ?") à partir de `TablBackend.client`, même principe que
  /// `EcranPrincipal.carteService` — ne jamais toucher `TablBackend`
  /// avant que ce soit nécessaire.
  final TableService? tableService;

  /// `null` par défaut : construit à l'ouverture d'« Aide et contact »,
  /// même principe que [tableService].
  final RetourService? retourService;

  /// `null` par défaut : construits à l'ouverture d'« Ajouter un
  /// souvenir », même principe que [tableService].
  final RechercheLieuService? rechercheLieuService;
  final PositionService? positionService;

  @override
  State<EcranProfil> createState() => _EcranProfilState();
}

class _EcranProfilState extends State<EcranProfil>
    with ActionsPublications<EcranProfil>, ContenuProfil<EcranProfil> {
  bool _enCours = false;

  @override
  String? get prenomProfil => null;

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
              RechercheLieuServiceSupabase(TablBackend.client),
          positionService: positionService ?? PositionServiceGeolocator(),
          photosRecentes: [
            for (final s in souvenirs ?? const <SouvenirFeed>[]) ?s.photoUrl,
          ].take(3).toList(),
        ),
      ),
    );
    if ((ajoutes ?? 0) == 0 || !mounted) return;
    recharger();
    setState(() => rubrique = RubriqueProfil.souvenirs);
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
  /// compte ceux des autres. Le nombre de moments vient de la liste.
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
  }

  // `null` tant que le réglage n'est pas chargé : l'interrupteur reste
  // masqué plutôt que d'afficher une valeur fausse.
  bool? _profilPrive;

  @override
  void initState() {
    super.initState();
    _chargerConfidentialite();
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
          backgroundColor: TablCouleurs.of(contexteDialogue).surface,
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
      widget.tableService ?? TableServiceSupabase(TablBackend.client);

  void _ouvrirAide() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranAide(
          retourService:
              widget.retourService ?? RetourServiceSupabase(TablBackend.client),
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

  /// Clair, sombre, ou comme le téléphone.
  void _choisirApparence() {
    final actuelle = TablApparence.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: TablCouleurs.of(context).surface,
      showDragHandle: true,
      builder: (contexteFeuille) {
        final c = TablCouleurs.of(contexteFeuille);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TablTokens.espaceL,
                ),
                child: Text('Apparence', style: c.titre),
              ),
              const SizedBox(height: TablTokens.espaceS),
              for (final apparence in Apparence.values)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: TablTokens.espaceL,
                  ),
                  title: Text(apparence.libelle, style: c.corps),
                  subtitle: Text(apparence.detail, style: c.legende),
                  trailing: apparence == actuelle
                      ? Icon(Icons.check_rounded, color: c.primaire)
                      : null,
                  onTap: () {
                    TablApparence.choisir(context, apparence);
                    Navigator.of(contexteFeuille).pop();
                  },
                ),
              const SizedBox(height: TablTokens.espaceS),
            ],
          ),
        );
      },
    );
  }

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

  void _ouvrirReglages() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: TablCouleurs.of(context).surface,
      showDragHandle: true,
      builder: (contexteFeuille) => StatefulBuilder(
        builder: (contexteFeuille, redessiner) {
          final c = TablCouleurs.of(contexteFeuille);
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: TablTokens.espaceL,
                  ),
                  child: Text('Réglages', style: c.titre),
                ),
                const SizedBox(height: TablTokens.espaceS),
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
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: TablTokens.espaceL,
                  ),
                  leading: Icon(Icons.contrast_rounded, color: c.primaire),
                  title: Text('Apparence', style: c.corps),
                  subtitle: Text(
                    TablApparence.of(context).libelle,
                    style: c.legende,
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: c.texteDoux,
                  ),
                  onTap: () {
                    Navigator.of(contexteFeuille).pop();
                    _choisirApparence();
                  },
                ),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: TablTokens.espaceL,
                  ),
                  leading: Icon(Icons.support_agent_rounded, color: c.primaire),
                  title: Text('Aide et contact', style: c.corps),
                  subtitle: Text(
                    'Un bug, une idée, une question',
                    style: c.legende,
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: c.texteDoux,
                  ),
                  onTap: () {
                    Navigator.of(contexteFeuille).pop();
                    _ouvrirAide();
                  },
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TablTokens.espaceL,
                    TablTokens.espaceL,
                    TablTokens.espaceL,
                    0,
                  ),
                  child: TablBouton(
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
                    style: c.legende.copyWith(color: c.erreur),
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

  void _modifierProfil() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: TablCouleurs.of(context).surface,
      showDragHandle: true,
      builder: (contexteFeuille) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Changer la photo de profil'),
              onTap: () {
                Navigator.of(contexteFeuille).pop();
                _changerPhoto();
              },
            ),
          ],
        ),
      ),
    );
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
    Navigator.of(context).pushAndRemoveUntil(
      EcranAccueil.route(
        widget.authService,
        widget.abonnementService,
        widget.souvenirService,
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    // Charte « verre » : le profil défile sur le fond de nuit.
    return Scaffold(
      backgroundColor: c.fond,
      body: TablFondNuit(
        child: FutureBuilder<List<SouvenirFeed>>(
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
            return RefreshIndicator(
              color: c.primaire,
              edgeOffset: MediaQuery.paddingOf(context).top + kToolbarHeight,
              onRefresh: () async {
                recharger();
                await _futurSouvenirs;
              },
              child: CustomScrollView(
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    expandedHeight: TablEnTeteProfil.hauteurDepliee(
                      context,
                      avecAction: false,
                    ),
                    backgroundColor: Colors.transparent,
                    surfaceTintColor: Colors.transparent,
                    elevation: 0,
                    scrolledUnderElevation: 0,
                    automaticallyImplyLeading: false,
                    actions: [
                      Padding(
                        padding: const EdgeInsets.only(
                          right: TablTokens.espaceM,
                        ),
                        child: TablBoutonVerre(
                          icone: Icons.tune_rounded,
                          libelle: 'Réglages',
                          onPresse: _ouvrirReglages,
                        ),
                      ),
                    ],
                    flexibleSpace: _EnTete(
                      utilisateur: widget.utilisateur,
                      photoUrl: _photoUrl ?? widget.utilisateur.photoUrl,
                      souvenirs: mesSouvenirs,
                      compteurs: _compteurs,
                      nombreDemandes: _nombreDemandes,
                      onModifier: _modifierProfil,
                      onAbonnes: () => _allerVersAbonnes(ongletAbonnes: true),
                      onAbonnements: () =>
                          _allerVersAbonnes(ongletAbonnes: false),
                    ),
                  ),
                  if (!termine)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(TablTokens.espaceXl),
                        child: Center(
                          child: CircularProgressIndicator(color: c.primaire),
                        ),
                      ),
                    )
                  else if (mesSouvenirs == null)
                    const SliverToBoxAdapter(
                      child: _MessageListe(texte: messageErreurGenerique),
                    )
                  else if (mesSouvenirs.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          TablTokens.espaceL - 4,
                          TablTokens.espaceL,
                          TablTokens.espaceL - 4,
                          0,
                        ),
                        child: TablInvitationSouvenirs(
                          titre: 'Votre histoire gastronomique commence ici',
                          texte:
                              'Ajoutez vos repas passés : ils se rangent à '
                              'leur date sur votre profil.',
                          libelleBouton: 'Retrouver mes souvenirs',
                          onPresse: _ajouterDesSouvenirs,
                        ),
                      ),
                    )
                  else
                    ...slivresJournalEtBilan(mesSouvenirs),
                  // La barre de navigation flotte par-dessus (voir
                  // EcranPrincipal).
                  const SliverToBoxAdapter(child: SizedBox(height: 120)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// L'en-tête de son profil, une fois les chiffres arrivés.
class _EnTete extends StatelessWidget {
  const _EnTete({
    required this.utilisateur,
    required this.photoUrl,
    required this.souvenirs,
    required this.compteurs,
    required this.nombreDemandes,
    required this.onModifier,
    required this.onAbonnes,
    required this.onAbonnements,
  });

  final Utilisateur utilisateur;
  final String? photoUrl;
  final List<SouvenirFeed>? souvenirs;
  final Future<CompteursProfil> compteurs;
  final Future<int> nombreDemandes;
  final VoidCallback onModifier;
  final VoidCallback onAbonnes;
  final VoidCallback onAbonnements;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CompteursProfil>(
      future: compteurs,
      builder: (context, chiffres) {
        if (chiffres.hasError) {
          debugPrint('EcranProfil: compteurs : ${chiffres.error}');
        }
        return FutureBuilder<int>(
          future: nombreDemandes,
          builder: (context, demandes) => TablEnTeteProfil(
            pseudo: utilisateur.pseudo,
            photoUrl: photoUrl,
            couvertureUrl: souvenirs == null
                ? null
                : photoCouverture(souvenirs!),
            onModifier: onModifier,
            compteurs: [
              CompteurProfil(
                nombre: souvenirs?.length,
                libelle: souvenirs?.length == 1 ? 'moment' : 'moments',
              ),
              CompteurProfil(
                nombre: chiffres.data?.abonnes,
                libelle: 'abonnés',
                onPresse: onAbonnes,
                pastille: (demandes.data ?? 0) > 0,
              ),
              CompteurProfil(
                nombre: chiffres.data?.abonnements,
                libelle: 'abonnements',
                onPresse: onAbonnements,
              ),
            ],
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: TablTokens.espaceM),
      child: SwitchListTile.adaptive(
        value: prive,
        onChanged: onChange,
        activeTrackColor: c.primaire,
        title: Text('Profil privé', style: c.corps),
        subtitle: Text(
          prive
              ? 'Seules les personnes que vous acceptez voient vos moments.'
              : 'Tous les utilisateurs de Tabl peuvent voir vos moments '
                    'et vous suivre.',
          style: c.legende,
        ),
      ),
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
      backgroundColor: c.surface,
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
        style: c.corps.copyWith(color: c.texteDoux),
      ),
    );
  }
}
