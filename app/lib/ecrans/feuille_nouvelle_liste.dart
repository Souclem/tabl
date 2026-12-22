import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../l10n/textes.dart';

/// « Nouvelle liste » : son nom, en grand, et qui la voit ; « Créer »
/// rend la liste, vide, qui s'ouvre aussitôt : ses restaurants s'ajoutent
/// dans sa page (« + »), en liste ou sur la carte. `null` : fermée.
Future<ListeRestaurants?> ouvrirFeuilleNouvelleListe(
  BuildContext context, {
  required ListeService listeService,
  required bool profilPrive,
}) => showModalBottomSheet<ListeRestaurants>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _FeuilleNouvelleListe(
    listeService: listeService,
    profilPrive: profilPrive,
  ),
);

/// « Ajouter des restaurants » à une liste : rend ceux qu'on a cochés
/// (dans l'ordre où on les a cochés), ou `null`. Avec [chercher] et
/// [restaurantPour], la recherche trouve aussi les restaurants où l'on
/// n'est jamais allé (une liste d'envies, 2026-12-15).
Future<List<RestaurantDeListe>?> choisirRestaurantsListe(
  BuildContext context, {
  required List<RestaurantDeListe> restaurants,
  Map<String, AdresseDeListe> adresses = const {},
  Future<List<LieuRestaurant>> Function(String texte)? chercher,
  Future<RestaurantDeListe> Function(LieuRestaurant lieu)? restaurantPour,
}) => showModalBottomSheet<List<RestaurantDeListe>>(
  context: context,
  isScrollControlled: true,
  builder: (contexte) => _Hauteur(
    child: _ChoixRestaurants(
      titre: tr.ajouterDesRestaurants,
      restaurants: restaurants,
      adresses: adresses,
      chercher: chercher,
      restaurantPour: restaurantPour,
      libelleValider: (n) => n == 0 ? tr.ajouter : tr.ajouterN(n),
      onValider: (choisis) async => Navigator.of(contexte).pop(choisis),
    ),
  ),
);

/// Une feuille haute, qui laisse voir le haut de l'écran.
class _Hauteur extends StatelessWidget {
  const _Hauteur({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * 0.86,
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: child,
    ),
  );
}

class _FeuilleNouvelleListe extends StatefulWidget {
  const _FeuilleNouvelleListe({
    required this.listeService,
    required this.profilPrive,
  });

  final ListeService listeService;
  final bool profilPrive;

  @override
  State<_FeuilleNouvelleListe> createState() => _FeuilleNouvelleListeState();
}

class _FeuilleNouvelleListeState extends State<_FeuilleNouvelleListe> {
  final _nom = TextEditingController();
  bool _publique = false;
  bool _enCours = false;

  @override
  void dispose() {
    _nom.dispose();
    super.dispose();
  }

