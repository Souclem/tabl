import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import 'feuille_choix_restaurant.dart';
import 'recherche_lieu_en_direct.dart';

import '../l10n/textes.dart';

/// « Où » : le lieu du repas (2026-12-07 : le jour et le repas se
/// changent en touchant la date, en haut de l'écran).
///
/// Tout se passe dans la feuille, sans bouton « OK » (2026-12-04) : un
/// lieu choisi la ferme aussitôt. Le restaurant d'abord : le plus probable
/// (d'après les photos, sinon là où l'on est) arrive déjà coché, dans une
/// liste qui défile ; toucher une ligne le choisit. La recherche cherche
/// au fil de la frappe — un restaurant, ou une ville, un quartier à voir
/// sur la carte — et « Pas dans Tabl ? », en tête, laisse l'écrire (et
/// placer soi-même son épingle). La carte, entre la recherche et la
/// maison : elle prend la place de la liste, la recherche reste au-dessus
/// (2026-12-08), et l'on y touche le restaurant.
/// Pour le reste, la maison à droite de la recherche : la feuille se
/// réchauffe (en fondu) et la recherche devient un champ « Chez qui, ou
/// où ? ». On y écrit ce qu'on veut (« Chez Mamie », « Au bord du lac »),
/// ou on touche une suggestion qui l'écrit : Chez moi, les personnes que
/// je suis (« Chez @martin » ; [personnesSuivies], celles de
/// [prioritairesIds] d'abord), mes lieux, pique-nique… Écrire filtre les
/// suggestions. Hors restaurant, rien n'est jamais localisé.
///
/// La feuille s'ouvre à mi-hauteur, côté restaurant comme côté maison
/// (2026-12-07) ; côté restaurant, on la tire vers le haut pour voir plus
/// de la liste, et elle monte d'elle-même quand on cherche.
///
/// Fermée autrement (glissée, touchée à côté), elle garde ce qui a changé.
/// `null` : rien n'a changé.
///
/// [ouvrirFeuilleRestaurantAvantDePublier] : la même, au toucher de
/// « Publier » quand le lieu manque.
Future<LieuRestaurant?> ouvrirFeuilleOuEtQuand(
  BuildContext context, {
  required LieuRestaurant? lieu,
  required List<Coordonnees> endroits,
  required List<List<LieuRestaurant>> prochesParEndroit,
  required RepereDistance repere,
  required RechercheLieuService? rechercheLieuService,
  required PositionService? positionService,
  Future<List<ProfilPublic>>? personnesSuivies,
  Set<String> prioritairesIds = const {},
}) {
  // Ce qu'elle laisse en se fermant sans choix d'un lieu.
  LieuRestaurant? enPartant;
  return showModalBottomSheet<LieuRestaurant>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: TablSurPhoto.voileFeuille,
    builder: (_) => _FeuilleOuEtQuand(
      onQuitter: (lieu) => enPartant = lieu,
      lieu: lieu,
      endroits: endroits,
      prochesParEndroit: prochesParEndroit,
      repere: repere,
      rechercheLieuService: rechercheLieuService,
      positionService: positionService,
      personnesSuivies: personnesSuivies,
      prioritairesIds: prioritairesIds,
    ),
  ).then((choisi) => choisi ?? enPartant);
}

