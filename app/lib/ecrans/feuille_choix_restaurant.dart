import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'recherche_lieu_en_direct.dart';

/// « Quel restaurant ? » pour un souvenir ou un moment : ceux près des
/// [endroits] d'abord — ceux des photos, ou là où l'on est, selon
/// [repere] — (un par liste de [prochesParEndroit]), en liste ou sur la
/// carte, ses lieux personnels (« Mes lieux »), la recherche au fil de
/// la frappe — triée autour des endroits, sinon du téléphone
/// ([positionService]) —, la saisie à la main en dernier recours, ou un
/// nouveau lieu personnel. `null` : fermée sans choisir.
///
/// Un restaurant saisi à la main n'a de position que si on place
/// soi-même son épingle sur la carte : jamais celle du téléphone.
Future<LieuRestaurant?> choisirRestaurant(
  BuildContext context, {
  required RechercheLieuService? rechercheLieuService,
  required PositionService? positionService,
  List<Coordonnees> endroits = const [],
  List<List<LieuRestaurant>> prochesParEndroit = const [],
  RepereDistance repere = RepereDistance.photo,
  LieuRestaurant? choisi,
}) {
  final c = TablCouleurs.of(context);
  return showModalBottomSheet<LieuRestaurant>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.plein,
    showDragHandle: true,
    builder: (_) => _FeuilleRestaurant(
      rechercheLieuService: rechercheLieuService,
      positionService: endroits.isNotEmpty
          ? PositionFixe(endroits.first)
          : positionService,
      endroits: endroits,
      prochesParEndroit: prochesParEndroit,
      repere: repere,
      choisi: choisi,
    ),
  );
}

class _FeuilleRestaurant extends StatefulWidget {
  const _FeuilleRestaurant({
    required this.rechercheLieuService,
    required this.positionService,
    required this.endroits,
    required this.prochesParEndroit,
    required this.repere,
    required this.choisi,
  });

  final RechercheLieuService? rechercheLieuService;
  final PositionService? positionService;

  /// Les endroits des photos (ou là où l'on est), le principal
  /// d'abord ; vide sans position.
  final List<Coordonnees> endroits;
  final List<List<LieuRestaurant>> prochesParEndroit;
  final RepereDistance repere;

  /// Celui déjà choisi, qui ressort sur la carte.
  final LieuRestaurant? choisi;

  /// S'ouvre sur « Créer un lieu personnel ».

  @override
  State<_FeuilleRestaurant> createState() => _FeuilleRestaurantState();
}