  Future<void> _creer() async {
    setState(() => _enCours = true);
    try {
      final liste = await widget.listeService.creer(
        nom: _nom.text,
        publique: _publique,
        restaurants: const [],
      );
      if (mounted) Navigator.of(context).pop(liste);
    } catch (e) {
      debugPrint('NouvelleListe: $e');
      if (!mounted) return;
      setState(() => _enCours = false);
      afficherErreur(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final nom = _nom.text.trim();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            TablTokens.margeFeuille,
            0,
            TablTokens.margeFeuille,
            TablTokens.espaceM,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(vertical: TablTokens.espaceS),
                child: TablPoigneeFeuille(),
              ),
              Text(tr.nouvelleListe, style: c.titreFeuille),
              const SizedBox(height: TablTokens.espaceM),
              // Le nom, en grand, comme le titre qu'il sera.
              TextField(
                controller: _nom,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                inputFormatters: [
                  LengthLimitingTextInputFormatter(longueurMaxNomListe),
                ],
                style: c.titreAccueil,
                cursorColor: c.accent,
                decoration: InputDecoration(
                  hintText: tr.mesAdressesALiege,
                  hintStyle: c.titreAccueil.copyWith(color: c.texteIndication),
                  border: UnderlineInputBorder(
                    borderSide: BorderSide(color: c.bordFin),
                  ),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: c.bordFin),
                  ),
                  focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: c.accent, width: 2),
                  ),
                ),
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) {
                  if (nom.isNotEmpty && !_enCours) _creer();
                },
              ),
              const SizedBox(height: TablTokens.espaceM),
              // Qui la voit : deux pastilles, comme les filtres d'une liste.
              Align(
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final publique in const [false, true]) ...[
                      if (publique) const SizedBox(width: TablTokens.espaceS),
                      TablPuceFiltre(
                        libelle: libelleVisibiliteListe(publique: publique),
                        actif: _publique == publique,
                        onPresse: () => setState(() => _publique = publique),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: TablTokens.espaceL),
              TablBouton(
                libelle: tr.creer,
                enCours: _enCours,
                onPresse: nom.isEmpty ? null : _creer,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Les restaurants où l'on est allé (et ses envies), à cocher ; l'ordre
/// des coches est celui de la liste. Avec [chercher], la recherche
/// trouve aussi tous les autres.
class _ChoixRestaurants extends StatefulWidget {
  const _ChoixRestaurants({
    required this.titre,
    required this.restaurants,
    required this.libelleValider,
    required this.onValider,
    this.adresses = const {},
    this.chercher,
    this.restaurantPour,
  });

  final Future<List<LieuRestaurant>> Function(String texte)? chercher;
  final Future<RestaurantDeListe> Function(LieuRestaurant lieu)? restaurantPour;

  /// Ce que je vois de chaque adresse : sa photo, à côté de son nom.
  final Map<String, AdresseDeListe> adresses;

  final String titre;
  final List<RestaurantDeListe> restaurants;
  final String Function(int) libelleValider;
  final Future<void> Function(List<RestaurantDeListe>) onValider;

  @override
  State<_ChoixRestaurants> createState() => _ChoixRestaurantsState();
}

class _ChoixRestaurantsState extends State<_ChoixRestaurants> {
  final _recherche = TextEditingController();
  final _choisis = <RestaurantDeListe>[];
  String _q = '';
  bool _enCours = false;

  /// En carte, comme le choix d'un restaurant pour un moment : on touche
  /// une épingle, sa carte s'ouvre en bas, on l'ajoute (ou la retire).
  bool _surLaCarte = false;
  RestaurantDeListe? _touche;

  /// Trouvés par la recherche dans tous les restaurants (pas encore les
  /// miens), et ceux déjà ajoutés de là.
  List<LieuRestaurant> _trouves = const [];
  final _ajoutesDeLaRecherche = <RestaurantDeListe>[];

  /// Les lieux trouvés déjà devenus des restaurants de la liste : ils ne
  /// se montrent plus parmi les « Autres restaurants ».
  final _lieuxAjoutes = <String>{};
  Timer? _attente;
  int _recherches = 0;
  String? _enAjout;

  /// Pas d'annuaire sous trois lettres (chaque appel se paie), et pas à
  /// chaque lettre : un court temps après la dernière.
  void _chercherPartout(String texte) {
    _attente?.cancel();
    final chercher = widget.chercher;
    final q = texte.trim();
    if (chercher == null || q.length < 3) {
      if (_trouves.isNotEmpty) setState(() => _trouves = const []);
      return;
    }
    _attente = Timer(const Duration(milliseconds: 450), () async {
      final numero = ++_recherches;
      try {
        final lieux = await chercher(q);
        if (!mounted || numero != _recherches) return;
        setState(() => _trouves = lieux);
      } catch (e) {
        debugPrint('ChoixRestaurants: chercher : $e');
      }
    });
  }

  /// Un restaurant trouvé, touché : il devient un restaurant de la liste,
  /// coché.
  Future<void> _ajouterTrouve(LieuRestaurant lieu) async {
    final pour = widget.restaurantPour;
    if (pour == null || _enAjout != null) return;
    setState(() => _enAjout = lieu.cle);
    try {
      final r = await pour(lieu);
      if (!mounted) return;
      setState(() {
        _enAjout = null;
        _lieuxAjoutes.add(lieu.cle);
        if (_rang(r) < 0) _choisis.add(r);
        if (!_ajoutesDeLaRecherche.any(
          (x) => x.restaurantId == r.restaurantId,
        )) {
          _ajoutesDeLaRecherche.add(r);
        }
      });
    } catch (e) {
      debugPrint('ChoixRestaurants: ajouter : $e');
      if (!mounted) return;
      setState(() => _enAjout = null);
      afficherErreur(context);
    }
  }

  /// Un restaurant à cocher, le même en liste et sur la carte : sa photo,
  /// son nom, sa cuisine et sa ville, puis un rond (ou son rang, coché).
  Widget _ligne(RestaurantDeListe r) {
    final c = TablCouleurs.of(context);
    final rang = _rang(r);
    final detail = detailAdresse(r);
    return TablLigneFeuille(
      image: TablImageDeListe(imageAdresse(widget.adresses[r.restaurantId])),
      libelle: r.nom,
      detail: detail.isEmpty ? null : detail,
      fin: rang < 0
          ? Icon(Icons.radio_button_unchecked_rounded, color: c.texteIndication)
          : CircleAvatar(
              radius: 12,
              backgroundColor: c.accent,
              child: Text(
                '${rang + 1}',
                style: c.petit.copyWith(color: c.surAccent),
              ),
            ),
      onPresse: () => _basculer(r),
    );
  }

  /// Un restaurant trouvé ailleurs : son nom, sa ville, un « + ».
  Widget _ligneTrouvee(LieuRestaurant l) {
    final c = TablCouleurs.of(context);
    final detail = detailAdresse(
      RestaurantDeListe(
        restaurantId: '',
        nom: l.nom,
        ville: l.ville,
        categories: l.categories,
      ),
    );
    return TablLigneFeuille(
      image: const TablImageDeListe(null),
      libelle: l.nom,
      detail: detail.isEmpty ? null : detail,
      fin: _enAjout == l.cle
          ? const SizedBox.square(dimension: 22, child: TablChargementLune())
          : Icon(Icons.add_circle_outline_rounded, color: c.accent),
      onPresse: () => _ajouterTrouve(l),
    );
  }

  /// Coché : son rang dans l'ordre où on les a cochés ; sinon -1.
  int _rang(RestaurantDeListe r) =>
      _choisis.indexWhere((x) => x.restaurantId == r.restaurantId);

  void _basculer(RestaurantDeListe r) => setState(() {
    final rang = _rang(r);
    if (rang < 0) {
      _choisis.add(r);
    } else {
      _choisis.removeAt(rang);
    }
  });

  @override
  void dispose() {
    _attente?.cancel();
    _recherche.dispose();
    super.dispose();
  }

  Future<void> _valider() async {
    setState(() => _enCours = true);
    await widget.onValider(List.of(_choisis));
    if (mounted) setState(() => _enCours = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final q = normaliserPourRecherche(_q.trim());
    final affiches = [
      for (final r in [...widget.restaurants, ..._ajoutesDeLaRecherche])
        if (q.isEmpty ||
            _rang(r) >= 0 ||
            normaliserPourRecherche(
              '${r.nom} ${r.ville} ${nomVilleLisible(r.ville)}',
            ).contains(q))
          r,
    ];
    final connus = {for (final r in affiches) r.restaurantId};
    // Les autres restaurants trouvés : jamais un lieu personnel (il n'a pas
    // d'adresse), ni un restaurant déjà montré.
    final ailleurs = [
      for (final l in _trouves)
        if (l.genre == GenreLieu.restaurant &&
            !_lieuxAjoutes.contains(l.cle) &&
            (l.restaurantId == null || !connus.contains(l.restaurantId)))
          l,
    ];
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: TablTokens.espaceS),
            child: TablPoigneeFeuille(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              TablTokens.margeFeuille,
              0,
              TablTokens.margeFeuille,
              TablTokens.espaceXs,
            ),
            child: Text(widget.titre, style: c.titreFeuille),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              TablTokens.margeFeuille,
              TablTokens.espaceS,
              TablTokens.margeFeuille,
              TablTokens.espaceXs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TablBarreRecherche(
                    controleur: _recherche,
                    indication: tr.nomOuVille,
                    onChanged: (texte) {
                      setState(() => _q = texte);
                      _chercherPartout(texte);
                    },
                  ),
                ),
                if (lieuxDeListe(widget.restaurants).isNotEmpty) ...[
                  const SizedBox(width: TablTokens.espaceS),
                  TablBoutonCarte(
                    actif: _surLaCarte,
                    onPresse: () {
                      FocusScope.of(context).unfocus();
                      setState(() {
                        _surLaCarte = !_surLaCarte;
                        _touche = null;
                      });
                    },
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _surLaCarte && affiches.isNotEmpty
                ? _vueCarte(affiches)
                : affiches.isEmpty && ailleurs.isEmpty
                ? Center(
                    child: Text(
                      widget.restaurants.isEmpty && widget.chercher == null
                          ? tr.aucunRestaurantPourLInstant
                          : widget.chercher != null && _q.trim().length < 3
                          ? tr.chercherUnRestaurant
                          : tr.aucunRestaurantNeCorrespond,
                      style: c.detail,
                    ),
                  )
                : ListView(
                    children: [
                      for (final r in affiches) _ligne(r),
                      if (ailleurs.isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            TablTokens.margeFeuille,
                            TablTokens.espaceM,
                            TablTokens.margeFeuille,
                            TablTokens.espaceXs,
                          ),
                          child: Text(
                            tr.autresRestaurants,
                            style: c.detail.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        for (final l in ailleurs) _ligneTrouvee(l),
                      ],
                    ],
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              TablTokens.margeFeuille,
              TablTokens.espaceS,
              TablTokens.margeFeuille,
              TablTokens.espaceS,
            ),
            child: TablBouton(
              libelle: widget.libelleValider(_choisis.length),
              enCours: _enCours,
              onPresse: _choisis.isEmpty ? null : _valider,
            ),
          ),
        ],
      ),
    );
  }

  Widget _vueCarte(List<RestaurantDeListe> affiches) {
    final lieux = [
      for (final r in affiches)
        if (r.latitude != null && r.longitude != null)
          LieuRestaurant(
            nom: r.nom,
            ville: r.ville,
            restaurantId: r.restaurantId,
            latitude: r.latitude,
            longitude: r.longitude,
            categories: r.categories,
          ),
    ];
    final zone = zoneDesLieux(lieuxDeListe(affiches));
    if (zone == null) {
      return Center(
        child: Text(
          tr.aucunRestaurantNeCorrespond,
          style: TablCouleurs.of(context).detail,
        ),
      );
    }
    final touche = _touche;
    final carte = Stack(
      children: [
        Positioned.fill(
          child: LayoutBuilder(
            // Tous les restaurants dès l'ouverture, marges comprises (le
            // haut de la feuille, la carte du restaurant touché en bas).
            builder: (context, taille) => TablCarteMapbox(
              geojsonLieux: geojsonChoixLieux(
                lieux,
                cleChoisie: touche?.restaurantId,
              ),
              latitudeInitiale: (zone.sud + zone.nord) / 2,
              longitudeInitiale: (zone.ouest + zone.est) / 2,
              zoomInitial:
                  zoomPourVoir(
                    zone,
                    largeur: taille.maxWidth - 2 * TablTokens.espaceXl,
                    hauteur: taille.maxHeight - 180,
                  ) -
                  0.3,
              onTapLieu: (cle) => setState(() {
                _touche = affiches
                    .where((r) => r.restaurantId == cle)
                    .firstOrNull;
              }),
              onTapCarte: () => setState(() => _touche = null),
              onZoneVisible: (_, _, _, _, _) {},
              avecMaPosition: false,
              dansUneFeuille: true,
              entreeDouce: true,
              // Toujours blanche, comme le choix d'un restaurant pour un
              // moment (décision du 2026-12-03).
              clair: true,
            ),
          ),
        ),
        if (touche != null)
          Positioned(
            left: TablTokens.espaceS,
            right: TablTokens.espaceS,
            bottom: TablTokens.espaceS,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: TablCouleurs.of(context).fond,
                borderRadius: BorderRadius.circular(TablTokens.arrondiM),
                boxShadow: TablCouleurs.of(context).ombreCarte,
              ),
              child: Material(
                type: MaterialType.transparency,
                borderRadius: BorderRadius.circular(TablTokens.arrondiM),
                clipBehavior: Clip.antiAlias,
                child: _ligne(touche),
              ),
            ),
          ),
      ],
    );
    // Une carte aux coins arrondis, dans les marges de la feuille.
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TablTokens.margeFeuille,
        TablTokens.espaceXs,
        TablTokens.margeFeuille,
        0,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(TablTokens.arrondiL),
        child: carte,
      ),
    );
  }
}
