import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'vues_explorer.dart';

import '../l10n/textes.dart';

/// Ce qu'on a touché dans la recherche de l'Explorer.
sealed class ChoixRecherche {
  const ChoixRecherche();
}

/// Un endroit (une ville, un quartier, une adresse) : l'Explorer s'y
/// rend.
class EndroitChoisi extends ChoixRecherche {
  const EndroitChoisi(this.zone);

  final ZoneCarte zone;
}

/// « Autour de moi ».
class AutourDeMoiChoisi extends ChoixRecherche {
  const AutourDeMoiChoisi();
}

/// Un restaurant : sa fiche s'ouvre.
class AdresseChoisie extends ChoixRecherche {
  const AdresseChoisie(this.lieu);

  final LieuCarte lieu;
}

/// Les filtres, touchés dans la barre : la recherche se ferme et la
/// feuille des filtres s'ouvre.
class FiltresDemandes extends ChoixRecherche {
  const FiltresDemandes();
}

/// « Rechercher » : par défaut, on cherche un endroit où explorer — les
/// villes de mon cercle d'abord, puis toute ville, tout quartier, toute
/// adresse. En tête des résultats, de quoi chercher plutôt les
/// restaurants de ce nom. `null` si on renonce : un tap sur la loupe ou
/// sur le rond des vues (qui reprennent leur place), ou un glissé vers le
/// haut.
///
/// La page reprend la barre du haut de l'Explorer, recherche ouverte : le
/// champ y prend la place de « Rechercher ».
Future<ChoixRecherche?> ouvrirRechercheExplorer(
  BuildContext context, {
  required List<LieuCarte> ici,
  required List<LieuCarte> ailleurs,
  required List<VilleCercle> villes,
  required RechercheEndroitService rechercheEndroit,
  required String Function(int nombre) compte,
  int filtresActifs = 0,
  ModeExplorer mode = ModeExplorer.cercle,
  ({double latitude, double longitude})? position,
}) {
  return Navigator.of(context).push<ChoixRecherche>(
    PageRouteBuilder(
      // L'Explorer reste dessiné dessous : la carte doit pouvoir se
      // rendre à l'endroit choisi dès qu'on revient (une carte cachée
      // ignore les déplacements qu'on lui demande).
      opaque: false,
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, _, _) => _RechercheExplorer(
        ici: ici,
        ailleurs: ailleurs,
        villes: villes,
        rechercheEndroit: rechercheEndroit,
        compte: compte,
        filtresActifs: filtresActifs,
        mode: mode,
        position: position,
      ),
      transitionsBuilder: (_, animation, _, enfant) => FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: enfant,
      ),
    ),
  );
}

class _RechercheExplorer extends StatefulWidget {
  const _RechercheExplorer({
    required this.ici,
    required this.ailleurs,
    required this.villes,
    required this.rechercheEndroit,
    required this.compte,
    required this.filtresActifs,
    required this.mode,
    required this.position,
  });

  final List<LieuCarte> ici;
  final List<LieuCarte> ailleurs;
  final List<VilleCercle> villes;
  final RechercheEndroitService rechercheEndroit;
  final String Function(int nombre) compte;
  final int filtresActifs;

  /// La vue de l'Explorer : son icône dans le rond des vues.
  final ModeExplorer mode;
  final ({double latitude, double longitude})? position;

  @override
  State<_RechercheExplorer> createState() => _RechercheExplorerState();
}

class _RechercheExplorerState extends State<_RechercheExplorer> {
  final _saisie = TextEditingController();

  /// On cherche des restaurants par leur nom, plutôt qu'un endroit.
  bool _restaurants = false;

  List<EndroitTrouve> _endroits = const [];
  Timer? _attente;
  int _demande = 0;

  /// Au-delà, on demande de préciser.
  static const _maxParSection = 8;

  @override
  void dispose() {
    _attente?.cancel();
    _saisie.dispose();
    super.dispose();
  }

  void _changer(String texte) {
    setState(() {
      if (texte.trim().isEmpty) {
        _restaurants = false;
        _endroits = const [];
      }
    });
    _chercherEndroits();
  }

  /// Une courte pause dans la frappe avant de demander au géocodage.
  void _chercherEndroits() {
    _attente?.cancel();
    final texte = _saisie.text.trim();
    if (texte.isEmpty) return;
    _attente = Timer(const Duration(milliseconds: 300), () async {
      final numero = ++_demande;
      try {
        final endroits = await widget.rechercheEndroit.chercher(
          texte,
          latitude: widget.position?.latitude,
          longitude: widget.position?.longitude,
        );
        if (mounted && numero == _demande) {
          setState(() => _endroits = endroits);
        }
      } catch (e) {
        debugPrint('Recherche : endroits : $e');
      }
    });
  }

  List<LieuCarte> _correspondants(List<LieuCarte> lieux, String q) => [
    for (final l in lieux)
      if (normaliserPourRecherche(l.nom).contains(q)) l,
  ].take(_maxParSection).toList();

  GenreAdresse _genre(LieuCarte l) => switch (teinteLieu(l)) {
    TeinteLieu.cercle => GenreAdresse.cercle,
    TeinteLieu.tresBienNote => GenreAdresse.tresBienNote,
    TeinteLieu.vous => GenreAdresse.vous,
    TeinteLieu.etendu => GenreAdresse.etendu,
  };

  void _choisir(ChoixRecherche choix) => Navigator.of(context).pop(choix);

  void _fermer() {
    if (_fermee) return;
    _fermee = true;
    Navigator.of(context).pop();
  }

  bool _fermee = false;

