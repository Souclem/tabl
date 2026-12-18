import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import 'actions_publications.dart';
import 'contenu_profil.dart';
import 'ecran_carte.dart';
import 'moderation.dart';
import 'sans_reseau.dart';

import '../l10n/textes.dart';

/// Le profil d'une autre personne, présenté comme le sien : sa
/// couverture (dans le style qu'elle a choisi), qui elle est (abonnés,
/// abonnements, restaurants, expériences, « Suivre »), « Toi & elle » si
/// on a déjà partagé des tables, puis ses Souvenirs, ses Restaurants et
/// ses Listes publiques (voir [ContenuProfil]).
///
/// Comme Instagram : un profil privé que je ne suis pas ne montre que
/// l'en-tête et "Suivre" ; ses publications restent cachées. Pour le
/// reste, la base ne renvoie que les publications que j'ai le droit de
/// voir (RLS, réglage "Qui peut voir ?" de chacune).
class EcranProfilAutre extends StatefulWidget {
  const EcranProfilAutre({
    super.key,
    required this.profilId,
    required this.pseudo,
    required this.abonnementService,
    required this.souvenirService,
    this.listeService,
  });

  final String profilId;

  /// Affiché tout de suite, avant que le profil soit chargé.
  final String pseudo;
  final AbonnementService abonnementService;
  final SouvenirService souvenirService;

  /// `null` par défaut : celui des services de l'app.
  final ListeService? listeService;

  @override
  State<EcranProfilAutre> createState() => _EcranProfilAutreState();
}

