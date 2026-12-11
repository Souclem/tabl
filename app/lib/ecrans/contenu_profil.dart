import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import 'actions_publications.dart';
import 'ecran_liste.dart';
import 'feuille_restaurant.dart';
import 'feuille_nouvelle_liste.dart';
import 'page_publications.dart';

import '../l10n/textes.dart';

/// Les onglets d'un profil, dans l'ordre des autres apps (maquette « G »,
/// 2026-12-03) : ses moments, ceux où il est tagué, puis ses restaurants
/// et ses listes. Une icône chacun ; le nom pour les lecteurs d'écran.
enum OngletProfil {
  souvenirs(TablIconeOnglet.grille),
  tags(TablIconeOnglet.mention),
  restaurants(TablIconeOnglet.couverts),
  listes(TablIconeOnglet.collections);

  const OngletProfil(this.icone);
  String get libelle => switch (this) {
    souvenirs => tr.souvenirs,
    tags => tr.tags,
    restaurants => tr.restaurants,
    listes => tr.listes,
  };
  final TablIconeOnglet icone;
}

/// Ce que partagent son profil et celui des autres : la couverture (ses
/// chiffres, dans le style choisi par le propriétaire du profil) et, sous
/// l'en-tête, quatre onglets — les Souvenirs (les moments, mois par mois,
/// qui se déplient sur place), les Tags (les moments publiés par d'autres
/// où il est tagué), les Restaurants (cherchés, triés) et les Listes (ses
/// listes, puis ses guides par ville).
mixin ContenuProfil<T extends StatefulWidget> on ActionsPublications<T> {
  OngletProfil onglet = OngletProfil.souvenirs;

  /// « Revoir vos moments » : les souvenirs ne montrent plus que les
  /// moments partagés avec cette personne. `null` : tous.
  List<SouvenirFeed>? momentsADeux;

  /// `null` sur son propre profil, son pseudo sur celui d'un autre.
  String? get prenomProfil;

  /// Le profil affiché.
  String get idProfil;

  /// Son propre profil : pas d'« Enregistrer » sur ses propres moments,
  /// ses listes à modifier.
  bool get estMonProfil => prenomProfil == null;

  /// Son profil est privé : une liste publique va alors à ses abonnés.
  bool get profilPrive => false;

  /// Passé à l'écran ; `null` : celui des services de l'app.
  ListeService? get listeServiceFourni => null;

  ListeService get listeService =>
      listeServiceFourni ?? FournisseurServices.of(context).listes;

  /// Le menu « ⋯ » d'un moment ; `null` : aucun.
  void Function(SouvenirFeed)? get optionsMoment => null;

  /// « Publier un moment » sur son profil encore vide ; `null` : aucun.
  VoidCallback? get onPublierMoment => null;

  // ---------------------------------------------------------------
  //  Couverture
  // ---------------------------------------------------------------

  /// Tous ses repas publiés (pas seulement les moments chargés avec leur
  /// photo) : la couverture, les Restaurants, les guides.
  List<VisiteProfil>? visites;
  StatsCouverture? stats;
  StyleCouverture? styleCouverture;

  /// Les contours du monde, chargés une fois pour toute l'app.
  static Future<PaysDe>? _paysDuMonde;

  /// Sous la barre d'état : le titre de la couverture tient sur la ligne
  /// des boutons posés dessus.
  double margeHautCouverture(BuildContext context) =>
      MediaQuery.paddingOf(context).top +
      (kToolbarHeight - TablEnTeteProfil.hauteurBoutons) / 2;

  /// La place des boutons posés sur la ligne du titre de la couverture,
  /// à gauche (retour) et à droite (« Ma carte », « ⋯ »).
  double get reserveGaucheCouverture => 0;
  double get reserveDroiteCouverture => 0;

  PaletteCouverture get paletteCouverture => _palette(styleCouverture);

  double hauteurCouverture(BuildContext context) =>
      TablCouvertureStatistiques.hauteur(margeHautCouverture(context));

  /// La couverture sombre : l'heure, la batterie et les boutons posés
  /// dessus en clair.
  bool get couvertureSombre => _palette(styleCouverture).sombre;

  /// Charge la couverture (ses repas et son style) puis les pays,
  /// plus lents : les chiffres s'affichent d'abord sans eux.
  Future<void> chargerCouverture() async {
    try {
      final (lues, style) = await (
        souvenirService.visitesDe(idProfil),
        _styleDe(idProfil),
      ).wait;
      if (!mounted) return;
      setState(() {
        visites = lues;
        styleCouverture = style;
        stats = statsCouverture(lues);
      });
      final paysDe = await (_paysDuMonde ??= chargerPaysDuMonde());
      if (!mounted || visites != lues) return;
      setState(() => stats = statsCouverture(lues, paysDe: paysDe));
      couvertureLue();
    } catch (e) {
      debugPrint('ContenuProfil: couverture : $e');
      _paysDuMonde = null;
      if (!mounted) return;
      setState(() {
        visites ??= const [];
        stats ??= StatsCouverture.vide;
        styleCouverture ??= StyleCouverture.parDefaut;
      });
    }
  }

  /// La couverture est là, pays compris.
  void couvertureLue() {}

  Future<StyleCouverture> _styleDe(String id) async {
    final service = abonnementService;
    if (service == null) return StyleCouverture.parDefaut;
    try {
      return await service.styleCouverture(id);
    } catch (e) {
      debugPrint('ContenuProfil: style de couverture : $e');
      return StyleCouverture.parDefaut;
    }
  }

  /// La couverture ; [invitation] sous les places vides (son profil).
  Widget couverture(
    BuildContext context, {
    ({String libelle, VoidCallback onPresse})? invitation,
  }) {
    final style = styleCouverture;
    final s = stats;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: style == null || s == null
          ? ColoredBox(
              key: const ValueKey('attente'),
              color: TablCouleurs.of(context).pleinBas,
            )
          : TablCouvertureStatistiques(
              key: ValueKey(style),
              palette: _palette(style),
              pages: _pages(s),
              margeHaut: margeHautCouverture(context),
              reserveGauche: reserveGaucheCouverture,
              reserveDroite: reserveDroiteCouverture,
              invitation: invitation,
            ),
    );
  }

  /// « 40 restaurants · 83 expériences », sous le nom.
  List<CompteurProfil> chiffresProfil() {
    final s = stats;
    final restaurants = s?.nombreRestaurants;
    final experiences = s?.nombreExperiences;
    return [
      CompteurProfil(
        nombre: restaurants,
        libelle: restaurants == 1
            ? tr.restaurantMinuscule
            : tr.restaurantsMinuscule,
      ),
      CompteurProfil(
        nombre: experiences,
        libelle: experiences == 1 ? tr.experience : tr.experiences,
      ),
    ];
  }

  /// « Personnaliser ma couverture » : les six styles ; un choix
  /// s'affiche tout de suite derrière la feuille et s'enregistre.
  Future<void> personnaliserCouverture() async {
    final service = abonnementService;
    if (service == null) return;
    final premier = stats?.restaurants.firstOrNull;
    await TablFeuilleStylesCouverture.ouvrir(
      context,
      styles: [
        for (final s in StyleCouverture.values)
          (libelle: s.libelle, palette: _palette(s)),
      ],
      choisi: (styleCouverture ?? StyleCouverture.parDefaut).index,
      mot: premier?.nom ?? 'Bel Canto',
      chiffre: premier?.visites ?? 12,
      onChoisir: (i) => _choisirStyle(service, StyleCouverture.values[i]),
    );
  }

  Future<void> _choisirStyle(
    AbonnementService service,
    StyleCouverture choisi,
  ) async {
    final avant = styleCouverture ?? StyleCouverture.parDefaut;
    if (!mounted || choisi == avant) return;
    setState(() => styleCouverture = choisi);
    try {
      await service.definirStyleCouverture(choisi);
    } catch (e) {
      debugPrint('ContenuProfil: style de couverture : $e');
      if (!mounted) return;
      setState(() => styleCouverture = avant);
      afficherErreur(context);
    }
  }

  static PaletteCouverture _palette(StyleCouverture? style) => switch (style) {
    null || StyleCouverture.afficheIvoire => PaletteCouverture.afficheIvoire,
    StyleCouverture.afficheMoutarde => PaletteCouverture.afficheMoutarde,
    StyleCouverture.afficheBleuNuit => PaletteCouverture.afficheBleuNuit,
    StyleCouverture.ardoiseVerte => PaletteCouverture.ardoiseVerte,
    StyleCouverture.ardoiseNoire => PaletteCouverture.ardoiseNoire,
    StyleCouverture.ardoiseBordeaux => PaletteCouverture.ardoiseBordeaux,
  };

  static List<PageCouvertureVue> _pages(StatsCouverture s) => [
    for (final page in s.pages)
      page == PageCouverture.pays
          ? PageCouvertureVue(
              titre: page.titre,
              pays: [
                for (final p in s.pays) (nom: nomDuPays(p.nom), code: p.code),
              ],
              libellePays: libellePaysVisites(s.pays.length),
            )
          : PageCouvertureVue(
              titre: page.titre,
              rangs: [
                for (final r in s.rangs(page).take(3))
                  (
                    nom: r.nom,
                    visites: r.visites,
                    unite: uniteVisites(r.visites),
                  ),
              ],
            ),
  ];

  // ---------------------------------------------------------------
  //  Listes
  // ---------------------------------------------------------------

  /// Les listes du profil que je peux voir ; sur le mien, suivies de
  /// celles des autres que j'ai enregistrées.
  List<ListeRestaurants>? listes;
  bool toutesLesListes = false;

  Future<void> chargerListes() async {
    try {
      final (siennes, enregistrees) = await (
        listeService.listesDe(idProfil),
        estMonProfil
            ? listeService.listesEnregistrees()
            : Future.value(const <ListeRestaurants>[]),
      ).wait;
      if (mounted) setState(() => listes = [...siennes, ...enregistrees]);
    } catch (e) {
      debugPrint('ContenuProfil: listes : $e');
      if (mounted) setState(() => listes ??= const []);
    }
  }

  /// Charge tout ce que montre le profil en plus de ses moments ; fini
  /// quand la couverture est lue, pays compris.
  Future<void> chargerContenuProfil() {
    chargerListes();
    return chargerCouverture();
  }

  // ---------------------------------------------------------------
  //  Les tags
  // ---------------------------------------------------------------

  /// Les moments publiés par d'autres où il est tagué ; `null` : pas
  /// encore lus (ils le sont à la première ouverture de l'onglet).
  List<SouvenirFeed>? momentsTague;
  bool _tagsDemandes = false;

  Future<void> _chargerTags() async {
    _tagsDemandes = true;
    try {
      final lus = await souvenirService.momentsOuTague(idProfil);
      if (mounted) setState(() => momentsTague = lus);
    } catch (e) {
      debugPrint('ContenuProfil: tags : $e');
      _tagsDemandes = false;
      if (mounted) setState(() => momentsTague ??= const []);
    }
  }

  void _choisirOnglet(OngletProfil choisi) {
    setState(() => onglet = choisi);
    // La date de l'album quitté ne reste pas : celui de l'onglet ouvert,
    // s'il en a un, dira la sienne (sans album, rien sur la couverture).
    periodeAlbum.value = null;
    if (choisi == OngletProfil.tags && !_tagsDemandes) _chargerTags();
  }

  // ---------------------------------------------------------------
  //  Les onglets
  // ---------------------------------------------------------------

  TriRestaurantsProfil triRestaurants = TriRestaurantsProfil.visites;
  String rechercheRestaurants = '';
  String? restaurantOuvert;
  final _champRecherche = TextEditingController();

  @override
  void dispose() {
    _champRecherche.dispose();
    periodeAlbum.dispose();
    defilementProfil.dispose();
    super.dispose();
  }

  /// « Revoir vos moments » : les Souvenirs, réduits aux moments à deux.
  void revoirMomentsADeux(List<SouvenirFeed> ensemble) => setState(() {
    onglet = OngletProfil.souvenirs;
    momentsADeux = ensemble;
  });

  /// Les slivers sous l'en-tête : les onglets épinglés, puis le contenu
  /// de celui qui est ouvert.
  List<Widget> slivresOnglets(List<SouvenirFeed> tous) {
    return [
      SliverPersistentHeader(
        pinned: true,
        delegate: TablDelegueHauteurFixe(
          hauteur: TablOngletsIcones.hauteur,
          child: TablOngletsIcones(
            onglets: [
              for (final o in OngletProfil.values)
                (icone: o.icone, libelle: o.libelle),
            ],
            index: onglet.index,
            onChoisir: (i) => _choisirOnglet(OngletProfil.values[i]),
          ),
        ),
      ),
      ...switch (onglet) {
        OngletProfil.souvenirs => [
          if (momentsADeux != null)
            SliverToBoxAdapter(
              child: _FiltreADeux(
                onRetirer: () => setState(() => momentsADeux = null),
              ),
            ),
          ..._slivresSouvenirs(momentsADeux ?? tous),
        ],
        OngletProfil.tags => _slivresTags(),
        OngletProfil.restaurants => _slivresRestaurants(),
        OngletProfil.listes => _slivresListes(),
      },
    ];
  }

  List<Widget> _slivresSouvenirs(List<SouvenirFeed> souvenirs) {
    return [
      // Son profil encore vide : les débuts, plutôt qu'une phrase.
      if (souvenirs.isEmpty && momentsADeux == null)
        if (onPublierMoment != null)
          // Pas de bouton : la bulle posée par l'écran au-dessus de la
          // barre montre le « + » (elle défilerait ici avec la page).
          SliverToBoxAdapter(
            child: SizedBox(
              height: 340,
              child: TablDebuts(
                debut: tr.votrePremier,
                mots: [tr.diner, tr.brunch, tr.cafe, tr.apero, tr.resto],
                texte: tr.vosMomentsSeRangerontIci,
                reserverBarre: false,
              ),
            ),
          )
        else
          SliverToBoxAdapter(
            child: _MessageDiscret(texte: tr.aucunMomentAAfficher),
          )
      else if (souvenirs.isEmpty)
        SliverToBoxAdapter(
          child: _MessageDiscret(texte: tr.aucunMomentAAfficher),
        ),
      if (souvenirs.isNotEmpty) _album(souvenirs),
    ];
  }

  /// Les moments où il est tagué, dans le même album que les siens, la
  /// tête de qui les a publiés sur chaque photo.
  List<Widget> _slivresTags() {
    final tags = momentsTague;
    if (tags == null) return const [SliverToBoxAdapter(child: SizedBox())];
    if (tags.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: _MessageDiscret(
            texte: switch (prenomProfil) {
              null => tr.quandQuelquUnVousTague,
              final prenom => tr.personneNAEncoreTague(prenom),
            },
          ),
        ),
      ];
    }
    return [_album(tags, avecAuteur: true)];
  }

  /// L'album, comme celui de l'iPhone : une seule grille, la période de la
  /// rangée du haut sur un voile ([voilePeriode]). [avecAuteur] : la tête
  /// de qui a publié chaque moment, sur sa photo (l'onglet des tags).
  Widget _album(List<SouvenirFeed> souvenirs, {bool avecAuteur = false}) {
    final album = albumProfil(souvenirs);
    return TablAlbumMoments(
      key: ValueKey('album-${momentsADeux != null}-$avecAuteur'),
      periodes: album.periodes,
      onPeriodeEnHaut: (p) => periodeAlbum.value = p,
      tuiles: [
        for (final s in album.souvenirs)
          TuileMoment(
            photoUrl: s.photoUrl,
            libelle: libelleTuileMoment(s),
            plusieursPhotos: aPlusieursPhotos(s),
            auteur: avecAuteur
                ? (pseudo: s.auteurPseudo, photoUrl: s.auteurPhotoUrl)
                : null,
            onPresse: () => ouvrirMoment(s, album.souvenirs),
          ),
      ],
    );
  }

  /// La période de la rangée de l'album passée sous le haut de l'écran ;
  /// `null` : l'album n'y est pas (ou un autre onglet est ouvert).
  final periodeAlbum = ValueNotifier<String?>(null);

  /// Le voile de la période, à poser par l'écran juste sous les onglets
  /// épinglés (à [haut] du haut de l'écran).
  Widget voilePeriode(double haut) => Positioned(
    top: haut,
    left: 0,
    right: 0,
    child: ValueListenableBuilder<String?>(
      valueListenable: periodeAlbum,
      builder: (context, periode, _) => TablVoilePeriode(
        periode: onglet == OngletProfil.souvenirs || onglet == OngletProfil.tags
            ? periode
            : null,
      ),
    ),
  );

  /// Le défilement de la page du profil : la poignée le suit et le mène.
  final defilementProfil = ScrollController();

  /// La page du profil ([page] défile avec [defilementProfil]), avec, à
  /// droite, une poignée qui apparaît pendant le défilement et qu'on fait
  /// glisser pour remonter le temps, et le voile de la période de l'album
  /// sous les onglets.
  Widget pageAvecAlbum(BuildContext context, Widget page) {
    final c = TablCouleurs.of(context);
    final haut = hautVoilePeriode(context);
    return Stack(
      children: [
        RawScrollbar(
          controller: defilementProfil,
          interactive: true,
          thickness: 6,
          radius: const Radius.circular(3),
          minThumbLength: 52,
          crossAxisMargin: 3,
          thumbColor: c.texte.withValues(alpha: 0.4),
          padding: EdgeInsets.only(
            top: haut,
            bottom: MediaQuery.paddingOf(context).bottom + TablTokens.espaceXl,
          ),
          child: page,
        ),
        voilePeriode(haut),
      ],
    );
  }

  /// Le haut du voile : sous la barre repliée du profil et ses onglets.
  double hautVoilePeriode(BuildContext context) =>
      MediaQuery.paddingOf(context).top +
      kToolbarHeight +
      TablOngletsIcones.hauteur;

  /// Les moments de la grille ([grille], dans son ordre) comme dans le
  /// Feed, ouverts sur [s] ; on revient au profil en glissant vers la
  /// droite.
  Future<void> ouvrirMoment(SouvenirFeed s, List<SouvenirFeed> grille) =>
      ouvrirPagePublications(
        context,
        moments: grille,
        depart: s.id,
        changements: souvenirsSuivis,
        aJour: _momentAJour,
        publication: (m) => construirePublication(
          m,
          contexte: estMonProfil
              ? ContextePublication.profilPerso
              : ContextePublication.feed,
          onOuvrirLieu: () => ouvrirRestaurant(m),
          onOptions: switch (optionsMoment) {
            final options? => () => options(m),
            null => null,
          },
          // La tête de la personne du profil : on revient sur son profil
          // plutôt que de l'ouvrir une seconde fois.
          onTapAuteur: m.auteurId == idProfil || (estMonProfil && m.estAMoi)
              ? () => Navigator.of(context).maybePop()
              : null,
        ),
      );

  /// [m] tel qu'il est maintenant (une réaction, un commentaire depuis) ;
  /// tel quel s'il n'est plus dans les listes du profil.
  SouvenirFeed _momentAJour(SouvenirFeed m) =>
      souvenirs?.where((s) => s.id == m.id).firstOrNull ??
      momentsADeux?.where((s) => s.id == m.id).firstOrNull ??
      momentsTague?.where((s) => s.id == m.id).firstOrNull ??
      m;

  /// Les moments à deux et ceux où il est tagué sont des listes à part :
  /// un moment mis à jour l'est aussi là.
  @override
  void remplacer(SouvenirFeed souvenir) {
    List<SouvenirFeed>? remplace(List<SouvenirFeed>? liste) =>
        liste != null && liste.any((s) => s.id == souvenir.id)
        ? [
            for (final s in liste)
              if (s.id == souvenir.id) souvenir else s,
          ]
        : null;
    final aDeux = remplace(momentsADeux);
    final tague = remplace(momentsTague);
    if (aDeux != null || tague != null) {
      setState(() {
        momentsADeux = aDeux ?? momentsADeux;
        momentsTague = tague ?? momentsTague;
      });
    }
    super.remplacer(souvenir);
  }

  List<Widget> _slivresRestaurants() {
    final toutes = visites;
    if (toutes == null) return [const _Chargement()];
    final c = TablCouleurs.of(context);
    final tous = restaurantsDuProfil(toutes);
    final affiches = restaurantsDuProfil(
      toutes,
      tri: triRestaurants,
      recherche: rechercheRestaurants,
    );
    if (tous.isEmpty) {
      return [
        SliverToBoxAdapter(
          child: _MessageDiscret(texte: tr.aucunRestaurantPourLInstant),
        ),
      ];
    }
    return [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            TablTokens.margeEcran,
            TablTokens.espaceM,
            TablTokens.margeEcran,
            TablTokens.espaceS,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(tr.tousLesRestaurants, style: c.titreFeuille),
                  const SizedBox(width: TablTokens.espaceS),
                  Text('${tous.length}', style: c.detail),
                ],
              ),
              const SizedBox(height: TablTokens.espaceS),
              TablBarreRecherche(
                controleur: _champRecherche,
                indication: tr.nomOuVille,
                onChanged: (q) => setState(() => rechercheRestaurants = q),
              ),
              const SizedBox(height: TablTokens.espaceS),
              TablChoixPeriode(
                periodes: [
                  for (final t in TriRestaurantsProfil.values) t.libelle,
                ],
                index: triRestaurants.index,
                onChoisir: (i) => setState(
                  () => triRestaurants = TriRestaurantsProfil.values[i],
                ),
              ),
            ],
          ),
        ),
      ),
      if (affiches.isEmpty)
        SliverToBoxAdapter(
          child: _MessageDiscret(texte: tr.aucunRestaurantNeCorrespond),
        )
      else
        SliverList.builder(
          itemCount: affiches.length,
          itemBuilder: (context, i) {
            final r = affiches[i];
            return TablLigneRestaurantProfil(
              key: ValueKey(r.cle),
              nom: r.nom,
              detail: [
                if (r.ville.trim().isNotEmpty) nomVilleLisible(r.ville),
                '${r.visites} ${uniteVisites(r.visites)}',
              ].join(' · '),
              derniereVisite: tr.derniereVisiteLeValeur(
                dateLisibleSouvenir(r.derniereVisite),
              ),
              ouvert: restaurantOuvert == r.cle,
              onPresse: () => setState(
                () =>
                    restaurantOuvert = restaurantOuvert == r.cle ? null : r.cle,
              ),
              onVoir: () => ouvrirFiche(
                nom: r.nom,
                ville: r.ville,
                restaurantId: r.restaurantId,
                latitude: r.latitude,
                longitude: r.longitude,
              ),
            );
          },
        ),
    ];
  }

  List<Widget> _slivresListes() {
    final toutes = listes;
    final mesVisites = visites;
    if (toutes == null || mesVisites == null) return [const _Chargement()];
    final guides = guidesParVille(mesVisites);
    final creer = estMonProfil ? _creerListe : null;
    final plusDeDeux = toutes.length > 2;
    Widget carte(ListeRestaurants l) => TablCarteListe(
      nom: l.nom,
      apercu: [for (final r in l.restaurants) r.nom],
      resume: l.resume,
      privee: l.estAMoi && !l.publique,
      auteur: l.estAMoi || !estMonProfil
          ? null
          : tr.deAuteurPseudo(l.auteurPseudo),
      onPresse: () => _ouvrirListe(l),
    );
    final cartes = [
      if (creer != null) TablCarteNouvelleListe(onPresse: creer),
      for (final l in toutes) carte(l),
    ];
    return [
      SliverToBoxAdapter(
        child: TablEnTeteRubrique(
          titre: estMonProfil ? tr.mesListes : tr.listes,
          compte: toutes.isEmpty ? null : '${toutes.length}',
          action: plusDeDeux
              ? (
                  libelle: toutesLesListes ? tr.reduire : tr.toutVoir,
                  onPresse: () =>
                      setState(() => toutesLesListes = !toutesLesListes),
                )
              : null,
        ),
      ),
      if (cartes.isEmpty)
        SliverToBoxAdapter(
          child: _MessageDiscret(texte: tr.aucuneListePourLInstant),
        )
      else if (toutesLesListes)
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: TablTokens.margeEcran,
          ),
          sliver: SliverGrid.count(
            crossAxisCount: 2,
            mainAxisSpacing: TablTokens.espaceS,
            crossAxisSpacing: TablTokens.espaceS,
            childAspectRatio: 0.95,
            children: cartes,
          ),
        )
      else
        SliverToBoxAdapter(
          child: SizedBox(
            height: 176,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: TablTokens.margeEcran,
              ),
              itemCount: cartes.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: TablTokens.espaceS),
              itemBuilder: (_, i) => SizedBox(width: 170, child: cartes[i]),
            ),
          ),
        ),
      if (guides.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: TablEnTeteRubrique(
            titre: tr.guidesParVille,
            sousTitre: estMonProfil
                ? tr.toutesVosAdressesVillePar
                : tr.toutesSesAdressesVillePar,
          ),
        ),
        SliverList.list(
          children: [
            for (final g in guides)
              TablLigneGuide(
                ville: nomVilleLisible(g.ville),
                detail: [
                  tr.nbAdresses(g.restaurants.length),
                  g.restaurants.take(3).map((r) => r.nom).join(', '),
                ].join(' · '),
                onPresse: () => _ouvrirGuide(g.ville, g.restaurants),
              ),
          ],
        ),
      ],
    ];
  }

  /// La page d'un restaurant, par-dessus le profil.
  Future<void> ouvrirFiche({
    required String nom,
    required String ville,
    String? restaurantId,
    double? latitude,
    double? longitude,
  }) => ouvrirFeuilleRestaurant(
    context,
    nom: nom,
    sousTitre: nomVilleLisible(ville),
    restaurantId: restaurantId,
    latitude: latitude,
    longitude: longitude,
    souvenirService: souvenirService,
    abonnementService: abonnementService,
  );

  /// Les restaurants qu'on peut mettre dans une liste : ceux où je suis
  /// allé.
  List<RestaurantDeListe> get _mesRestaurants => [
    for (final r in restaurantsDuProfil(visites ?? const []))
      if (r.restaurantId != null)
        RestaurantDeListe(
          restaurantId: r.restaurantId!,
          nom: r.nom,
          ville: r.ville,
          latitude: r.latitude,
          longitude: r.longitude,
        ),
  ];

  Future<void> _creerListe() async {
    final creee = await ouvrirFeuilleNouvelleListe(
      context,
      listeService: listeService,
      restaurants: _mesRestaurants,
      profilPrive: profilPrive,
    );
    if (creee == null || !mounted) return;
    await chargerListes();
    if (mounted) _ouvrirListe(creee);
  }

  Future<void> _ouvrirListe(ListeRestaurants liste) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranListe(
          liste: liste,
          listeService: listeService,
          mesRestaurants: liste.estAMoi ? _mesRestaurants : const [],
          profilPrive: profilPrive,
          onOuvrirRestaurant: _ouvrirRestaurantDeListe,
        ),
      ),
    );
    if (mounted) chargerListes();
  }

  void _ouvrirGuide(String ville, List<RestaurantDuProfil> restaurants) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranListe.guide(
          ville: nomVilleLisible(ville),
          restaurants: [
            for (final r in restaurants)
              if (r.restaurantId != null)
                RestaurantDeListe(
                  restaurantId: r.restaurantId!,
                  nom: r.nom,
                  ville: r.ville,
                  latitude: r.latitude,
                  longitude: r.longitude,
                ),
          ],
          onOuvrirRestaurant: _ouvrirRestaurantDeListe,
        ),
      ),
    );
  }

  Future<void> _ouvrirRestaurantDeListe(
    BuildContext contexte,
    RestaurantDeListe r,
  ) => ouvrirFeuilleRestaurant(
    contexte,
    nom: r.nom,
    sousTitre: nomVilleLisible(r.ville),
    restaurantId: r.restaurantId,
    latitude: r.latitude,
    longitude: r.longitude,
    souvenirService: souvenirService,
    abonnementService: abonnementService,
  );
}

/// « Vos moments à deux » en tête des souvenirs filtrés, à toucher pour
/// revoir tous les moments.
class _FiltreADeux extends StatelessWidget {
  const _FiltreADeux({required this.onRetirer});

  final VoidCallback onRetirer;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TablTokens.margeEcran,
        TablTokens.espaceXs,
        TablTokens.margeEcran,
        TablTokens.espaceXs,
      ),
      child: Align(
        alignment: Alignment.centerLeft,
        child: InputChip(
          label: Text(tr.vosMomentsADeux),
          selected: true,
          showCheckmark: false,
          onDeleted: onRetirer,
          deleteButtonTooltipMessage: tr.revoirTousLesMoments,
          onPressed: onRetirer,
        ),
      ),
    );
  }
}

class _MessageDiscret extends StatelessWidget {
  const _MessageDiscret({required this.texte});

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

class _Chargement extends StatelessWidget {
  const _Chargement();

  @override
  Widget build(BuildContext context) => const SliverToBoxAdapter(
    child: Padding(
      padding: EdgeInsets.all(TablTokens.espaceXl),
      child: Center(child: CircularProgressIndicator()),
    ),
  );
}
