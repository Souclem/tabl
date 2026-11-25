import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import 'actions_publications.dart';
import 'contenu_profil.dart';
import 'ecran_carte.dart';
import 'moderation.dart';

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
          filtresInitiaux: FiltresCarte(personneId: profil.id),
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
      setState(() {
        _chargement = false;
        _erreur = true;
      });
    }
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
      afficherMessage(context, 'Demande envoyée à ${profil.pseudo}.');
    }
  });

  Future<void> _annulerDemande(ProfilVisite profil) => _agir(() async {
    await widget.abonnementService.arreterDeSuivre(profil.id);
    if (!mounted) return;
    setState(() => _profil = profil.copierAvec(statut: StatutAbonnement.aucun));
  });

  Future<void> _nePlusSuivre(ProfilVisite profil) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (contexteDialogue) => AlertDialog(
        title: Text('Ne plus suivre ${profil.pseudo} ?'),
        content: profil.estPrive
            ? const Text(
                'Son profil est privé : vous ne verrez plus ses moments, '
                'sauf en renvoyant une demande.',
              )
            : null,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexteDialogue).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(contexteDialogue).pop(true),
            child: const Text('Ne plus suivre'),
          ),
        ],
      ),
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
      if (mounted) afficherMessage(context, messageErreurGenerique);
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
      body: pageAvecAlbum(
        context,
        RefreshIndicator(
          edgeOffset: MediaQuery.paddingOf(context).top + kToolbarHeight,
          onRefresh: _charger,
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
                        libelle: 'Retour',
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
                          libelleCarte: 'Sa carte',
                          onMaCarte: profil.publicationsVisibles
                              ? () => _voirSaCarte(profil)
                              : null,
                          onPlus: (ancre) => _ouvrirMenu(profil, ancre),
                        ),
                  abonnes: CompteurProfil(
                    nombre: _compteurs?.abonnes,
                    libelle: 'abonnés',
                  ),
                  abonnements: CompteurProfil(
                    nombre: _compteurs?.abonnements,
                    libelle: 'abonnements',
                  ),
                  // Ses chiffres quand ses moments me sont ouverts ; sinon
                  // le total publié (comme Instagram).
                  chiffres: visibles
                      ? chiffresProfil()
                      : [
                          const CompteurProfil(
                            nombre: null,
                            libelle: 'restaurants',
                          ),
                          CompteurProfil(
                            nombre: _compteurs?.moments,
                            libelle: 'expériences',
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
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (_erreur || profil == null)
                const SliverToBoxAdapter(
                  child: _Message(texte: messageErreurGenerique),
                )
              else if (profil.bloque)
                const SliverToBoxAdapter(child: _CompteBloque())
              else if (!profil.publicationsVisibles)
                SliverToBoxAdapter(child: _ProfilPrive(pseudo: profil.pseudo))
              else if (publications == null)
                const SliverToBoxAdapter(
                  child: _Message(texte: messageErreurGenerique),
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
                        monPseudo: 'Toi',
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
          libelle: 'Signaler',
        ),
        if (profil.bloque)
          OptionFeuilleMenu(
            valeur: () => _debloquer(profil),
            icone: Icons.block_rounded,
            libelle: 'Débloquer',
          )
        else
          OptionFeuilleMenu(
            valeur: () => _bloquer(profil),
            icone: Icons.block_rounded,
            libelle: 'Bloquer',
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
        child: const Text('Débloquer'),
      );
    }
    switch (profil.statut) {
      case StatutAbonnement.aucun:
      case StatutAbonnement.demandeRecue:
        return FilledButton(
          onPressed: enCours ? null : () => _suivre(profil),
          child: Text(profil.meSuit ? 'Suivre en retour' : 'Suivre'),
        );
      case StatutAbonnement.demandeEnvoyee:
        return OutlinedButton(
          onPressed: enCours ? null : () => _annulerDemande(profil),
          child: const Text('Demande envoyée'),
        );
      case StatutAbonnement.abonne:
        return OutlinedButton.icon(
          onPressed: enCours ? null : () => _nePlusSuivre(profil),
          icon: Icon(Icons.check_rounded, size: 18, color: c.accentTexte),
          label: const Text('Abonné'),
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
        titre: 'Ce profil est privé',
        texte: 'Suivez $pseudo pour voir ses moments.',
      ),
    );
  }
}

/// À la place des publications d'un compte que j'ai bloqué.
class _CompteBloque extends StatelessWidget {
  const _CompteBloque();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(TablTokens.espaceXl),
      child: TablEtatVide(
        icone: Icons.block_rounded,
        titre: 'Compte bloqué',
        texte: 'Ses moments et ses commentaires vous sont cachés.',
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
