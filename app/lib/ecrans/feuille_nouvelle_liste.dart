import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../l10n/textes.dart';

/// « Nouvelle liste », en deux temps : son nom (et qui la voit), puis ses
/// restaurants, choisis parmi ceux où l'on est allé. Rend la liste créée,
/// ou `null` si on ferme la feuille.
Future<ListeRestaurants?> ouvrirFeuilleNouvelleListe(
  BuildContext context, {
  required ListeService listeService,
  required List<RestaurantDeListe> restaurants,
  required bool profilPrive,
}) => showModalBottomSheet<ListeRestaurants>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _FeuilleNouvelleListe(
    listeService: listeService,
    restaurants: restaurants,
    profilPrive: profilPrive,
  ),
);

/// « Ajouter des restaurants » à une liste : rend ceux qu'on a cochés
/// (dans l'ordre où on les a cochés), ou `null`.
Future<List<RestaurantDeListe>?> choisirRestaurantsListe(
  BuildContext context, {
  required List<RestaurantDeListe> restaurants,
}) => showModalBottomSheet<List<RestaurantDeListe>>(
  context: context,
  isScrollControlled: true,
  builder: (contexte) => _Hauteur(
    child: _ChoixRestaurants(
      titre: tr.ajouterDesRestaurants,
      restaurants: restaurants,
      libelleValider: (n) => n == 0 ? tr.ajouter : tr.ajouterN(n),
      onValider: (choisis) async => Navigator.of(contexte).pop(choisis),
    ),
  ),
);

/// « Qui peut voir cette liste ? » : moi seul, ou mes abonnés / tout le
/// monde selon que mon profil est privé. Rend `true` pour publique.
Future<bool?> choisirVisibiliteListe(
  BuildContext context, {
  required bool publique,
  required bool profilPrive,
}) => showModalBottomSheet<bool>(
  context: context,
  builder: (contexte) {
    final c = TablCouleurs.of(contexte);
    Widget option(bool valeur, String sousTitre) => TablOptionAudience(
      titre: libelleVisibiliteListe(publique: valeur, profilPrive: profilPrive),
      sousTitre: sousTitre,
      selectionnee: publique == valeur,
      onSelection: () => Navigator.of(contexte).pop(valeur),
    );
    return SafeArea(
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
            Padding(
              padding: const EdgeInsets.symmetric(vertical: TablTokens.espaceS),
              child: Text(tr.quiPeutVoir, style: c.titreFeuille),
            ),
            option(false, tr.vousSeulLaVoyez),
            option(
              true,
              profilPrive
                  ? tr.lesAbonnesQueVousAvez
                  : tr.tousLesUtilisateursDeTablVariante,
            ),
          ],
        ),
      ),
    );
  },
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
    required this.restaurants,
    required this.profilPrive,
  });

  final ListeService listeService;
  final List<RestaurantDeListe> restaurants;
  final bool profilPrive;

  @override
  State<_FeuilleNouvelleListe> createState() => _FeuilleNouvelleListeState();
}

class _FeuilleNouvelleListeState extends State<_FeuilleNouvelleListe> {
  final _nom = TextEditingController();
  final _description = TextEditingController();
  bool _publique = false;
  bool _choixRestaurants = false;