class _FeuilleRestaurantState extends State<_FeuilleRestaurant>
    with RechercheLieuEnDirect<_FeuilleRestaurant> {
  @override
  RechercheLieuService? get rechercheLieuService => widget.rechercheLieuService;

  @override
  PositionService? get positionService => widget.positionService;

  late bool _aLaMain = widget.rechercheLieuService == null;
  final _nom = TextEditingController();
  final _ville = TextEditingController();
  String? _erreurNom;
  String? _erreurVille;

  /// L'épingle du restaurant saisi à la main, placée par soi-même ;
  /// `null` : il n'ira sur aucune carte.
  Coordonnees? _epingle;

  /// « Créer un lieu personnel » : seulement un nom.
  bool _nouveauLieuPersonnel = false;
  final _nomLieuPersonnel = TextEditingController();
  String? _erreurLieuPersonnel;

  /// Mes lieux personnels, jamais proposés par la recherche.
  List<LieuRestaurant> _mesLieux = const [];

  bool _surLaCarte = false;

  @override
  void initState() {
    super.initState();
    _chargerMesLieux();
  }

  Future<void> _chargerMesLieux() async {
    try {
      final mesLieux = await widget.rechercheLieuService?.mesLieuxPersonnels();
      if (mounted && mesLieux != null) setState(() => _mesLieux = mesLieux);
    } catch (e) {
      debugPrint('choisirRestaurant: mes lieux : $e');
    }
  }

  @override
  void dispose() {
    _nom.dispose();
    _ville.dispose();
    _nomLieuPersonnel.dispose();
    super.dispose();
  }

  void _creerUnLieuPersonnel() => setState(() {
    _nouveauLieuPersonnel = true;
    _surLaCarte = false;
    if (_nomLieuPersonnel.text.isEmpty) {
      _nomLieuPersonnel.text = recherche.text.trim();
    }
  });

  void _validerLieuPersonnel() {
    final nom = _nomLieuPersonnel.text.trim();
    final erreur = erreurNomLieuPersonnel(nom);
    setState(() => _erreurLieuPersonnel = erreur);
    if (erreur != null) return;
    // Le même nom qu'un de ses lieux : c'est lui.
    final existant = _mesLieux.where(
      (l) => normaliserPourRecherche(l.nom) == normaliserPourRecherche(nom),
    );
    Navigator.of(
      context,
    ).pop(existant.firstOrNull ?? LieuRestaurant.personnel(nom: nom));
  }

  /// Sa distance à l'endroit le plus proche, quand il y en a.
  LieuRestaurant _aDistance(LieuRestaurant lieu) => widget.endroits.isEmpty
      ? lieu
      : aDistanceDesEndroits(lieu, widget.endroits);

  String _detail(LieuRestaurant lieu) => detailLieuSouvenir(
    lieu,
    repere: widget.endroits.isEmpty ? null : widget.repere,
  );

  void _passerALaMain() => setState(() {
    _aLaMain = true;
    if (_nom.text.isEmpty) _nom.text = recherche.text;
  });

  void _validerALaMain() {
    final erreurNom = ValidationSouvenir.nomRestaurant(_nom.text);
    final erreurVille = ValidationSouvenir.ville(_ville.text);
    setState(() {
      _erreurNom = erreurNom;
      _erreurVille = erreurVille;
    });
    if (erreurNom != null || erreurVille != null) return;
    // La position, seulement si on a placé l'épingle : celle du téléphone
    // pourrait être chez soi.
    Navigator.of(context).pop(
      LieuRestaurant.manuel(
        nom: _nom.text.trim(),
        ville: _ville.text.trim(),
        latitude: _epingle?.latitude,
        longitude: _epingle?.longitude,
      ),
    );
  }

  Future<void> _placerEpingle() async {
    FocusScope.of(context).unfocus();
    // Là où l'épingle est déjà, sinon comme la carte des restaurants :
    // les photos, puis là où l'on est (attendu un instant), jamais
    // Bruxelles parce que la position n'est pas encore arrivée.
    final depart =
        _epingle ??
        await departChoixSurCarte(
          endroits: widget.endroits,
          position: position,
          positionService: positionService,
        );
    if (!mounted) return;
    final placee = await placerEpingle(
      context,
      nom: _nom.text,
      depart: depart,
      reperes: widget.endroits,
    );
    if (placee != null && mounted) setState(() => _epingle = placee);
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final hauteur = MediaQuery.sizeOf(context).height * 0.85;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SizedBox(
        height: hauteur,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TablTokens.margeFeuille,
                0,
                TablTokens.margeFeuille,
                TablTokens.espaceM,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Quel restaurant ?', style: c.titreEcran),
                  ),
                  if (!_aLaMain && !_nouveauLieuPersonnel)
                    TablSegmentModeCarte(
                      options: const ['Liste', 'Carte'],
                      selectionne: _surLaCarte ? 1 : 0,
                      onSelection: (i) {
                        FocusScope.of(context).unfocus();
                        setState(() => _surLaCarte = i == 1);
                      },
                    ),
                ],
              ),
            ),
            // De la liste à la carte (et retour) : un fondu, la carte
            // entre ensuite en douceur.
            Expanded(
              child: AnimatedSwitcher(
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (enfant, animation) => FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.97, end: 1.0).animate(animation),
                    child: enfant,
                  ),
                ),
                child: KeyedSubtree(
                  key: ValueKey(
                    _nouveauLieuPersonnel
                        ? 'lieu-personnel'
                        : _aLaMain
                        ? 'a-la-main'
                        : _surLaCarte
                        ? 'carte'
                        : 'liste',
                  ),
                  child: _nouveauLieuPersonnel
                      ? _vueLieuPersonnel()
                      : _aLaMain
                      ? _vueALaMain()
                      : _surLaCarte
                      ? _vueCarte()
                      : _vueListe(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _vueALaMain() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        TablTokens.margeFeuille,
        0,
        TablTokens.margeFeuille,
        TablTokens.espaceL,
      ),
      children: [
        TablChampTexte(
          libelle: 'Restaurant',
          controleur: _nom,
          longueurMax: longueurMaxNomLieu,
          indication: 'Le Comptoir',
          erreur: _erreurNom,
        ),
        const SizedBox(height: TablTokens.espaceM),
        TablChampTexte(
          libelle: 'Ville',
          controleur: _ville,
          longueurMax: longueurMaxVille,
          indication: 'Paris',
          erreur: _erreurVille,
          actionClavier: TextInputAction.done,
          onSoumis: (_) => _validerALaMain(),
        ),
        const SizedBox(height: TablTokens.espaceM),
        Text(
          _epingle == null
              ? 'Facultatif : sans épingle, il n\'apparaît sur aucune carte.'
              : 'Ce lieu sera visible sur la carte par vos abonnés.',
          style: TablCouleurs.of(context).detail,
        ),
        Wrap(
          children: [
            TablBoutonTexte(
              libelle: _epingle == null
                  ? 'Placer sur la carte'
                  : 'Déplacer l\'épingle',
              onPresse: _placerEpingle,
            ),
            if (_epingle != null)
              TablBoutonTexte(
                libelle: 'Retirer l\'épingle',
                onPresse: () => setState(() => _epingle = null),
              ),
          ],
        ),
        const SizedBox(height: TablTokens.espaceM),
        TablBouton(libelle: 'Valider', onPresse: _validerALaMain),
      ],
    );
  }

  Widget _vueLieuPersonnel() {
    final c = TablCouleurs.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        TablTokens.margeFeuille,
        0,
        TablTokens.margeFeuille,
        TablTokens.espaceL,
      ),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 1),
              child: Icon(
                Icons.lock_outline_rounded,
                size: 15,
                color: c.texteDetail,
              ),
            ),
            const SizedBox(width: TablTokens.espaceS),
            Expanded(
              child: Text(
                'Un lieu à vous, comme « Chez mes parents ». Seul son nom '
                'apparaît sur vos souvenirs : jamais d\'adresse ni de '
                'position, et personne d\'autre ne le retrouve.',
                style: c.detail,
              ),
            ),
          ],
        ),
        const SizedBox(height: TablTokens.espaceM),
        TablChampTexte(
          libelle: 'Nom du lieu',
          controleur: _nomLieuPersonnel,
          longueurMax: longueurMaxNomLieu,
          indication: 'Chez mes parents',
          erreur: _erreurLieuPersonnel,
          actionClavier: TextInputAction.done,
          onSoumis: (_) => _validerLieuPersonnel(),
        ),
        const SizedBox(height: TablTokens.espaceL),
        TablBouton(libelle: 'Créer ce lieu', onPresse: _validerLieuPersonnel),
      ],
    );
  }

  Widget _vueListe() {
    final c = TablCouleurs.of(context);
    final aCherche = recherche.text.trim().length >= 2;
    final texte = normaliserPourRecherche(recherche.text.trim());
    final mesLieux = aCherche
        ? [
            for (final l in _mesLieux)
              if (normaliserPourRecherche(l.nom).contains(texte)) l,
          ]
        : _mesLieux;
    Widget section(String titre) => Padding(
      padding: const EdgeInsets.only(top: TablTokens.espaceM),
      child: Text(titre, style: c.rubrique),
    );
    Widget ligne(LieuRestaurant lieu) => TablLigneSuggestionLieu(
      nom: lieu.nom,
      description: _detail(lieu),
      onSelection: () => Navigator.of(context).pop(lieu),
    );
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        TablTokens.margeFeuille,
        0,
        TablTokens.margeFeuille,
        TablTokens.espaceL,
      ),
      children: [
        TablChampTexte(
          libelle: '',
          controleur: recherche,
          indication: 'Chercher un restaurant',
          longueurMax: null,
          iconePrefixe: Icons.search_rounded,
          onChanged: (texte) {
            setState(() {});
            rechercherAvecAttente(texte);
          },
        ),
        if (rechercheEnCours)
          LinearProgressIndicator(
            minHeight: 2,
            backgroundColor: Colors.transparent,
          ),
        if (aCherche && mesLieux.isNotEmpty) ...[
          section('MES LIEUX'),
          for (final lieu in mesLieux) ligne(lieu),
        ],
        if (aCherche) ...[
          for (final lieu in suggestions) ligne(_aDistance(lieu)),
          if (!rechercheEnCours && suggestions.isEmpty && mesLieux.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: TablTokens.espaceM),
              child: Text('Aucun restaurant trouvé.', style: c.detail),
            ),
        ] else
          for (var i = 0; i < widget.prochesParEndroit.length; i++)
            if (widget.prochesParEndroit[i].isNotEmpty) ...[
              section(switch ((widget.repere, i)) {
                (RepereDistance.vous, _) => 'PRÈS DE VOUS',
                (_, 0) => 'PRÈS DE VOS PHOTOS',
                _ => 'PRÈS D\'UNE AUTRE PHOTO',
              }),
              for (final lieu in widget.prochesParEndroit[i]) ligne(lieu),
            ],
        if (!aCherche && mesLieux.isNotEmpty) ...[
          section('MES LIEUX'),
          for (final lieu in mesLieux) ligne(lieu),
        ],
        const SizedBox(height: TablTokens.espaceS),
        TablBoutonTexte(
          libelle: 'Je ne trouve pas mon restaurant',
          onPresse: _passerALaMain,
        ),
        TablBoutonTexte(
          libelle: 'Créer un lieu personnel',
          onPresse: _creerUnLieuPersonnel,
        ),
      ],
    );
  }

  Widget _vueCarte() => CarteChoixRestaurant(
    rechercheLieuService: widget.rechercheLieuService,
    position: position,
    positionService: widget.positionService,
    endroits: widget.endroits,
    prochesParEndroit: widget.prochesParEndroit,
    repere: widget.repere,
    choisi: widget.choisi,
    onChoisir: (lieu) => Navigator.of(context).pop(lieu),
  );
}