  /// Ce que le doigt a tiré vers le haut au-delà du bas de la liste.
  double _tireEnHaut = 0;
  static const _seuilFermeture = 60.0;

  /// Glisser vers le haut, au-delà du bas des résultats (ou sur une liste
  /// trop courte pour défiler), referme la recherche.
  bool _suivreDefilement(ScrollNotification n) {
    switch (n) {
      case ScrollStartNotification():
        _tireEnHaut = 0;
      // iOS : la liste rebondit au-delà de son bas.
      case ScrollUpdateNotification(dragDetails: _?):
        final auDela = n.metrics.pixels - n.metrics.maxScrollExtent;
        if (auDela > _seuilFermeture) _fermer();
      // Android : la liste bute sur son bas.
      case OverscrollNotification(dragDetails: _?, :final overscroll)
          when overscroll > 0:
        _tireEnHaut += overscroll;
        if (_tireEnHaut > _seuilFermeture) _fermer();
      default:
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final palette = PaletteExplorer.of(context);
    return Scaffold(
      backgroundColor: palette.surface,
      body: TablColonne(
        child: SafeArea(
          child: Column(
            children: [
              // Au même endroit que dans l'Explorer (voir `EcranCarte`).
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  TablTokens.espaceM,
                  TablTokens.espaceS,
                  TablTokens.espaceM,
                  TablTokens.espaceS,
                ),
                child: TablBarreHautExplorer(
                  rechercheOuverte: true,
                  filtresActifs: widget.filtresActifs,
                  onRechercher: _fermer,
                  onFiltres: () => _choisir(const FiltresDemandes()),
                  vues: vuesBarreExplorer,
                  vueChoisie: modesBarreExplorer
                      .indexOf(widget.mode)
                      .clamp(0, modesBarreExplorer.length - 1),
                  onVue: (_) => _fermer(),
                  champ: TablChampRechercheExplorer(
                    controleur: _saisie,
                    onChanged: _changer,
                    indication: _restaurants
                        ? tr.nomDUnRestaurant
                        : tr.villeQuartierAdresse,
                  ),
                ),
              ),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: _suivreDefilement,
                  child: ListView(
                    // Même courte, la liste se tire : vers le haut, elle referme.
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.only(bottom: TablTokens.espaceXl),
                    children: _restaurants
                        ? _resultatsRestaurants()
                        : _resultatsEndroits(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _resultatsEndroits() {
    final texte = _saisie.text.trim();
    final q = normaliserPourRecherche(texte);
    final villes = [
      for (final v in widget.villes)
        if (q.isEmpty || normaliserPourRecherche(v.nom).contains(q)) v,
    ].take(_maxParSection).toList();
    final dejaLa = {for (final v in villes) normaliserPourRecherche(v.nom)};
    final endroits = [
      for (final e in _endroits)
        if (!dejaLa.contains(normaliserPourRecherche(e.nom))) e,
    ];
    return [
      if (texte.isNotEmpty)
        TablLigneEndroit(
          icone: Icons.restaurant_rounded,
          nom: tr.chercherLesRestaurantsDontLe(texte),
          enAvant: true,
          onPresse: () => setState(() => _restaurants = true),
        )
      else if (widget.position != null)
        TablLigneEndroit(
          icone: Icons.near_me_rounded,
          nom: tr.autourDeMoi,
          detail: tr.votrePosition,
          onPresse: () => _choisir(const AutourDeMoiChoisi()),
        ),
      if (villes.isNotEmpty) ...[
        TablTitreRecherche(tr.laOuVotreCercleA),
        for (final v in villes)
          TablLigneEndroit(
            icone: Icons.location_city_rounded,
            nom: v.nom,
            detail: widget.compte(v.compte),
            onPresse: () => _choisir(EndroitChoisi(v.zone)),
          ),
      ],
      if (endroits.isNotEmpty) ...[
        TablTitreRecherche(tr.ailleurs),
        for (final e in endroits)
          TablLigneEndroit(
            icone: Icons.place_outlined,
            nom: e.nom,
            detail: e.detail,
            onPresse: () => _choisir(EndroitChoisi(e.zone)),
          ),
      ],
    ];
  }

  List<Widget> _resultatsRestaurants() {
    final palette = PaletteExplorer.of(context);
    final texte = _saisie.text.trim();
    final q = normaliserPourRecherche(texte);
    final ici = _correspondants(widget.ici, q);
    final ailleurs = _correspondants(widget.ailleurs, q);
    Widget adresse(LieuCarte l) => TablLigneAdresse(
      nom: l.nom,
      resume: resumeRecherche(l),
      genre: _genre(l),
      jySuisAlle: anneauMoi(l),
      onPresse: () => _choisir(AdresseChoisie(l)),
    );
    return [
      TablLigneEndroit(
        icone: Icons.place_outlined,
        nom: tr.chercherPlutotUnEndroit,
        onPresse: () => setState(() => _restaurants = false),
      ),
      if (ici.isEmpty && ailleurs.isEmpty)
        Padding(
          padding: const EdgeInsets.all(TablTokens.espaceXl),
          child: Text(
            tr.aucunRestaurantDeVotreCercle(texte),
            textAlign: TextAlign.center,
            style: TablTokens.corps.copyWith(color: palette.texteDetail),
          ),
        ),
      if (ici.isNotEmpty) ...[
        TablTitreRecherche(tr.restaurantsDeVotreCercle),
        for (final l in ici) adresse(l),
      ],
      if (ailleurs.isNotEmpty) ...[
        TablTitreRecherche(tr.ailleurs),
        for (final l in ailleurs) adresse(l),
      ],
    ];
  }
}