class _EcranProfilAutreState extends State<EcranProfilAutre>
    with
        ActionsPublications<EcranProfilAutre>,
        ContenuProfil<EcranProfilAutre> {
  ProfilVisite? _profil;
  CompteursProfil? _compteurs;
  DuoProfils? _duo;

  @override
  String? get prenomProfil => _profil?.pseudo ?? widget.pseudo;

  @override
  String get idProfil => widget.profilId;

  /// Le bouton retour, à gauche de la ligne du titre de la couverture.
  @override
  double get reserveGaucheCouverture => TablTokens.espaceM + 44 + 12;

  /// En haut à droite : « Sa carte » quand ses moments me sont ouverts,
  /// et « ⋯ ».
  @override
  double get reserveDroiteCouverture => switch (_profil) {
    null => 0,
    final profil =>
      14 +
          (profil.publicationsVisibles
              ? TablBoutonsCouverture.largeur
              : TablBoutonsCouverture.largeurSeule) +
          12,
  };

  /// Ses moments que je vois, dans les profils (ceux des autres se
  /// signalent ; leur auteur se bloque).
  @override
  void Function(SouvenirFeed)? get optionsMoment => optionsPublication;

  /// L'Explorer, filtré sur cette personne : les restaurants où elle est
  /// allée (ceux de ses moments que je peux voir).
  void _voirSaCarte(ProfilVisite profil) {
    final services = FournisseurServices.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranCarte(
          carteService: services.carte,
          positionService: services.position,
          tableService: services.tables,
          abonnementService: widget.abonnementService,
          souvenirService: widget.souvenirService,
          avisService: services.avis,
          filtresInitiaux: FiltresCarte(personnesIds: {profil.id}),
          personneFiltree: ProfilPublic(
            id: profil.id,
            pseudo: profil.pseudo,
            photoUrl: profil.photoUrl,
            statut: profil.statut,
          ),
          estOnglet: false,
        ),
      ),
    );
  }

  @override
  ListeService? get listeServiceFourni => widget.listeService;
  bool _chargement = true;
  bool _erreur = false;
  bool _actionEnCours = false;

  @override
  SouvenirService get souvenirService => widget.souvenirService;

  @override
  AbonnementService get abonnementService => widget.abonnementService;

  @override
  void initState() {
    super.initState();
    recharger();
  }

  @override
  void recharger() {
    _charger();
    chargerContenuProfil();
  }

  Future<void> _charger() async {
    setState(() {
      _chargement = true;
      _erreur = false;
    });
    // Déjà vu pendant la session : il s'affiche tout de suite, la relecture
    // le remplace (la lune à chaque ouverture, avant).
    if (_profil == null) await _montrerDejaVu();
    try {
      // Tout part ensemble, l'en-tête comme les moments : on attend la
      // plus lente des requêtes, pas leur somme. La base ne rend de
      // toute façon que les moments qu'on a le droit de voir ; un profil
      // privé qu'on ne suit pas n'en montre aucun.
      final (profil, compteurs, sesMoments, mesMomentsAvecLui) = await (
        widget.abonnementService.profil(widget.profilId),
        _chargerCompteurs(),
        widget.souvenirService.souvenirsDe(widget.profilId),
        _mesMomentsAvecLui(),
      ).wait;
      final visibles = profil.publicationsVisibles;
      final publications = visibles ? sesMoments : const <SouvenirFeed>[];
      final duo = visibles
          ? duoAvec(
              sesMoments: publications,
              mesMomentsAvecLui: mesMomentsAvecLui,
            )
          : null;
      if (!mounted) return;
      setState(() {
        _profil = profil;
        _compteurs = compteurs;
        _duo = duo;
        souvenirs = publications;
        momentsADeux = null;
        _chargement = false;
      });
    } catch (e) {
      debugPrint('EcranProfilAutre: $e');
      if (!mounted) return;
      // Ce qui est déjà à l'écran reste : une relecture ratée l'effaçait.
      final dejaLa = _profil != null;
      setState(() {
        _chargement = false;
        _erreur = !dejaLa;
      });
      if (dejaLa) afficherErreur(context);
    }
  }

  Future<void> _montrerDejaVu() async {
    final profil = widget.abonnementService.profilDejaVu(widget.profilId);
    if (profil == null) return;
    final moments = profil.publicationsVisibles
        ? await widget.souvenirService.dejaVu(VueMoments.de(widget.profilId))
        : null;
    if (!mounted || _profil != null) return;
    setState(() {
      _profil = profil;
      if (moments != null) souvenirs = moments;
    });
  }

  /// Les chiffres ne sont qu'un plus : sans eux (base pas encore à jour,
  /// réseau), le profil s'affiche quand même, avec des tirets.
  Future<CompteursProfil?> _chargerCompteurs() async {
    try {
      return await widget.abonnementService.compteurs(widget.profilId);
    } catch (e) {
      debugPrint('EcranProfilAutre: compteurs : $e');
      return null;
    }
  }

  /// Même principe pour « Toi & elle ».
  Future<List<SouvenirFeed>> _mesMomentsAvecLui() async {
    try {
      return await widget.souvenirService.mesMomentsAvec(widget.profilId);
    } catch (e) {
      debugPrint('EcranProfilAutre: moments à deux : $e');
      return const [];
    }
  }

  Future<void> _suivre(ProfilVisite profil) => _agir(() async {
    final statut = await widget.abonnementService.suivre(profil.id);
    if (!mounted) return;
    // Profil public : abonné tout de suite. Privé : une demande, que
    // l'autre accepte ou refuse.
    setState(() => _profil = profil.copierAvec(statut: statut));
    if (statut == StatutAbonnement.demandeEnvoyee) {
      afficherMessage(context, tr.demandeEnvoyeeAPseudo(profil.pseudo));
    }
  });

  Future<void> _annulerDemande(ProfilVisite profil) => _agir(() async {
    await widget.abonnementService.arreterDeSuivre(profil.id);
    if (!mounted) return;
    setState(() => _profil = profil.copierAvec(statut: StatutAbonnement.aucun));
  });

  Future<void> _nePlusSuivre(ProfilVisite profil) async {
    final confirme = await demanderConfirmation(
      context,
      titre: tr.nePlusSuivrePseudo(profil.pseudo),
      texte: profil.estPrive ? tr.sonProfilEstPriveVous : null,
      action: tr.nePlusSuivre,
    );
    if (confirme != true) return;
    await _agir(() async {
      await widget.abonnementService.arreterDeSuivre(profil.id);
      if (!mounted) return;
      // Un profil privé cache maintenant ses publications.
      _charger();
    });
  }

  Future<void> _agir(Future<void> Function() action) async {
    setState(() => _actionEnCours = true);
    try {
      await action();
    } catch (e) {
      debugPrint('EcranProfilAutre: $e');
      if (mounted) afficherErreur(context);
    } finally {
      if (mounted) setState(() => _actionEnCours = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profil = _profil;
    final publications = souvenirs;
    final visibles = profil != null && profil.publicationsVisibles;
    final duo = _duo;
    final pseudo = profil?.pseudo ?? widget.pseudo;
    final c = TablCouleurs.of(context);
    final hauteur = hauteurCouverture(context);
    return Scaffold(
      backgroundColor: c.fond,
      body: TablColonne(
        child: pageAvecAlbum(
          context,
          TablRafraichir(
            decalage: MediaQuery.paddingOf(context).top + kToolbarHeight,
            onRefresh: rafraichirEnLeDisant(context, _charger),
            child: CustomScrollView(
              controller: defilementProfil,
              slivers: [
                SliverAppBar(
                  pinned: true,
                  expandedHeight: TablEnTeteProfil.hauteurDepliee(
                    context,
                    hauteurCouverture: hauteur,
                    avecAction: true,
                  ),
                  backgroundColor: Colors.transparent,
                  surfaceTintColor: Colors.transparent,
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  automaticallyImplyLeading: false,
                  leadingWidth: 44 + TablTokens.espaceM,
                  leading: Padding(
                    padding: const EdgeInsets.only(left: TablTokens.espaceM),
                    child: Center(
                      // Sur une couverture sombre : le verre sombre.
                      child: TablNuit(
                        active: couvertureSombre,
                        child: TablBoutonVerre(
                          icone: Icons.arrow_back_rounded,
                          libelle: tr.retour,
                          onPresse: () => Navigator.of(context).pop(),
                        ),
                      ),
                    ),
                  ),
                  flexibleSpace: TablEnTeteProfil(
                    pseudo: pseudo,
                    photoUrl: profil?.photoUrl,
                    couverture: couverture(context),
                    hauteurCouverture: hauteur,
                    couvertureSombre: couvertureSombre,
                    avecRetour: true,
                    boutons: profil == null
                        ? null
                        : (surCouverture) => TablBoutonsCouverture(
                            palette: surCouverture ? paletteCouverture : null,
                            libelleCarte: tr.saCarte,
                            onMaCarte: profil.publicationsVisibles
                                ? () => _voirSaCarte(profil)
                                : null,
                            onPlus: (ancre) => _ouvrirMenu(profil, ancre),
                          ),
                    abonnes: CompteurProfil(
                      nombre: _compteurs?.abonnes,
                      libelle: tr.abonnesMinuscule,
                    ),
                    abonnements: CompteurProfil(
                      nombre: _compteurs?.abonnements,
                      libelle: tr.abonnements,
                    ),
                    // Ses chiffres quand ses moments me sont ouverts ; sinon
                    // le total publié (comme Instagram).
                    chiffres: visibles
                        ? chiffresProfil()
                        : [
                            CompteurProfil(
                              nombre: null,
                              libelle: tr.restaurantsMinuscule,
                            ),
                            CompteurProfil(
                              nombre: _compteurs?.moments,
                              libelle: tr.experiences,
                            ),
                          ],
                    action: SizedBox(
                      height: TablTokens.hauteurBouton,
                      child: profil == null ? null : _boutonSuivi(profil),
                    ),
                  ),
                ),
                if (_chargement && profil == null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(TablTokens.espaceXl),
                      child: Center(child: TablChargementLune()),
                    ),
                  )
                else if (_erreur || profil == null)
                  SliverToBoxAdapter(
                    child: _Message(texte: messageErreurGenerique),
                  )
                else if (profil.bloque)
                  const SliverToBoxAdapter(child: _CompteBloque())
                else if (!profil.publicationsVisibles)
                  SliverToBoxAdapter(child: _ProfilPrive(pseudo: profil.pseudo))
                else if (publications == null)
                  SliverToBoxAdapter(
                    // L'en-tête déjà là, ses moments pas encore : on attend.
                    child: _chargement
                        ? const Padding(
                            padding: EdgeInsets.all(TablTokens.espaceXl),
                            child: Center(child: TablChargementLune()),
                          )
                        : _Message(texte: messageErreurGenerique),
                  )
                else ...[
                  if (duo != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          TablTokens.margeEcran,
                          TablTokens.espaceS,
                          TablTokens.margeEcran,
                          TablTokens.espaceS,
                        ),
                        child: TablCarteDuo(
                          monPseudo: tr.toi,
                          sonPseudo: pseudo,
                          saPhotoUrl: profil.photoUrl,
                          depuis: duo.depuis,
                          resume: duo.resume,
                          onRevoir: () => revoirMomentsADeux(duo.souvenirs),
                        ),
                      ),
                    ),
                  ...slivresOnglets(publications),
                ],
                const SliverToBoxAdapter(
                  child: SizedBox(height: TablTokens.espaceXxl),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// « ⋯ » : signaler ce compte, le bloquer ou le débloquer.
  Future<void> _ouvrirMenu(ProfilVisite profil, Rect ancre) async {
    final choix = await ouvrirMenuAncre<VoidCallback>(
      context,
      ancre: ancre,
      options: [
        OptionFeuilleMenu(
          valeur: () => signalerContenu(
            context,
            objet: ObjetSignale.compte,
            id: profil.id,
            pseudo: profil.pseudo,
          ),
          icone: Icons.flag_outlined,
          libelle: tr.signaler,
        ),
        if (profil.bloque)
          OptionFeuilleMenu(
            valeur: () => _debloquer(profil),
            icone: Icons.block_rounded,
            libelle: tr.debloquer,
          )
        else
          OptionFeuilleMenu(
            valeur: () => _bloquer(profil),
            icone: Icons.block_rounded,
            libelle: tr.bloquer,
            destructive: true,
          ),
      ],
    );
    if (choix != null && mounted) choix();
  }

  Future<void> _bloquer(ProfilVisite profil) async {
    final bloque = await bloquerCompte(
      context,
      abonnements: widget.abonnementService,
      profilId: profil.id,
      pseudo: profil.pseudo,
    );
    if (bloque && mounted) recharger();
  }

  Future<void> _debloquer(ProfilVisite profil) async {
    final debloque = await debloquerCompte(
      context,
      abonnements: widget.abonnementService,
      profilId: profil.id,
      pseudo: profil.pseudo,
    );
    if (debloque && mounted) recharger();
  }

  Widget _boutonSuivi(ProfilVisite profil) {
    final enCours = _actionEnCours;
    final c = TablCouleurs.of(context);
    if (profil.bloque) {
      return OutlinedButton(
        onPressed: enCours ? null : () => _debloquer(profil),
        child: Text(tr.debloquer),
      );
    }
    switch (profil.statut) {
      case StatutAbonnement.aucun:
      case StatutAbonnement.demandeRecue:
        return FilledButton(
          onPressed: enCours ? null : () => _suivre(profil),
          child: Text(profil.meSuit ? tr.suivreEnRetour : tr.suivre),
        );
      case StatutAbonnement.demandeEnvoyee:
        return OutlinedButton(
          onPressed: enCours ? null : () => _annulerDemande(profil),
          child: Text(tr.demandeEnvoyee),
        );
      case StatutAbonnement.abonne:
        return OutlinedButton.icon(
          onPressed: enCours ? null : () => _nePlusSuivre(profil),
          icon: Icon(Icons.check_rounded, size: 18, color: c.accentTexte),
          label: Text(tr.abonne),
        );
    }
  }
}

/// À la place des publications d'un profil privé que je ne suis pas.
class _ProfilPrive extends StatelessWidget {
  const _ProfilPrive({required this.pseudo});

  final String pseudo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(TablTokens.espaceXl),
      child: TablEtatVide(
        icone: Icons.lock_outline_rounded,
        titre: tr.ceProfilEstPrive,
        texte: tr.suivezPseudoPourVoirSes(pseudo),
      ),
    );
  }
}

/// À la place des publications d'un compte que j'ai bloqué.
class _CompteBloque extends StatelessWidget {
  const _CompteBloque();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.all(TablTokens.espaceXl),
      child: TablEtatVide(
        icone: Icons.block_rounded,
        titre: tr.compteBloque,
        texte: tr.sesMomentsEtSesCommentaires,
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.texte});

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