/// « Publier » touché sans lieu (retours des testeurs, 2026-12-22) : la
/// même feuille, avec ses restaurants proches, sa carte, sa recherche et
/// sa maison, mais un lieu touché y reste coché sans la fermer, et le
/// bouton du bas publie : « Publier quand même » sans lieu, « Publier »
/// dès qu'il y en a un. Rien n'y est coché d'office : le restaurant
/// proche est en tête, à valider. Glissée vers le bas, elle ramène à la
/// photo sans publier, en gardant ce qui a été choisi.
Future<({LieuRestaurant? lieu, bool publier})>
ouvrirFeuilleRestaurantAvantDePublier(
  BuildContext context, {
  required List<Coordonnees> endroits,
  required List<List<LieuRestaurant>> prochesParEndroit,
  required RepereDistance repere,
  required RechercheLieuService? rechercheLieuService,
  required PositionService? positionService,
  Future<List<ProfilPublic>>? personnesSuivies,
  Set<String> prioritairesIds = const {},
}) async {
  LieuRestaurant? enPartant;
  final publie = await showModalBottomSheet<({LieuRestaurant? lieu})>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: TablSurPhoto.voileFeuille,
    builder: (feuille) => _FeuilleOuEtQuand(
      onQuitter: (lieu) => enPartant = lieu,
      onPublier: (lieu) => Navigator.of(feuille).pop((lieu: lieu)),
      lieu: null,
      endroits: endroits,
      prochesParEndroit: prochesParEndroit,
      repere: repere,
      rechercheLieuService: rechercheLieuService,
      positionService: positionService,
      personnesSuivies: personnesSuivies,
      prioritairesIds: prioritairesIds,
    ),
  );
  return publie == null
      ? (lieu: enPartant, publier: false)
      : (lieu: publie.lieu, publier: true);
}

class _FeuilleOuEtQuand extends StatefulWidget {
  const _FeuilleOuEtQuand({
    required this.onQuitter,
    required this.lieu,
    required this.endroits,
    required this.prochesParEndroit,
    required this.repere,
    required this.rechercheLieuService,
    required this.positionService,
    required this.personnesSuivies,
    required this.prioritairesIds,
    this.onPublier,
  });

  final LieuRestaurant? lieu;
  final List<Coordonnees> endroits;
  final List<List<LieuRestaurant>> prochesParEndroit;
  final RepereDistance repere;
  final RechercheLieuService? rechercheLieuService;
  final PositionService? positionService;
  final Future<List<ProfilPublic>>? personnesSuivies;
  final Set<String> prioritairesIds;

  /// Fermée sans lieu choisi : le lieu, s'il a changé (`null` : rien).
  final ValueChanged<LieuRestaurant?> onQuitter;

  /// Au toucher de « Publier » : un lieu touché reste coché, et le bouton
  /// du bas publie avec lui, ou sans lieu (voir
  /// [ouvrirFeuilleRestaurantAvantDePublier]).
  final ValueChanged<LieuRestaurant?>? onPublier;

  @override
  State<_FeuilleOuEtQuand> createState() => _FeuilleOuEtQuandState();
}