  @override
  void dispose() {
    _nom.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _enregistrer(List<RestaurantDeListe> choisis) async {
    try {
      final liste = await widget.listeService.creer(
        nom: _nom.text,
        description: _description.text,
        publique: _publique,
        restaurants: choisis,
      );
      if (mounted) Navigator.of(context).pop(liste);
    } catch (e) {
      debugPrint('NouvelleListe: $e');
      if (mounted) afficherErreur(context);
    }
  }

  Future<void> _choisirVisibilite() async {
    final publique = await choisirVisibiliteListe(
      context,
      publique: _publique,
      profilPrive: widget.profilPrive,
    );
    if (publique != null && mounted) setState(() => _publique = publique);
  }

  @override
  Widget build(BuildContext context) {
    if (_choixRestaurants) {
      return _Hauteur(
        child: _ChoixRestaurants(
          titre: tr.choisirLesRestaurants,
          indication: tr.seulementDesRestaurantsOuVous,
          restaurants: widget.restaurants,
          onRetour: () => setState(() => _choixRestaurants = false),
          libelleValider: (n) => n == 0 ? tr.enregistrer : tr.enregistrerN(n),
          onValider: _enregistrer,
        ),
      );
    }
    final c = TablCouleurs.of(context);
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
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: TablTokens.espaceS,
                ),
                child: Text(tr.nouvelleListe, style: c.titreFeuille),
              ),
              TablChampTexte(
                libelle: tr.nom,
                controleur: _nom,
                longueurMax: longueurMaxNomListe,
                indication: tr.mesAdressesALiege,
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: TablTokens.espaceS),
              TablChampTexte(
                libelle: tr.description,
                controleur: _description,
                longueurMax: longueurMaxDescriptionListe,
                lignes: 2,
              ),
              const SizedBox(height: TablTokens.espaceXs),
              TablLigneFeuille(
                icone: _publique
                    ? Icons.public_rounded
                    : Icons.lock_outline_rounded,
                libelle: tr.quiPeutVoir,
                detail: libelleVisibiliteListe(
                  publique: _publique,
                  profilPrive: widget.profilPrive,
                ),
                fin: Icon(Icons.chevron_right_rounded, color: c.texteDetail),
                onPresse: _choisirVisibilite,
              ),
              const SizedBox(height: TablTokens.espaceM),
              TablBouton(
                libelle: tr.choisirLesRestaurants,
                onPresse: _nom.text.trim().isEmpty
                    ? null
                    : () => setState(() => _choixRestaurants = true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Les restaurants où l'on est allé, à cocher ; l'ordre des coches est
/// celui de la liste.
class _ChoixRestaurants extends StatefulWidget {
  const _ChoixRestaurants({
    required this.titre,
    required this.restaurants,
    required this.libelleValider,
    required this.onValider,
    this.indication,
    this.onRetour,
  });

  final String titre;
  final String? indication;
  final List<RestaurantDeListe> restaurants;
  final String Function(int) libelleValider;
  final Future<void> Function(List<RestaurantDeListe>) onValider;
  final VoidCallback? onRetour;

  @override
  State<_ChoixRestaurants> createState() => _ChoixRestaurantsState();
}

class _ChoixRestaurantsState extends State<_ChoixRestaurants> {
  final _recherche = TextEditingController();
  final _choisis = <RestaurantDeListe>[];
  String _q = '';
  bool _enCours = false;

  @override
  void dispose() {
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
      for (final r in widget.restaurants)
        if (q.isEmpty ||
            normaliserPourRecherche(
              '${r.nom} ${r.ville} ${nomVilleLisible(r.ville)}',
            ).contains(q))
          r,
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
            padding: EdgeInsets.fromLTRB(
              widget.onRetour == null
                  ? TablTokens.margeFeuille
                  : TablTokens.espaceXs,
              0,
              TablTokens.margeFeuille,
              TablTokens.espaceXs,
            ),
            child: Row(
              children: [
                if (widget.onRetour != null)
                  IconButton(
                    tooltip: tr.retour,
                    onPressed: widget.onRetour,
                    icon: Icon(Icons.arrow_back_rounded, color: c.texte),
                  ),
                Expanded(child: Text(widget.titre, style: c.titreFeuille)),
              ],
            ),
          ),
          if (widget.indication != null)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: TablTokens.margeFeuille,
              ),
              child: Text(widget.indication!, style: c.detail),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              TablTokens.margeFeuille,
              TablTokens.espaceS,
              TablTokens.margeFeuille,
              TablTokens.espaceXs,
            ),
            child: TablBarreRecherche(
              controleur: _recherche,
              indication: tr.nomOuVille,
              onChanged: (texte) => setState(() => _q = texte),
            ),
          ),
          Expanded(
            child: affiches.isEmpty
                ? Center(
                    child: Text(
                      widget.restaurants.isEmpty
                          ? tr.aucunRestaurantPourLInstant
                          : tr.aucunRestaurantNeCorrespond,
                      style: c.detail,
                    ),
                  )
                : ListView.builder(
                    itemCount: affiches.length,
                    itemBuilder: (context, i) {
                      final r = affiches[i];
                      final rang = _choisis.indexWhere(
                        (x) => x.restaurantId == r.restaurantId,
                      );
                      return TablLigneFeuille(
                        libelle: r.nom,
                        detail: r.ville.trim().isEmpty
                            ? null
                            : nomVilleLisible(r.ville),
                        fin: rang < 0
                            ? Icon(
                                Icons.radio_button_unchecked_rounded,
                                color: c.texteIndication,
                              )
                            : CircleAvatar(
                                radius: 12,
                                backgroundColor: c.accent,
                                child: Text(
                                  '${rang + 1}',
                                  style: c.petit.copyWith(color: c.surAccent),
                                ),
                              ),
                        onPresse: () => setState(() {
                          if (rang < 0) {
                            _choisis.add(r);
                          } else {
                            _choisis.removeAt(rang);
                          }
                        }),
                      );
                    },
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
              onPresse: _valider,
            ),
          ),
        ],
      ),
    );
  }
}
