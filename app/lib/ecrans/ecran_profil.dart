import 'dart:async';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import '../navigation/langue_de_l_app.dart';
import 'actions_publications.dart';
import 'contenu_profil.dart';
import 'ecran_accueil.dart';
import 'ecran_aide.dart';
import 'ecran_abonnes.dart';
import 'ecran_choix_souvenir.dart';
import 'ecran_comptes_bloques.dart';
import 'ecran_import_souvenirs.dart';
import 'premiers_pas.dart';

import '../l10n/textes.dart';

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
    this.demandesImport = 0,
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

  /// Augmente à chaque « Ajouter mes repas d'avant » touché ailleurs (le
  /// Fil vide) : l'import s'ouvre d'ici, et le profil se recharge au
  /// retour.
  final int demandesImport;

  @override
  State<EcranProfil> createState() => _EcranProfilState();
}

class _EcranProfilState extends State<EcranProfil>
    with
        ActionsPublications<EcranProfil>,
        ContenuProfil<EcranProfil>,
        PremiersPasDeLEcran<EcranProfil> {
  bool _enCours = false;

  @override
  EcranGuide get ecranGuide => EcranGuide.profil;

  @override
  void couvertureLue() => essayerPremiersPas();

  @override
  void essayerPremiersPas() {
    if (mounted) _direLePalier();
    super.essayerPremiersPas();
  }

  /// Un palier franchi (un restaurant, trois, un pays de plus), dit une
  /// fois, quand on revient sur son profil : avant les bulles, jamais avec.
  void _direLePalier() {
    final s = stats;
    if (s == null || !s.paysLus) return;
    final palier = premiersPas?.palier(
      restaurants: s.nombreRestaurants,
      pays: s.pays.length,
      dire: devant && premiersPas?.visite == null,
    );
    if (palier == null) return;
    _finPalier?.cancel();
    // Le message, puis le temps qu'il reparte.
    _finPalier = Timer(dureeMessage(palier) + TablTokens.duree, () {
      _finPalier = null;
      essayerPremiersPas();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) afficherMessage(context, palier);
    });
  }

  /// Un palier est en train d'être dit : les bulles attendent.
  Timer? _finPalier;

  /// Un ajout de souvenirs est ouvert, ou ses souvenirs pas encore relus :
  /// on ne sait plus ce que contient le profil, les bulles attendent.
  bool _ajoutEnCours = false;

  /// Les abonnements comptés ; `null` : pas encore (ou pas pu).
  int? _abonnements;
  bool _compteursLus = false;

  @override
  SituationGuide? get situationGuide {
    final moments = souvenirs;
    // Les premiers pas attendent les moments et les chiffres.
    if (moments == null || !_compteursLus) return null;
    if (_ajoutEnCours || _finPalier != null) return null;
    return SituationGuide(
      moments: moments.length,
      souvenirs: moments.where((m) => m.estSouvenir).length,
      abonnements: _abonnements,
      profilPrive: _profilPrive,
    );
  }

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
  VoidCallback? get onPublierMoment => widget.onPublier;

  /// Le menu « Comment retrouver vos souvenirs ? » ; au retour d'un
  /// souvenir ajouté, ses souvenirs se rechargent et s'affichent.
  Future<void> _ajouterDesSouvenirs() => _ajouter(
    () => EcranChoixSouvenir(
      souvenirService: widget.souvenirService,
      abonnementService: widget.abonnementService,
      tableService: _tableService,
      rechercheLieuService:
          rechercheLieuService ?? FournisseurServices.of(context).rechercheLieu,
      positionService:
          positionService ?? FournisseurServices.of(context).position,
      photosRecentes: [
        for (final s in souvenirs ?? const <SouvenirFeed>[]) ?s.photoUrl,
      ].take(3).toList(),
    ),
    message: true,
  );

  /// « + Ajouter ma première adresse », sur la couverture vide, et
  /// « Ajouter mes repas d'avant », dans le Fil vide : l'import de
  /// plusieurs repas, sans le menu. Son bilan dit déjà ce qui est ajouté.
  Future<void> _importerDesRepas() => _ajouter(
    () => EcranImportSouvenirs(
      souvenirService: widget.souvenirService,
      abonnementService: widget.abonnementService,
      tableService: _tableService,
      rechercheLieuService:
          rechercheLieuService ?? FournisseurServices.of(context).rechercheLieu,
      positionService:
          positionService ?? FournisseurServices.of(context).position,
    ),
  );

  /// Ouvre [ecran] ; au retour de souvenirs ajoutés, ils se rechargent et
  /// s'affichent, la couverture en avant pour la voir remplie.
  Future<void> _ajouter(Widget Function() ecran, {bool message = false}) async {
    _ajoutEnCours = true;
    final ajoutes = await Navigator.of(
      context,
    ).push<int>(MaterialPageRoute(builder: (_) => ecran()));
    if (!mounted) return;
    if ((ajoutes ?? 0) == 0) {
      _ajoutEnCours = false;
      essayerPremiersPas();
      return;
    }
    final relu = (_rafraichir(), _contenu).wait;
    setState(() => onglet = OngletProfil.souvenirs);
    if (defilementProfil.hasClients) {
      unawaited(
        defilementProfil.animateTo(
          0,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOutCubic,
        ),
      );
    }
    if (message) {
      afficherMessage(
        context,
        ajoutes == 1
            ? tr.souvenirAjouteVariante
            : tr.ajoutesSouvenirsAjoutes(ajoutes ?? 0),
      );
    }
    try {
      await relu;
    } finally {
      _ajoutEnCours = false;
      essayerPremiersPas();
    }
  }

  @override
  void didUpdateWidget(EcranProfil ancien) {
    super.didUpdateWidget(ancien);
    if (widget.demandesImport != ancien.demandesImport) _importerApresLImage();
  }

  /// On n'ouvre pas une page pendant que l'écran se construit.
  void _importerApresLImage() {
    _ajoutEnCours = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_importerDesRepas());
    });
  }

  /// Remplace la photo de l'utilisateur dès qu'il en a choisi une
  /// nouvelle, sans attendre une reconnexion.
  String? _photoUrl;

  late Future<CompteursProfil> _compteurs = _chargerCompteurs();

  /// Trois nombres comptés par la base, en un aller-retour : les listes
  /// elles-mêmes (et les profils de chacun) ne se lisent qu'à l'ouverture
  /// des abonnés.
  Future<CompteursProfil> _chargerCompteurs() async {
    try {
      final compteurs = await widget.abonnementService.compteurs(
        widget.utilisateur.id,
      );
      _abonnements = compteurs.abonnements;
      return compteurs;
    } finally {
      _compteursLus = true;
      essayerPremiersPas();
    }
  }

  @override
  AbonnementService get abonnementService => widget.abonnementService;

  // Même principe que le Feed : chargé une fois (l'écran vit dans
  // les onglets de EcranPrincipal), rechargé seulement sur demande
  // (tirer vers le bas, retour des commentaires ou du partage), sans
  // jamais vider la grille affichée.
  Future<bool> _chargerSouvenirs() async {
    final change = await chargerMoments(
      () => widget.souvenirService.souvenirsDe(widget.utilisateur.id),
      vue: VueMoments.de(widget.utilisateur.id),
    );
    essayerPremiersPas();
    return change;
  }

  @override
  SouvenirService get souvenirService => widget.souvenirService;

  Future<void> _rafraichir() {
    setState(() {
      _compteurs = _chargerCompteurs();
    });
    _contenu = chargerContenuProfil();
    return _chargerSouvenirs();
  }

  /// La dernière lecture de la couverture.
  late Future<void> _contenu;

  @override
  void recharger() => _rafraichir();

  // `null` tant que le réglage n'est pas chargé : l'interrupteur reste
  // masqué plutôt que d'afficher une valeur fausse.
  bool? _profilPrive;

  @override
  void initState() {
    super.initState();
    _chargerSouvenirs();
    _chargerConfidentialite();
    _contenu = chargerContenuProfil();
    // Demandé avant que le profil n'existe (son onglet jamais ouvert).
    if (widget.demandesImport > 0) _importerApresLImage();
  }

  @override
  void dispose() {
    _finPalier?.cancel();
    super.dispose();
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
      final confirme = await demanderConfirmation(
        context,
        titre: tr.rendreVotreProfilPublic,
        texte: tr.tousLesUtilisateursDeTabl,
        action: tr.rendrePublic,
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
      afficherErreur(context);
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
  // quoi un changement d'onglet dans EcranPrincipal ou toute autre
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
          libelle: tr.personnaliserMaCouverture,
        ),
        OptionFeuilleMenu(
          valeur: _ouvrirReglages,
          icone: Icons.settings_outlined,
          libelle: tr.reglages,
        ),
      ],
    );
    if (choix != null && mounted) choix();
  }

  void _ouvrirReglages() {
    showModalBottomSheet<void>(
      context: context,
      // Aussi haute que son contenu (la hauteur par défaut, 9/16 de
      // l'écran, coupait « Supprimer mon compte ») ; elle défile si le
      // texte du téléphone est très grand.
      isScrollControlled: true,
      builder: (contexteFeuille) => StatefulBuilder(
        builder: (contexteFeuille, redessiner) {
          final c = TablCouleurs.of(contexteFeuille);
          return SafeArea(
            child: SingleChildScrollView(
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
                    child: Text(tr.reglages, style: c.titreEcran),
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
                    libelle: tr.apparence,
                    detail: TablApparence.of(context).libelle,
                    fin: Icon(
                      Icons.chevron_right_rounded,
                      color: c.texteDetail,
                    ),
                    onPresse: () {
                      Navigator.of(contexteFeuille).pop();
                      _choisirApparence();
                    },
                  ),
                  TablLigneFeuille(
                    icone: Icons.translate_rounded,
                    libelle: tr.langue,
                    detail: switch (TablLangue.of(context)) {
                      null => tr.automatique,
                      final langue => nomDeLangue(langue),
                    },
                    fin: Icon(
                      Icons.chevron_right_rounded,
                      color: c.texteDetail,
                    ),
                    onPresse: () {
                      Navigator.of(contexteFeuille).pop();
                      _choisirLangue();
                    },
                  ),
                  TablLigneFeuille(
                    icone: Icons.block_rounded,
                    libelle: tr.comptesBloques,
                    fin: Icon(
                      Icons.chevron_right_rounded,
                      color: c.texteDetail,
                    ),
                    onPresse: () {
                      Navigator.of(contexteFeuille).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => EcranComptesBloques(
                            abonnementService: widget.abonnementService,
                            souvenirService: widget.souvenirService,
                          ),
                        ),
                      );
                    },
                  ),
                  TablLigneFeuille(
                    icone: Icons.support_agent_rounded,
                    libelle: tr.aideEtContact,
                    detail: tr.unBugUneIdeeUne,
                    fin: Icon(
                      Icons.chevron_right_rounded,
                      color: c.texteDetail,
                    ),
                    onPresse: () {
                      Navigator.of(contexteFeuille).pop();
                      _ouvrirAide();
                    },
                  ),
                  TablLigneFeuille(
                    icone: Icons.lightbulb_outline_rounded,
                    libelle: tr.revoirLesExplications,
                    onPresse: () {
                      Navigator.of(contexteFeuille).pop();
                      // Chaque écran se réexplique à sa prochaine ouverture ;
                      // celui-ci tout de suite.
                      FournisseurServices.of(
                        context,
                      ).premiersPas.reinitialiser();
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
                      libelle: tr.seDeconnecter,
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
                      tr.supprimerMonCompte,
                      style: c.detail.copyWith(color: c.erreur),
                    ),
                  ),
                  const SizedBox(height: TablTokens.espaceS),
                ],
              ),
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
      titre: tr.apparence,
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

  /// Comme le téléphone, ou une des langues de Tabl : l'app repart alors
  /// de son premier écran, dans cette langue ([SelonLaLangue]).
  Future<void> _choisirLangue() async {
    final actuelle = TablLangue.of(context);
    final choix = await TablFeuilleMenu.ouvrir<({Locale? langue})>(
      context,
      titre: tr.langue,
      options: [
        OptionFeuilleMenu(
          valeur: (langue: null),
          icone: Icons.smartphone_rounded,
          libelle: tr.automatique,
          detail: tr.commeVotreTelephone,
          choisie: actuelle == null,
        ),
        for (final langue in languesDeTabl)
          OptionFeuilleMenu(
            valeur: (langue: langue),
            emoji: langue.languageCode.toUpperCase(),
            libelle: nomDeLangue(langue),
            choisie: langue == actuelle,
          ),
      ],
    );
    if (choix != null && mounted) TablLangue.choisir(context, choix.langue);
  }

  Future<void> _modifierProfil() async {
    final choix = await TablFeuilleMenu.ouvrir<VoidCallback>(
      context,
      options: [
        OptionFeuilleMenu(
          valeur: _changerPhoto,
          icone: Icons.photo_camera_outlined,
          libelle: tr.changerLaPhotoDeProfil,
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
      afficherMessage(context, tr.photoDeProfilMiseA);
    } catch (e) {
      debugPrint('EcranProfil: photo : $e');
      if (!mounted) return;
      afficherErreur(context);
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
      afficherErreur(context);
      setState(() => _enCours = false);
    }
  }

  /// Après confirmation : c'est définitif. La fenêtre reste ouverte le
  /// temps de la suppression, puis on revient à l'accueil.
  Future<void> _supprimerCompte() async {
    final supprime = await ouvrirDialogue<bool>(
      context,
      fermable: false,
      builder: (_) => _ConfirmationSuppressionCompte(
        supprimer: widget.authService.supprimerCompte,
      ),
    );
    if (supprime == null || !mounted) return;
    if (!supprime) {
      afficherErreur(context);
      return;
    }
    // Le message suit sur l'accueil : il appartient à l'app, pas à cet
    // écran.
    afficherMessage(context, tr.votreCompteAEteSupprime);
    _revenirALAccueil();
  }

  /// Après la déconnexion ou la suppression du compte : les photos
  /// gardées sur le téléphone partent aussi (les listes, elles, sont
  /// effacées par le service des souvenirs).
  void _revenirALAccueil() {
    unawaited(ImageEnCache.toutEffacer());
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
      body: Builder(
        builder: (context) {
          final mesSouvenirs = souvenirs;
          final termine = mesSouvenirs != null || erreurMoments != null;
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
            onRefresh: _rafraichir,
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
                    couverture: TablCible(
                      id: 'couverture',
                      rayon: 0,
                      marge: 0,
                      child: couverture(
                        context,
                        invitation: (
                          libelle: tr.ajouterMaPremiereAdresse,
                          onPresse: _importerDesRepas,
                        ),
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
                    onAjouterSouvenir: _ajouterDesSouvenirs,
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
                  SliverToBoxAdapter(
                    child: _MessageListe(texte: messageErreurGenerique),
                  )
                else
                  ...slivresOnglets(mesSouvenirs),
                // La barre de navigation flotte par-dessus (voir
                // EcranPrincipal) : tout en bas, les dernières photos
                // s'arrêtent juste contre elle, sans bande de papier
                // (2026-12-07 ; 120 points laissaient un vide).
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: TablBarreNavigation.hauteurOccupee(context),
                  ),
                ),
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
    required this.onAjouterSouvenir,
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
  final VoidCallback onAjouterSouvenir;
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
              libelle: tr.abonnesMinuscule,
              onPresse: onAbonnes,
              pastille: (demandes.data ?? 0) > 0,
            ),
            abonnements: CompteurProfil(
              nombre: nombres.data?.abonnements,
              libelle: tr.abonnements,
              onPresse: onAbonnements,
            ),
            chiffres: chiffres,
            coin: TablCible(
              id: 'ajouter-souvenir',
              rayon: TablPiluleAjoutSouvenir.hauteur / 2,
              marge: 4,
              child: TablPiluleAjoutSouvenir(
                libelle: tr.souvenir,
                semantique: tr.ajouterUnSouvenir,
                onPresse: onAjouterSouvenir,
              ),
            ),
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
      libelle: tr.profilPrive,
      detail: prive
          ? tr.seulesLesPersonnesQueVous
          : tr.tousLesUtilisateursDeTablPeuvent,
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
    return TablDialogue(
      titre: tr.supprimerVotreCompte,
      texte: tr.vosSouvenirsVosMomentsEt,
      enCours: _enCours,
      actions: [
        (
          libelle: tr.supprimer,
          onPresse: _supprimer,
          style: StyleAction.destructive,
        ),
        (
          libelle: tr.annulerCancel,
          onPresse: () => Navigator.of(context).pop(),
          style: StyleAction.refus,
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