/// Choisir un restaurant en le touchant sur une carte, dans une feuille
/// à part (« Où et quand ») : la même carte que « Quel restaurant ? ».
/// `null` : fermée sans choisir.
Future<LieuRestaurant?> choisirSurLaCarte(
  BuildContext context, {
  required RechercheLieuService? rechercheLieuService,
  required Coordonnees? position,
  required PositionService? positionService,
  List<Coordonnees> endroits = const [],
  List<List<LieuRestaurant>> prochesParEndroit = const [],
  RepereDistance repere = RepereDistance.photo,
  LieuRestaurant? choisi,
}) => _feuilleCarte<LieuRestaurant>(
  context,
  (contexteFeuille) => CarteChoixRestaurant(
    rechercheLieuService: rechercheLieuService,
    position: position,
    positionService: positionService,
    endroits: endroits,
    prochesParEndroit: prochesParEndroit,
    repere: repere,
    choisi: choisi,
    onChoisir: (lieu) => Navigator.of(contexteFeuille).pop(lieu),
  ),
);

/// Une feuille presque plein écran qui n'est qu'une carte : la carte
/// prend les gestes (glisser vers le bas ne la ferme pas), d'où le
/// bouton retour en haut à gauche. Elle monte en douceur, un peu plus
/// lentement qu'une feuille ordinaire, et la carte y entre ensuite.
Future<T?> _feuilleCarte<T>(
  BuildContext context,
  Widget Function(BuildContext contexteFeuille) carte,
) {
  final c = TablCouleurs.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.plein,
    showDragHandle: true,
    sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            reverseDuration: Duration(milliseconds: 260),
            reverseCurve: Curves.easeInCubic,
          ),
    builder: (contexteFeuille) => SizedBox(
      height: MediaQuery.sizeOf(contexteFeuille).height * 0.85,
      child: Stack(
        children: [
          Positioned.fill(child: carte(contexteFeuille)),
          Positioned(
            top: TablTokens.espaceM,
            left: TablTokens.espaceM,
            child: TablBoutonRetour(
              onPresse: () => Navigator.of(contexteFeuille).pop(),
            ),
          ),
        ],
      ),
    ),
  );
}