class _FeuilleOuEtQuandState extends State<_FeuilleOuEtQuand>
    with RechercheLieuEnDirect<_FeuilleOuEtQuand> {
  @override
  RechercheLieuService? get rechercheLieuService => widget.rechercheLieuService;

  /// La recherche se trie autour des photos, sinon de là où l'on est.
  @override
  PositionService? get positionService => widget.endroits.isNotEmpty
      ? PositionFixe(widget.endroits.first)
      : widget.positionService;

  late LieuRestaurant? _choix = widget.lieu;

  /// Sa hauteur, en part de l'écran (au-dessus du clavier) : à
  /// mi-hauteur d'abord, jusque sous l'heure quand on la tire, côté
  /// restaurant (elle s'arrêtait à 88 %, 2026-12-07).
  static const _depart = 0.5;
  static const _haute = 0.92;

  /// Tirée jusqu'ici vers le bas, elle se ferme.
  static const _fermee = 0.3;
  final _feuille = DraggableScrollableController();

  /// La feuille monte (côté restaurant) : on cherche, on écrit un
  /// restaurant.
  void _monter() {
    if (!_feuille.isAttached || _feuille.size >= _haute - 0.01) return;
    _feuille.animateTo(
      _haute,
      duration: _duree(300),
      curve: Curves.easeOutCubic,
    );
  }

  /// La maison touchée : on n'était pas au restaurant.
  late bool _maison = widget.lieu?.personnel ?? false;

  /// Côté maison, « Chez qui, ou où ? » : le lieu s'écrit ici, à la main
  /// ou par une suggestion ([recherche] cherche un restaurant).
  late final _chezQui = TextEditingController(
    text: widget.lieu?.personnel ?? false ? texteChezQui(widget.lieu!) : '',
  );

  /// Le champ vient d'une suggestion (ou du lieu déjà choisi) : toutes les
  /// suggestions restent proposées. Écrire à la main les filtre.
  late bool _rempli = _chezQui.text.isNotEmpty;
  String? _erreurChezQui;

  /// Le dernier restaurant choisi : le lieu, si l'on vide le champ « Chez
  /// qui, ou où ? ».
  late LieuRestaurant? _restaurant = widget.lieu?.personnel ?? false
      ? null
      : widget.lieu;

  /// La carte à la place de la liste, la recherche gardée au-dessus.
  bool _surCarte = false;

  /// Une ville, un quartier touché dans les résultats : la carte s'y
  /// ouvre.
  EndroitTrouve? _endroit;

  /// Les villes, quartiers, adresses qui répondent à la recherche.
  List<EndroitTrouve> _endroits = const [];
  Timer? _attenteEndroits;
  int _demandeEndroits = 0;

  /// « Pas dans Tabl ? » : on écrit un restaurant à la main.
  bool _ajoutRestaurant = false;
  final _nom = TextEditingController();
  final _ville = TextEditingController();
  String? _erreurNom;
  String? _erreurVille;

  /// L'épingle du restaurant écrit à la main, placée par soi-même.
  Coordonnees? _epingle;

  List<ProfilPublic> _suivis = const [];

  /// Mes lieux personnels déjà enregistrés (« Chez Mamie », « Au bord du
  /// lac »), jamais ceux d'un autre.
  List<LieuRestaurant> _mesLieux = const [];

  @override
  void initState() {
    super.initState();
    widget.personnesSuivies?.then((suivis) {
      if (mounted) setState(() => _suivis = suivis);
    }, onError: (Object e) => debugPrint('OuEtQuand: personnes : $e'));
    _chargerMesLieux();
  }

  Future<void> _chargerMesLieux() async {
    try {
      final mesLieux = await widget.rechercheLieuService?.mesLieuxPersonnels();
      if (mounted && mesLieux != null) setState(() => _mesLieux = mesLieux);
    } catch (e) {
      debugPrint('OuEtQuand: mes lieux : $e');
    }
  }

  @override
  void dispose() {
    _attenteEndroits?.cancel();
    _feuille.dispose();
    _chezQui.dispose();
    _nom.dispose();
    _ville.dispose();
    super.dispose();
  }

  bool _coche(LieuRestaurant lieu) => _choix?.cle == lieu.cle;

  void _choisir(LieuRestaurant lieu) => setState(() {
    _choix = lieu;
    _ajoutRestaurant = false;
    _erreurNom = null;
    _erreurVille = null;
  });

  /// Un restaurant touché (dans la liste, sur la carte, ou écrit à la
  /// main) : c'est le lieu, la feuille se ferme.
  void _choisirRestaurant(LieuRestaurant lieu) {
    FocusScope.of(context).unfocus();
    _choisir(lieu);
    _restaurant = lieu;
    _fermer();
  }

  /// Le géocodage de la carte, s'il est là (une feuille essayée seule
  /// s'en passe).
  RechercheEndroitService? get _rechercheEndroit =>
      FournisseurServices.maybeOf(context)?.rechercheEndroit;

  /// Une courte pause dans la frappe, puis les villes, quartiers et
  /// adresses de ce nom, les plus proches des photos d'abord.
  void _chercherEndroits(String texte) {
    _attenteEndroits?.cancel();
    final q = texte.trim();
    final service = _rechercheEndroit;
    if (q.length < 2 || service == null) {
      if (_endroits.isNotEmpty) setState(() => _endroits = const []);
      return;
    }
    _attenteEndroits = Timer(const Duration(milliseconds: 300), () async {
      final numero = ++_demandeEndroits;
      final pres = widget.endroits.firstOrNull ?? position;
      try {
        final trouves = await service.chercher(
          q,
          latitude: pres?.latitude,
          longitude: pres?.longitude,
        );
        if (mounted && numero == _demandeEndroits) {
          setState(() => _endroits = trouves.take(_maxEndroits).toList());
        }
      } catch (e) {
        debugPrint('OuEtQuand: endroits : $e');
      }
    });
  }

  /// Sous les restaurants trouvés, pas plus de villes et de quartiers.
  static const _maxEndroits = 3;

  /// La carte à la place de la liste, ou la liste revenue.
  void _basculerCarte() {
    FocusScope.of(context).unfocus();
    setState(() {
      _surCarte = !_surCarte;
      _endroit = null;
      _ajoutRestaurant = false;
    });
    if (_surCarte) _monter();
  }

  /// Une ville, un quartier touché : la carte s'y ouvre.
  void _voirEndroit(EndroitTrouve endroit) {
    FocusScope.of(context).unfocus();
    setState(() {
      _surCarte = true;
      _endroit = endroit;
      _ajoutRestaurant = false;
    });
    _monter();
  }

  void _basculerMaison() {
    setState(() {
      _maison = !_maison;
      _surCarte = false;
      _ajoutRestaurant = false;
      // Avant de publier, la feuille reste ouverte : un lieu de l'autre
      // côté, qu'on ne voit plus, ne part pas avec le moment.
      if (widget.onPublier != null && _choix?.personnel != _maison) {
        _choix = null;
      }
      FocusScope.of(context).unfocus();
    });
    // Côté maison, toujours à mi-hauteur.
    if (_maison && _feuille.isAttached && _feuille.size > _depart) {
      _feuille.animateTo(
        _depart,
        duration: _duree(280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  String _detail(LieuRestaurant lieu) => detailLieuSouvenir(
    lieu,
    repere: widget.endroits.isEmpty ? null : widget.repere,
  );

  /// Sa distance à l'endroit le plus proche, quand il y en a.
  LieuRestaurant _aDistance(LieuRestaurant lieu) => widget.endroits.isEmpty
      ? lieu
      : aDistanceDesEndroits(lieu, widget.endroits);

  /// « Pas dans Tabl ? » : le restaurant cherché sans le trouver, son nom
  /// déjà écrit.
  void _ecrireRestaurant() {
    setState(() {
      _ajoutRestaurant = true;
      _erreurNom = null;
      _erreurVille = null;
      _epingle = null;
      _ville.clear();
      _nom.text = recherche.text.trim();
    });
    _monter();
  }

  /// Une suggestion touchée : c'est le lieu, la feuille se ferme (avant
  /// de publier, le champ le dit et elle reste ouverte).
  void _suggerer(LieuRestaurant lieu) {
    FocusScope.of(context).unfocus();
    _choix = lieu;
    if (widget.onPublier != null) {
      _chezQui.text = texteChezQui(lieu);
      _rempli = true;
      _erreurChezQui = null;
    }
    _fermer();
  }

  /// Le champ écrit à la main : le lieu suit ce qu'il dit, dès qu'il dit
  /// quelque chose de valable ; vide, on revient au restaurant.
  void _ecrireChezQui(String texte) => setState(() {
    _rempli = false;
    _erreurChezQui = null;
    final initial = widget.lieu;
    if (initial != null &&
        initial.personnel &&
        texte.trim() == texteChezQui(initial)) {
      // Le lieu d'avant, tel quel (une personne qu'on ne suit plus, par
      // exemple).
      _choix = initial;
      return;
    }
    if (texte.trim().isEmpty) {
      _choix = _restaurant;
      return;
    }
    final lieu = _lieuEcrit().lieu;
    if (lieu != null) _choix = lieu;
  });

  ({LieuRestaurant? lieu, String? erreur}) _lieuEcrit() =>
      lieuChezQui(_chezQui.text, suivis: _suivis, mesLieux: _mesLieux);

  /// Ce qui est écrit dans « Chez qui, ou où ? » ne va pas (« chez »
  /// seul…) : un mot le dit, et la feuille reste ouverte.
  bool _chezQuiInvalide() {
    if (!_maison || _rempli || _chezQui.text.trim().isEmpty) return false;
    final erreur = _lieuEcrit().erreur;
    if (erreur != null) setState(() => _erreurChezQui = erreur);
    return erreur != null;
  }

  /// Un restaurant qui n'est pas dans Tabl : son nom, sa ville, et sa
  /// position seulement si l'on a placé l'épingle.
  void _validerRestaurant() {
    final erreurNom = ValidationSouvenir.nomRestaurant(_nom.text);
    final erreurVille = ValidationSouvenir.ville(_ville.text);
    setState(() {
      _erreurNom = erreurNom;
      _erreurVille = erreurVille;
    });
    if (erreurNom != null || erreurVille != null) return;
    _choisirRestaurant(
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
    final placee = await placerEpingleDuRestaurant(
      context,
      nom: _nom.text,
      epingle: _epingle,
      endroits: widget.endroits,
      position: position,
      positionService: positionService,
    );
    if (placee != null && mounted) setState(() => _epingle = placee);
  }

  /// Un lieu choisi : la feuille se ferme avec lui ; avant de publier,
  /// elle reste ouverte, ce lieu coché.
  void _fermer() {
    if (widget.onPublier != null) {
      FocusScope.of(context).unfocus();
      setState(() {});
      return;
    }
    Navigator.of(context).pop(_choix);
  }

  /// « Publier » (ou « Publier quand même ») : avec le lieu coché, ou
  /// écrit.
  void _publier() {
    FocusScope.of(context).unfocus();
    if (_chezQuiInvalide()) return;
    widget.onPublier?.call(_lieuActuel());
  }

  /// Fermée sans lieu choisi (glissée, touchée à côté) : ce qui a changé
  /// reste. Un restaurant écrit sans « Ajouter » n'est pas perdu s'il est
  /// complet ; « Chez qui, ou où ? » ne compte que s'il dit un lieu
  /// valable (sinon, le lieu d'avant).
  LieuRestaurant? _enPartant() {
    final lieu = _lieuActuel();
    final rien = lieu?.cle == widget.lieu?.cle && lieu?.nom == widget.lieu?.nom;
    return rien ? null : lieu;
  }

  /// Le lieu coché, ou le restaurant écrit à la main s'il est complet.
  LieuRestaurant? _lieuActuel() {
    var lieu = _choix;
    if (_ajoutRestaurant &&
        ValidationSouvenir.nomRestaurant(_nom.text) == null &&
        ValidationSouvenir.ville(_ville.text) == null) {
      lieu = LieuRestaurant.manuel(
        nom: _nom.text.trim(),
        ville: _ville.text.trim(),
        latitude: _epingle?.latitude,
        longitude: _epingle?.longitude,
      );
    }
    return lieu;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (sortie, resultat) {
        if (sortie && resultat == null) widget.onQuitter(_enPartant());
      },
      // Au-dessus du clavier : sa hauteur se compte sans lui.
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: MediaQuery.removeViewInsets(
          context: context,
          removeBottom: true,
          child: DraggableScrollableSheet(
            controller: _feuille,
            expand: false,
            initialChildSize: _depart,
            minChildSize: _fermee,
            maxChildSize: _haute,
            snap: true,
            snapSizes: const [_depart],
            builder: (context, defilement) => _cadre(defilement),
          ),
        ),
      ),
    );
  }

  Widget _cadre(ScrollController defilement) {
    final avantDePublier = widget.onPublier != null;
    final choisi = avantDePublier && _lieuActuel() != null;
    return TablCadreFeuilleCreation(
      titre: avantDePublier ? tr.ouEtaitCe : tr.ouVariante,
      chaud: _maison,
      controleurDefilement: defilement,
      libelleAction: !avantDePublier
          ? null
          : choisi
          ? tr.publier
          : tr.publierQuandMeme,
      enAccent: choisi,
      onAction: avantDePublier ? _publier : null,
      contenu: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _rangeeRecherche(),
          // La maison ou la carte touchée : les listes changent en fondu,
          // la feuille grandit ou rétrécit en douceur.
          AnimatedSize(
            duration: _duree(280),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: _duree(260),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (enfant, animation) => FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0, 0.03),
                    end: Offset.zero,
                  ).animate(animation),
                  child: enfant,
                ),
              ),
              layoutBuilder: (actuel, precedents) => Stack(
                alignment: Alignment.topCenter,
                children: [...precedents, ?actuel],
              ),
              child: Column(
                key: ValueKey(
                  _maison
                      ? 'maison'
                      : _surCarte
                      ? 'carte'
                      : 'liste',
                ),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _maison ? _partieMaison() : _partieRestaurant(),
              ),
            ),
          ),
          const SizedBox(height: TablTokens.espaceXs),
        ],
      ),
    );
  }

  /// Rien d'animé quand on a réduit les animations.
  Duration _duree(int ms) => MediaQuery.disableAnimationsOf(context)
      ? Duration.zero
      : Duration(milliseconds: ms);

  /// La recherche (un restaurant, ou une personne côté maison), la carte
  /// (côté restaurants seulement) et la maison à sa droite.
  Widget _rangeeRecherche() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(
        child: AnimatedSwitcher(
          duration: _duree(200),
          child: _maison
              ? TablRechercheCreation(
                  key: const ValueKey('chez-qui'),
                  controleur: _chezQui,
                  longueurMax: longueurMaxNomLieu,
                  indication: tr.chezQuiOuOu,
                  actionClavier: TextInputAction.done,
                  erreur: _erreurChezQui,
                  onChanged: _ecrireChezQui,
                  // « OK » du clavier : ce qui est écrit est le lieu.
                  onSoumis: (_) {
                    if (_chezQui.text.trim().isEmpty) return;
                    if (!_chezQuiInvalide()) _fermer();
                  },
                )
              : TablRechercheCreation(
                  key: const ValueKey('restaurant'),
                  controleur: recherche,
                  longueurMax: null,
                  indication: tr.restaurantOuVille,
                  onChanged: (texte) {
                    // Écrire ramène la liste : les restaurants de ce nom,
                    // et les villes, les quartiers à voir sur la carte.
                    setState(() {
                      if (texte.trim().isNotEmpty) _surCarte = false;
                    });
                    rechercherAvecAttente(texte);
                    _chercherEndroits(texte);
                    if (texte.trim().isNotEmpty) _monter();
                  },
                ),
        ),
      ),
      AnimatedSize(
        duration: _duree(220),
        curve: Curves.easeOutCubic,
        child: _maison
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(left: 8),
                child: TablBoutonCarteCreation(
                  actif: _surCarte,
                  onPresse: _basculerCarte,
                ),
              ),
      ),
      const SizedBox(width: 8),
      TablBoutonMaisonCreation(actif: _maison, onPresse: _basculerMaison),
    ],
  );

  Widget _mot(String texte) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(
      texte,
      style: TablTokens.policeCreation.copyWith(
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        color: TablCouleurs.nuit.texte.withValues(alpha: 0.6),
      ),
    ),
  );

  Widget _ligneRestaurant(LieuRestaurant l) => TablOptionCreation(
    titre: l.nom,
    detail: _detail(l),
    initiales: initialesLieu(l.nom),
    coche: _coche(l),
    onPresse: () => _choisirRestaurant(l),
  );

  /// La carte, à la place de la liste (2026-12-08) : la recherche reste
  /// au-dessus. On y touche un restaurant, puis « Choisir ce restaurant » :
  /// c'est le lieu, comme une ligne.
  Widget _carteEnPlace() {
    final vue = _endroit?.vue;
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: SizedBox(
        height: _hauteurCarte(),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(TablTokens.arrondiM),
          child: CarteChoixRestaurant(
            // Une autre ville : la carte s'y ouvre.
            key: ValueKey(_endroit),
            rechercheLieuService: widget.rechercheLieuService,
            position: position,
            positionService: positionService,
            endroits: widget.endroits,
            prochesParEndroit: widget.prochesParEndroit,
            repere: widget.repere,
            choisi: _restaurant,
            depart: vue == null
                ? null
                : (latitude: vue.latitude, longitude: vue.longitude),
            zoomInitial: vue?.zoom ?? 17,
            onChoisir: _choisirRestaurant,
          ),
        ),
      ),
    );
  }

  /// La feuille levée, moins son titre et la recherche : la carte la
  /// remplit sans la faire défiler.
  double _hauteurCarte() {
    final ecran = MediaQuery.sizeOf(context).height;
    return ecran * _haute - _horsCarte - MediaQuery.paddingOf(context).bottom;
  }

  /// Le titre, la recherche et leurs marges, au-dessus de la carte.
  static const _horsCarte = 137.0;

  List<Widget> _partieRestaurant() {
    if (_surCarte) return [_carteEnPlace()];
    final choix = _choix;
    final cherche = recherche.text.trim().length >= 2;
    final List<Widget> liste;
    if (cherche) {
      final trouves = [for (final l in suggestions) _aDistance(l)];
      liste = [
        for (final l in trouves) _ligneRestaurant(l),
        if (trouves.isEmpty && !rechercheEnCours)
          _mot(tr.aucunRestaurantTrouve),
      ];
    } else {
      // Les restaurants près des photos (chacun une fois) ; celui choisi
      // ailleurs (par la recherche, ou écrit à la main) en tête.
      final proches = <LieuRestaurant>[];
      for (final l in widget.prochesParEndroit.expand((e) => e)) {
        if (!proches.any((p) => p.cle == l.cle)) proches.add(l);
      }
      final lignes = [
        if (choix != null &&
            !choix.personnel &&
            !proches.any((l) => l.cle == choix.cle))
          choix,
        ...proches,
      ];
      liste = [
        if (lignes.isNotEmpty)
          TablRubriqueCreation(
            proches.isEmpty
                ? tr.votreChoix
                : widget.repere == RepereDistance.vous
                ? tr.presDeVousMajuscule
                : tr.presDeVosPhotosMajuscule,
          ),
        for (final l in lignes) _ligneRestaurant(l),
      ];
    }
    return [
      if (rechercheEnCours)
        LinearProgressIndicator(
          minHeight: 2,
          color: TablCouleurs.nuit.accent,
          backgroundColor: Colors.transparent,
        ),
      // « Pas dans Tabl ? » en tête (2026-12-08).
      if (_ajoutRestaurant)
        ..._saisieRestaurant()
      else
        TablOptionCreation(
          titre: tr.pasDansTabl,
          detail: tr.ajoutezLe,
          icone: Icons.add_rounded,
          onPresse: _ecrireRestaurant,
        ),
      ...liste,
      // Une ville, un quartier de ce nom : la carte s'y ouvre.
      if (cherche && _endroits.isNotEmpty) ...[
        TablRubriqueCreation(tr.voirSurLaCarte),
        for (final e in _endroits)
          TablOptionCreation(
            titre: e.nom,
            detail: e.detail,
            icone: Icons.place_outlined,
            onPresse: () => _voirEndroit(e),
          ),
      ],
    ];
  }

  List<Widget> _saisieRestaurant() => [
    TablRubriqueCreation(tr.pasDansTablSeul),
    TablRechercheCreation(
      controleur: _nom,
      indication: tr.nomDuRestaurant,
      longueurMax: longueurMaxNomLieu,
      icone: Icons.storefront_outlined,
      autofocus: _nom.text.isEmpty,
      actionClavier: TextInputAction.next,
      erreur: _erreurNom,
      onChanged: (_) {
        if (_erreurNom != null) setState(() => _erreurNom = null);
      },
    ),
    TablRechercheCreation(
      controleur: _ville,
      indication: tr.ville,
      longueurMax: longueurMaxVille,
      icone: Icons.location_city_outlined,
      autofocus: _nom.text.isNotEmpty,
      actionClavier: TextInputAction.done,
      erreur: _erreurVille,
      onChanged: (_) {
        if (_erreurVille != null) setState(() => _erreurVille = null);
      },
      onSoumis: (_) => _validerRestaurant(),
    ),
    const SizedBox(height: 4),
    Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        // Sans épingle, il n'ira sur aucune carte.
        TablPastilleCreation(
          libelle: _epingle == null ? tr.placerSurLaCarte : tr.surLaCarte,
          choisie: _epingle != null,
          onPresse: _placerEpingle,
        ),
        TablPastilleCreation(
          libelle: tr.ajouter,
          choisie: false,
          onPresse: _validerRestaurant,
        ),
      ],
    ),
  ];

  List<Widget> _partieMaison() {
    // Le champ vient d'une suggestion : toutes restent proposées.
    final ecrit = _rempli ? '' : _chezQui.text.trim();
    final cherche = rechercheChezQui(ecrit);
    final texte = normaliserPourRecherche(cherche);
    final toutEcrit = normaliserPourRecherche(ecrit);
    final choix = _choix;
    final personnes = personnesChezQui(
      _suivis,
      recherche: cherche,
      prioritairesIds: widget.prioritairesIds,
      choisieId: choix?.hoteId,
    );
    final chezMesLieux = [
      for (final l in _mesLieux)
        if (l.genre == GenreLieu.chez &&
            normaliserPourRecherche(nomSansChez(l.nom)).contains(texte))
          l,
    ];
    // Les « ailleurs » proposés d'office, puis les miens.
    final ailleurs = [
      for (final nom in lieuxAilleurs)
        LieuRestaurant.personnel(nom: nom, genre: GenreLieu.ailleurs),
      for (final l in _mesLieux)
        if (l.genre == GenreLieu.ailleurs &&
            !lieuxAilleurs.any(
              (nom) =>
                  normaliserPourRecherche(nom) ==
                  normaliserPourRecherche(l.nom),
            ))
          l,
    ].where((l) => normaliserPourRecherche(l.nom).contains(toutEcrit));
    final ronds = [
      if ('moi'.startsWith(texte))
        TablRondChoixCreation(
          libelle: tr.chezMoi,
          icone: Icons.home_outlined,
          choisi: _coche(const LieuRestaurant.domicile()),
          onPresse: () => _suggerer(const LieuRestaurant.domicile()),
        ),
      for (final p in personnes)
        TablRondChoixCreation(
          libelle: p.pseudo,
          semantique: tr.chezPseudo(p.pseudo),
          // Profil : on choisit l'hôte d'un moment, la toucher la choisit.
          avatar: TablAvatar(pseudo: p.pseudo, photoUrl: p.photoUrl, rayon: 24),
          choisi: choix?.hoteId == p.id,
          onPresse: () => _suggerer(
            LieuRestaurant.chezQuelquun(
              hoteId: p.id,
              hotePseudo: p.pseudo,
              hotePhotoUrl: p.photoUrl,
            ),
          ),
        ),
      for (final l in chezMesLieux)
        TablRondChoixCreation(
          libelle: nomSansChez(l.nom),
          semantique: l.nom,
          icone: Icons.home_outlined,
          choisi: _coche(l),
          onPresse: () => _suggerer(l),
        ),
    ];
    return [
      // Une rangée qui défile de côté : la feuille garde sa hauteur, même
      // avec beaucoup de monde.
      if (ronds.isNotEmpty)
        SizedBox(
          height: TablRondChoixCreation.hauteur(context) + 8,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(top: 8),
            itemCount: ronds.length,
            separatorBuilder: (_, _) => const SizedBox(width: 4),
            itemBuilder: (_, i) => ronds[i],
          ),
        ),
      Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final l in ailleurs)
              TablPastilleCreation(
                libelle: l.nom,
                choisie: _coche(l),
                onPresse: () => _suggerer(l),
              ),
          ],
        ),
      ),
    ];
  }
}
