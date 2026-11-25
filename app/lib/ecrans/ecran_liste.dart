import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'feuille_nouvelle_liste.dart';

/// Ouvre la page d'un restaurant d'une liste, depuis cet écran.
typedef OuvrirRestaurantDeListe =
    Future<void> Function(BuildContext contexte, RestaurantDeListe restaurant);

/// Une liste de restaurants : son nom, ses restaurants numérotés (chacun
/// ouvre sa page), « Voir sur la carte ». La mienne se modifie (nom, qui
/// la voit, ordre, ajouts, retraits, suppression) ; celle d'un autre
/// s'enregistre. Un guide par ville ([EcranListe.guide]) se lit
/// seulement.
class EcranListe extends StatefulWidget {
  const EcranListe({
    super.key,
    required ListeRestaurants this.liste,
    required ListeService this.listeService,
    required this.mesRestaurants,
    required this.profilPrive,
    required this.onOuvrirRestaurant,
  }) : ville = null,
       restaurantsDuGuide = const [];

  const EcranListe.guide({
    super.key,
    required String this.ville,
    required List<RestaurantDeListe> restaurants,
    required this.onOuvrirRestaurant,
  }) : liste = null,
       listeService = null,
       mesRestaurants = const [],
       profilPrive = false,
       restaurantsDuGuide = restaurants;

  final ListeRestaurants? liste;
  final ListeService? listeService;

  /// Ceux qu'on peut ajouter à sa liste : où l'on est allé.
  final List<RestaurantDeListe> mesRestaurants;
  final bool profilPrive;
  final OuvrirRestaurantDeListe onOuvrirRestaurant;

  /// Le guide d'une ville : son nom et ses restaurants.
  final String? ville;
  final List<RestaurantDeListe> restaurantsDuGuide;

  @override
  State<EcranListe> createState() => _EcranListeState();
}

class _EcranListeState extends State<EcranListe> {
  late ListeRestaurants? _liste = widget.liste;
  bool _modification = false;
  bool _enCours = false;

  /// Ce qu'on modifie, enregistré à « Terminé ».
  final _nom = TextEditingController();
  late List<RestaurantDeListe> _brouillon;
  late bool _publique;

  @override
  void dispose() {
    _nom.dispose();
    super.dispose();
  }

  List<RestaurantDeListe> get _restaurants =>
      _liste?.restaurants ?? widget.restaurantsDuGuide;

  void _modifier() {
    final liste = _liste!;
    setState(() {
      _nom.text = liste.nom;
      _brouillon = List.of(liste.restaurants);
      _publique = liste.publique;
      _modification = true;
    });
  }

  Future<void> _terminer() async {
    final liste = _liste!;
    final nom = _nom.text.trim().isEmpty ? liste.nom : _nom.text.trim();
    final modifiee = liste.copierAvec(
      nom: nom,
      publique: _publique,
      restaurants: _brouillon,
    );
    setState(() => _enCours = true);
    try {
      await widget.listeService!.modifier(modifiee);
      if (!mounted) return;
      setState(() {
        _liste = modifiee;
        _modification = false;
      });
    } catch (e) {
      debugPrint('EcranListe: modifier : $e');
      if (mounted) afficherMessage(context, messageErreurGenerique);
    } finally {
      if (mounted) setState(() => _enCours = false);
    }
  }

  Future<void> _ajouter() async {
    final dedans = {for (final r in _brouillon) r.restaurantId};
    final ajoutes = await choisirRestaurantsListe(
      context,
      restaurants: [
        for (final r in widget.mesRestaurants)
          if (!dedans.contains(r.restaurantId)) r,
      ],
    );
    if (ajoutes == null || !mounted) return;
    setState(() => _brouillon = [..._brouillon, ...ajoutes]);
  }

  Future<void> _choisirVisibilite() async {
    final publique = await choisirVisibiliteListe(
      context,
      publique: _publique,
      profilPrive: widget.profilPrive,
    );
    if (publique != null && mounted) setState(() => _publique = publique);
  }