/// La carte où l'on touche un restaurant, puis « Choisir ce
/// restaurant » ([onChoisir]) : ceux près des [endroits] (un par liste
/// de [prochesParEndroit]), puis ceux de la zone regardée, chargés comme
/// l'Explorer ([ChoixSurCarte]). Les endroits des photos y sont des ronds
/// blancs ; [choisi], s'il y en a un, ressort.
class CarteChoixRestaurant extends StatefulWidget {
  const CarteChoixRestaurant({
    super.key,
    required this.rechercheLieuService,
    required this.position,
    required this.positionService,
    required this.endroits,
    required this.prochesParEndroit,
    required this.repere,
    required this.choisi,
    required this.onChoisir,
  });

  final RechercheLieuService? rechercheLieuService;

  /// Là où l'on est, si on le sait déjà ; sinon demandé à
  /// [positionService] : la carte s'ouvre là ([departChoixSurCarte]).
  final Coordonnees? position;
  final PositionService? positionService;
  final List<Coordonnees> endroits;
  final List<List<LieuRestaurant>> prochesParEndroit;
  final RepereDistance repere;
  final LieuRestaurant? choisi;
  final ValueChanged<LieuRestaurant> onChoisir;

  @override
  State<CarteChoixRestaurant> createState() => _CarteChoixRestaurantState();
}

class _CarteChoixRestaurantState extends State<CarteChoixRestaurant> {
  /// Ce que la carte montre et quand elle le demande, comme l'Explorer.
  late final _choix = ChoixSurCarte(
    recherche: widget.rechercheLieuService,
    endroits: widget.endroits,
    proches: [for (final proches in widget.prochesParEndroit) ...proches],
    choisi: widget.choisi,
  );

  /// Là où la carte s'ouvre ; `null` le court instant où l'on attend la
  /// position du téléphone.
  Coordonnees? _centre;

  /// La feuille posée (ou le fondu depuis la liste fini) : la carte peut
  /// se créer. Créée pendant le mouvement, elle le figeait un instant (la
  /// feuille sautait en haut au lieu de monter).
  bool _posee = false;

  @override
  void initState() {
    super.initState();
    final depart = departChoixSurCarte(
      endroits: widget.endroits,
      position: widget.position,
      positionService: widget.positionService,
      lieux: [
        ?widget.choisi,
        for (final proches in widget.prochesParEndroit) ...proches,
      ],
    );
    if (depart is Future<Coordonnees>) {
      depart.then((centre) {
        if (mounted) setState(() => _centre = centre);
      });
    } else {
      _centre = depart;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _apresLeMouvement(context);
      if (mounted) setState(() => _posee = true);
    });
  }

  @override
  void dispose() {
    _choix.dispose();
    super.dispose();
  }

  String _detail(LieuRestaurant lieu) => detailLieuSouvenir(
    lieu,
    repere: widget.endroits.isEmpty ? null : widget.repere,
  );

  @override
  Widget build(BuildContext context) {
    final centre = _centre;
    // En attendant la position : le fond de la carte, puis la carte en
    // fondu par-dessus (elle-même entre en douceur).
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 250),
      child: centre == null || !_posee
          ? ColoredBox(
              key: const ValueKey('attente'),
              color: PaletteExplorer.charte.attenteCarte,
              // La roue seulement si l'on attend la position : pendant le
              // mouvement, le fond seul.
              child: centre == null
                  ? const Center(child: CircularProgressIndicator())
                  : null,
            )
          : KeyedSubtree(key: const ValueKey('carte'), child: _carte(centre)),
    );
  }

  Widget _carte(Coordonnees centre) {
    return ListenableBuilder(
      listenable: _choix,
      builder: (context, _) {
        final touche = _choix.touche;
        return Stack(
          children: [
            Positioned.fill(
              child: TablCarteMapbox(
                geojsonLieux: geojsonChoixLieux(
                  _choix.lieux,
                  groupes: _choix.groupes,
                  reperes: widget.endroits,
                  cleChoisie: touche?.cle,
                ),
                latitudeInitiale: centre.latitude,
                longitudeInitiale: centre.longitude,
                // Quelques rues : les noms autour de soi, les rues
                // serrées en bulles.
                zoomInitial: 17,
                onTapLieu: _choix.toucherLieu,
                onTapCarte: _choix.toucherCarte,
                onZoneVisible: (sud, ouest, nord, est, zoom) => _choix.voirZone(
                  ZoneCarte(sud: sud, ouest: ouest, nord: nord, est: est),
                  zoom,
                ),
                avecMaPosition: widget.endroits.isEmpty,
                dansUneFeuille: true,
                entreeDouce: true,
                // Toujours blanche, même l'app en sombre (décision du
                // 2026-12-03).
                clair: true,
              ),
            ),
            // Une demande en route : un fil en haut, la carte reste
            // utilisable.
            if (_choix.chargement)
              const Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: LinearProgressIndicator(minHeight: 2),
              ),
            if (touche == null)
              Positioned(
                left: TablTokens.espaceM,
                right: TablTokens.espaceM,
                bottom: TablTokens.espaceL,
                child: Center(
                  child: _choix.tropLoin
                      ? const TablPiluleVerre(
                          icone: Icons.zoom_in_rounded,
                          libelle: 'Rapprochez-vous pour voir les restaurants',
                        )
                      : widget.endroits.isNotEmpty
                      ? TablPiluleVerre(
                          icone: Icons.circle_outlined,
                          libelle: widget.repere == RepereDistance.vous
                              ? 'Rond blanc : là où vous êtes'
                              : widget.endroits.length > 1
                              ? 'Ronds blancs : les endroits de vos photos'
                              : 'Rond blanc : l\'endroit de vos photos',
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            if (touche != null)
              Positioned(
                left: TablTokens.espaceM,
                right: TablTokens.espaceM,
                bottom: TablTokens.espaceL,
                child: TablCarteChoixLieu(
                  nom: touche.nom,
                  detail: _detail(touche),
                  libelleBouton: 'Choisir ce restaurant',
                  onChoisir: () => widget.onChoisir(touche),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Placer soi-même un restaurant qui n'est pas dans Tabl : une carte,
/// l'épingle fixe au centre, on déplace la carte dessous (les [reperes] :
/// les endroits des photos). Seule façon de donner une position à un lieu
/// saisi à la main : jamais celle du téléphone. `null` : rien de placé.
Future<Coordonnees?> placerEpingle(
  BuildContext context, {
  required String nom,
  required Coordonnees depart,
  List<Coordonnees> reperes = const [],
}) {
  // Le centre après le dernier déplacement (gardé hors de la construction).
  Coordonnees? centre;
  final titre = nom.trim();
  return _feuilleCarte<Coordonnees>(
    context,
    (contexteFeuille) => Stack(
      children: [
        Positioned.fill(
          child: _ApresLeMouvement(
            carte: () => TablCarteMapbox(
              geojsonLieux: geojsonChoixLieux(
                const <LieuRestaurant>[],
                reperes: reperes,
              ),
              latitudeInitiale: depart.latitude,
              longitudeInitiale: depart.longitude,
              zoomInitial: 17,
              onTapLieu: (_) {},
              onZoneVisible: (sud, ouest, nord, est, _) => centre = (
                latitude: (sud + nord) / 2,
                longitude: (ouest + est) / 2,
              ),
              avecMaPosition: reperes.isEmpty,
              dansUneFeuille: true,
              entreeDouce: true,
              // Blanche, comme la carte où l'on choisit un restaurant.
              clair: true,
            ),
          ),
        ),
        const Positioned.fill(child: TablEpingleCentre()),
        Positioned(
          left: TablTokens.espaceM,
          right: TablTokens.espaceM,
          bottom: TablTokens.espaceL,
          child: TablCarteChoixLieu(
            nom: titre.isEmpty ? 'Votre restaurant' : titre,
            detail: 'Ce lieu sera visible sur la carte par vos abonnés.',
            libelleBouton: 'Placer ici',
            onChoisir: () =>
                Navigator.of(contexteFeuille).pop(centre ?? depart),
          ),
        ),
      ],
    ),
  );
}

/// Attend la fin du mouvement qui amène la carte : la feuille qui monte
/// (l'animation de sa route), ou le fondu depuis la liste — au moins le
/// temps de celui-ci. Rien à attendre quand on a réduit les animations.
Future<void> _apresLeMouvement(BuildContext context) async {
  if (MediaQuery.disableAnimationsOf(context)) return;
  final animation = ModalRoute.of(context)?.animation;
  final fondu = Future<void>.delayed(const Duration(milliseconds: 340));
  if (animation != null && !animation.isCompleted) {
    final posee = Completer<void>();
    void suivre(AnimationStatus statut) {
      if (statut != AnimationStatus.forward && !posee.isCompleted) {
        posee.complete();
      }
    }

    animation.addStatusListener(suivre);
    await Future.wait([posee.future, fondu]);
    animation.removeStatusListener(suivre);
  } else {
    await fondu;
  }
}

/// La carte de l'épingle, créée une fois la feuille posée (voir
/// [_apresLeMouvement]) ; le fond de la carte en attendant.
class _ApresLeMouvement extends StatefulWidget {
  const _ApresLeMouvement({required this.carte});

  final Widget Function() carte;

  @override
  State<_ApresLeMouvement> createState() => _ApresLeMouvementState();
}

class _ApresLeMouvementState extends State<_ApresLeMouvement> {
  bool _posee = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _apresLeMouvement(context);
      if (mounted) setState(() => _posee = true);
    });
  }

  @override
  Widget build(BuildContext context) => _posee
      ? widget.carte()
      : ColoredBox(color: PaletteExplorer.charte.attenteCarte);
}