  Future<void> _supprimer() async {
    final liste = _liste!;
    final confirme = await showDialog<bool>(
      context: context,
      builder: (contexte) => AlertDialog(
        title: Text('Supprimer « ${liste.nom} » ?'),
        content: const Text('Les restaurants restent sur votre profil.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexte).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(contexte).pop(true),
            child: Text(
              'Supprimer',
              style: TextStyle(color: TablCouleurs.of(contexte).erreur),
            ),
          ),
        ],
      ),
    );
    if (confirme != true || !mounted) return;
    try {
      await widget.listeService!.supprimer(liste.id);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      debugPrint('EcranListe: supprimer : $e');
      if (mounted) afficherMessage(context, messageErreurGenerique);
    }
  }

  Future<void> _basculerEnregistree() async {
    final liste = _liste!;
    final enregistrer = !liste.enregistree;
    setState(() => _liste = liste.copierAvec(enregistree: enregistrer));
    try {
      await widget.listeService!.enregistrer(
        liste.id,
        enregistrer: enregistrer,
      );
    } catch (e) {
      debugPrint('EcranListe: enregistrer : $e');
      if (!mounted) return;
      setState(() => _liste = liste);
      afficherMessage(context, messageErreurGenerique);
    }
  }

  void _voirSurLaCarte() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _CarteListe(
          titre: _liste?.nom ?? widget.ville!,
          restaurants: _restaurants,
          onOuvrirRestaurant: widget.onOuvrirRestaurant,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final liste = _liste;
    final restaurants = _modification ? _brouillon : _restaurants;
    final surLaCarte = lieuxDeListe(_restaurants).isNotEmpty;
    final meta = liste == null
        ? '${restaurants.length} '
              '${restaurants.length > 1 ? 'adresses' : 'adresse'}'
        : [
            if (!liste.estAMoi) 'Liste de ${liste.auteurPseudo}',
            liste.resume,
            if (liste.estAMoi)
              libelleVisibiliteListe(
                publique: liste.publique,
                profilPrive: widget.profilPrive,
              ),
          ].join(' · ');
    return Scaffold(
      backgroundColor: c.fond,
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  TablTokens.espaceS,
                  TablTokens.espaceXs,
                  TablTokens.espaceS,
                  0,
                ),
                child: Row(
                  children: [
                    TablBoutonRetour(
                      onPresse: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    if (liste != null && liste.estAMoi)
                      _modification
                          ? TablPetitBouton(
                              libelle: 'Terminé',
                              plein: true,
                              onPresse: _enCours ? null : _terminer,
                            )
                          : TablPetitBouton(
                              libelle: 'Modifier',
                              onPresse: _modifier,
                            ),
                    if (liste != null && !liste.estAMoi)
                      TablPetitBouton(
                        libelle: liste.enregistree
                            ? 'Enregistrée'
                            : 'Enregistrer',
                        plein: !liste.enregistree,
                        onPresse: _basculerEnregistree,
                      ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  TablTokens.margeEcran,
                  TablTokens.espaceM,
                  TablTokens.margeEcran,
                  TablTokens.espaceS,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_modification)
                      TablChampTexte(
                        libelle: 'Nom',
                        controleur: _nom,
                        longueurMax: longueurMaxNomListe,
                      )
                    else
                      Text(liste?.nom ?? widget.ville!, style: c.titreAccueil),
                    const SizedBox(height: TablTokens.espaceXs),
                    if (!_modification) Text(meta, style: c.detail),
                    if (!_modification &&
                        (liste?.description ?? '').isNotEmpty) ...[
                      const SizedBox(height: TablTokens.espaceS),
                      Text(liste!.description!, style: c.corps),
                    ],
                    if (!_modification && surLaCarte) ...[
                      const SizedBox(height: TablTokens.espaceM),
                      TablBouton(
                        libelle: 'Voir sur la carte',
                        icone: Icons.map_outlined,
                        secondaire: true,
                        onPresse: _voirSurLaCarte,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (_modification)
              SliverToBoxAdapter(
                child: TablLigneFeuille(
                  icone: _publique
                      ? Icons.public_rounded
                      : Icons.lock_outline_rounded,
                  libelle: 'Qui peut voir ?',
                  detail: libelleVisibiliteListe(
                    publique: _publique,
                    profilPrive: widget.profilPrive,
                  ),
                  fin: Icon(Icons.chevron_right_rounded, color: c.texteDetail),
                  onPresse: _choisirVisibilite,
                ),
              ),
            if (restaurants.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(TablTokens.espaceXl),
                  child: Text(
                    'Aucun restaurant dans cette liste.',
                    textAlign: TextAlign.center,
                    style: c.corps.copyWith(color: c.texteDetail),
                  ),
                ),
              ),
            SliverList.builder(
              itemCount: restaurants.length,
              itemBuilder: (context, i) {
                final r = restaurants[i];
                return TablLigneListe(
                  key: ValueKey(r.restaurantId),
                  rang: i + 1,
                  nom: r.nom,
                  ville: r.ville,
                  onPresse: _modification
                      ? null
                      : () => widget.onOuvrirRestaurant(context, r),
                  onMonter: !_modification || i == 0
                      ? null
                      : () => setState(() {
                          _brouillon
                            ..removeAt(i)
                            ..insert(i - 1, r);
                        }),
                  onRetirer: !_modification
                      ? null
                      : () => setState(() => _brouillon.removeAt(i)),
                );
              },
            ),
            if (_modification)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TablTokens.margeEcran,
                    TablTokens.espaceM,
                    TablTokens.margeEcran,
                    0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TablBouton(
                        libelle: 'Ajouter des restaurants',
                        icone: Icons.add_rounded,
                        secondaire: true,
                        onPresse: _ajouter,
                      ),
                      TextButton(
                        onPressed: _supprimer,
                        child: Text(
                          'Supprimer la liste',
                          style: c.detail.copyWith(color: c.erreur),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SliverToBoxAdapter(
              child: SizedBox(height: TablTokens.espaceXxl),
            ),
          ],
        ),
      ),
    );
  }
}

/// « Voir sur la carte » : les restaurants de la liste, cadrés ; en
/// toucher un ouvre sa page.
class _CarteListe extends StatefulWidget {
  const _CarteListe({
    required this.titre,
    required this.restaurants,
    required this.onOuvrirRestaurant,
  });

  final String titre;
  final List<RestaurantDeListe> restaurants;
  final OuvrirRestaurantDeListe onOuvrirRestaurant;

  @override
  State<_CarteListe> createState() => _CarteListeState();
}

class _CarteListeState extends State<_CarteListe> {
  final _controleur = ControleurCarte();
  late final _lieux = lieuxDeListe(widget.restaurants);
  bool _cadree = false;

  void _cadrer() {
    if (_cadree || _lieux.isEmpty) return;
    _cadree = true;
    final lats = _lieux.map((l) => l.latitude);
    final lons = _lieux.map((l) => l.longitude);
    _controleur.cadrer(
      sud: lats.reduce(math.min),
      nord: lats.reduce(math.max),
      ouest: lons.reduce(math.min),
      est: lons.reduce(math.max),
      haut: MediaQuery.paddingOf(context).top + 64,
      bas: 40,
    );
  }

  void _toucher(String cle) {
    for (final r in widget.restaurants) {
      if (r.restaurantId == cle) {
        widget.onOuvrirRestaurant(context, r);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final premier = _lieux.first;
    return Scaffold(
      backgroundColor: c.fond,
      body: Stack(
        children: [
          Positioned.fill(
            child: TablCarteMapbox(
              geojsonLieux: geojsonLieux(_lieux),
              latitudeInitiale: premier.latitude,
              longitudeInitiale: premier.longitude,
              zoomInitial: 12,
              avecMaPosition: false,
              clair: !c.estSombre,
              controleur: _controleur,
              onTapLieu: _toucher,
              onZoneVisible: (_, _, _, _, _) => _cadrer(),
            ),
          ),
          Positioned(
            left: TablTokens.espaceM,
            right: TablTokens.espaceM,
            top: MediaQuery.paddingOf(context).top + TablTokens.espaceS,
            child: Row(
              children: [
                TablBoutonVerre(
                  icone: Icons.arrow_back_rounded,
                  libelle: 'Retour',
                  onPresse: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: TablTokens.espaceS),
                Flexible(
                  child: TablVerre(
                    padding: const EdgeInsets.symmetric(
                      horizontal: TablTokens.espaceM,
                      vertical: 12,
                    ),
                    child: Text(
                      widget.titre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: c.nom,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
