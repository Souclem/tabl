import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import 'ecran_liste.dart';
import 'ouvrir_profil.dart';

import '../l10n/textes.dart';

/// L'onglet Listes d'un profil (maquettes « Listes, les images »,
/// 2026-12-11, et « Tabl. · Listes », 2026-12-17) : ses listes (leurs
/// photos, sinon leur couleur et leurs premières adresses), sur mon profil
/// celles de mes abonnements, puis ses listes automatiques, villes et
/// cuisines, dans le bloc sombre de la maquette (« 01 · Slide »).
///
/// Un sliver : il se pose sous les onglets du profil.
class OngletListes extends StatefulWidget {
  const OngletListes({
    super.key,
    required this.donnees,
    required this.prenom,
    required this.profilPrive,
    required this.onOuvrirListe,
    required this.onOuvrirRestaurant,
    this.onCreer,
  });

  final ListesDuProfil donnees;

  /// `null` sur son propre profil.
  final String? prenom;
  final bool profilPrive;

  /// Une liste touchée, et la couleur de sa carte (son en-tête sans
  /// photo la reprend).
  final void Function(ListeRestaurants liste, Color couleur) onOuvrirListe;
  final OuvrirRestaurantDeListe onOuvrirRestaurant;

  /// « Nouvelle liste » ; `null` : le profil d'un autre.
  final VoidCallback? onCreer;

  @override
  State<OngletListes> createState() => _OngletListesState();
}

class _OngletListesState extends State<OngletListes> {
  final _recherche = TextEditingController();

  /// La barre de recherche ne se montre qu'une fois la loupe touchée
  /// (choix du propriétaire, 2026-12-17).
  bool _chercheOuverte = false;

  /// En dessous, tout se voit d'un coup d'œil : la recherche ne servirait
  /// à rien.
  static const _minimumPourChercher = 8;

  /// Les villes ou les cuisines montrées avant « Voir les 12 villes ».
  static const _lignesAvantVoirTout = 6;

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  void _ouvrirRecherche() => setState(() => _chercheOuverte = true);

  void _fermerRecherche() {
    FocusManager.instance.primaryFocus?.unfocus();
    _recherche.clear();
    setState(() => _chercheOuverte = false);
  }

  ListesDuProfil get _donnees => widget.donnees;

  void _ouvrirTouteFaite({
    required String titre,
    required List<RestaurantDeListe> restaurants,
    required Widget image,
    required GenreListe genre,
  }) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => EcranListe.touteFaite(
        titre: titre,
        restaurants: restaurants,
        image: image,
        genre: genre,
        pseudoAuteur: widget.prenom,
        adresses: _donnees.adressesDe(_donnees.profilId),
        onOuvrirRestaurant: widget.onOuvrirRestaurant,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([_donnees, _recherche]),
    builder: (context, _) {
      if (!_donnees.charge) {
        return const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.all(TablTokens.espaceXl),
            child: Center(child: TablChargementLune()),
          ),
        );
      }
      final toutes = _donnees.listes!;
      final villes = _donnees.parVille;
      final cuisines = _donnees.parCuisine;
      final supprimees = _donnees.supprimees;
      final nombre =
          toutes.length +
          _donnees.epinglees.length +
          _donnees.deMesAbonnements.length +
          villes.length +
          cuisines.length;
      final texte = _recherche.text;
      bool garde(String nom) => repondALaRecherche(texte, nom);

      final enregistrement = _donnees.enregistrement;
      final onCreer = widget.onCreer;
      final miennes = [
        if (enregistrement.isNotEmpty && garde(tr.enregistrement))
          _carteEnregistrement(enregistrement),
        for (final (i, l) in toutes.indexed)
          if (garde(l.nom)) _carteListe(l, couleurDeListe(i)),
        // La dernière : en créer une autre, de la taille des autres.
        if (onCreer != null && texte.trim().isEmpty)
          TablCarteListe(
            key: const ValueKey('nouvelle-liste'),
            couverture: const TablCouvertureNouvelleListe(),
            nom: tr.nouvelleListe,
            detail: '',
            onPresse: onCreer,
          ),
      ];
      final tuilesVilles = [
        for (final (i, v) in villes.indexed)
          if (villeRepondALaRecherche(
            texte,
            v.regle,
            pays: _donnees.paysDeLaVille(v.regle.valeur),
          ))
            _ligneParRegle(v, couleurDeListe(i)),
      ];
      final tuilesCuisines = [
        for (final (i, c) in cuisines.indexed)
          if (garde(nomListeParRegle(c.regle)))
            _ligneParRegle(c, couleurDeListe(i, depart: 3)),
      ];
      // Celles des autres que j'ai épinglées : à part des miennes, jamais
      // mélangées (choix du propriétaire, 2026-12-17).
      final epinglees = [
        for (final (i, l) in _donnees.epinglees.indexed)
          if (garde(l.nom) || garde(l.auteurPseudo))
            _carteListe(l, couleurDeListe(i, depart: 4)),
      ];
      final deMesAbonnements = [
        for (final (i, l) in _donnees.deMesAbonnements.indexed)
          if (garde(l.nom) || garde(l.auteurPseudo))
            _carteListe(l, couleurDeListe(i, depart: 5)),
      ];
      // La loupe : seulement quand il y a de quoi chercher, et pas déjà
      // ouverte.
      final loupe = nombre >= _minimumPourChercher && !_chercheOuverte
          ? (
              icone: Icons.search_rounded,
              libelle: tr.rechercher,
              onPresse: _ouvrirRecherche,
            )
          : null;
      final rien =
          miennes.isEmpty &&
          epinglees.isEmpty &&
          deMesAbonnements.isEmpty &&
          tuilesVilles.isEmpty &&
          tuilesCuisines.isEmpty;

      return SliverList.list(
        children: [
          if (_chercheOuverte)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                TablTokens.margeEcran,
                TablTokens.espaceM,
                TablTokens.espaceXs,
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: TablBarreRecherche(
                      controleur: _recherche,
                      indication: tr.listeVilleCuisine,
                      autofocus: true,
                      onChanged: (_) {},
                    ),
                  ),
                  IconButton(
                    tooltip: tr.fermerLaRecherche,
                    onPressed: _fermerRecherche,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            )
          else
            const SizedBox(height: TablTokens.espaceS),
          if (miennes.isNotEmpty)
            TablEnTeteRubrique(
              titre: widget.prenom == null ? tr.mesListes : tr.listes,
              boutonDiscret: loupe,
            )
          else if (loupe != null)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: TablTokens.espaceS),
                child: IconButton(
                  tooltip: loupe.libelle,
                  onPressed: loupe.onPresse,
                  icon: Icon(loupe.icone),
                ),
              ),
            ),
          if (miennes.isNotEmpty)
            _Rangee(hauteur: TablCarteListe.hauteur(context), tuiles: miennes),
          if (rien)
            Padding(
              padding: const EdgeInsets.all(TablTokens.espaceXl),
              child: Text(
                texte.trim().isEmpty
                    ? tr.aucuneListePourLInstant
                    : tr.aucuneListeACeNom,
                textAlign: TextAlign.center,
                style: TablCouleurs.of(
                  context,
                ).corps.copyWith(color: TablCouleurs.of(context).texteDetail),
              ),
            ),
          if (epinglees.isNotEmpty) ...[
            TablEnTeteRubrique(titre: tr.listesEpinglees),
            _Rangee(
              hauteur: TablCarteListe.hauteur(context),
              tuiles: epinglees,
            ),
          ],
          if (deMesAbonnements.isNotEmpty) ...[
            TablEnTeteRubrique(titre: tr.listesDeVosAbonnements),
            _Rangee(
              hauteur: TablCarteListe.hauteur(context),
              tuiles: deMesAbonnements,
            ),
          ],
          // Ses villes et ses cuisines : le bloc sombre de la maquette
          // (« 01 · Slide »), Par ville ⇄ Par cuisine.
          if (tuilesVilles.isNotEmpty || tuilesCuisines.isNotEmpty)
            TablListesAutomatiques(
              villes: tuilesVilles,
              cuisines: tuilesCuisines,
              libelleVilles: tr.parVille,
              libelleCuisines: tr.parCuisine,
              compteVilles: tr.nbListes(tuilesVilles.length),
              compteCuisines: tr.nbListes(tuilesCuisines.length),
              // Pendant une recherche, tout ce qui répond se voit.
              limite: texte.trim().isEmpty ? _lignesAvantVoirTout : null,
              voirToutVilles: tr.voirLesNVilles(tuilesVilles.length),
              voirToutCuisines: tr.voirLesNCuisines(tuilesCuisines.length),
              voirMoins: tr.voirMoins,
            ),
          if (supprimees.isNotEmpty) ...[
            TablEnTeteRubrique(titre: tr.listesSupprimees),
            for (final l in supprimees)
              TablLigneFeuille(
                key: ValueKey('supprimee-${l.id}'),
                icone: Icons.restore_rounded,
                libelle: nomListeParRegle(l.regle!),
                detail: tr.nbAdresses(l.restaurants.length),
                fin: Text(
                  tr.retablir,
                  style: TablCouleurs.of(
                    context,
                  ).bouton.copyWith(color: TablCouleurs.of(context).accent),
                ),
                onPresse: () => _retablir(l),
              ),
          ],
        ],
      );
    },
  );

  Widget _carteEnregistrement(List<RestaurantDeListe> adresses) {
    // Ses photos comme une liste (les plus aimées de mes moments à ces
    // adresses, sinon leurs types), et le signet doré dans un coin.
    final couverture = TablCouvertureEnregistrement(
      images: photosLesPlusAimees(
        adresses,
        _donnees.adressesDe(_donnees.profilId),
      ).take(photosMaxCouverture).toList(),
    );
    return TablCarteListe(
      key: const ValueKey('enregistrement'),
      couverture: couverture,
      nom: tr.enregistrement,
      detail: tr.nbAdresses(adresses.length),
      visibilite: (icone: Icons.lock_outline_rounded, libelle: tr.listePrivee),
      onPresse: () => _ouvrirTouteFaite(
        titre: tr.enregistrement,
        restaurants: adresses,
        image: couverture,
        genre: GenreListe.enregistrement,
      ),
    );
  }

  Widget _carteListe(ListeRestaurants l, Color couleur) => TablCarteListe(
    key: ValueKey(l.id),
    couverture: switch (_donnees.couverture(l)) {
      // Pas de photo : sa couleur, et ses premières adresses.
      [] => TablCouvertureNoms(
        couleur: couleur,
        noms: [for (final r in l.restaurants.take(_nomsSurLaCouverture)) r.nom],
        reste: l.restaurants.length > _nomsSurLaCouverture
            ? tr.plusNAutresAdresses(
                l.restaurants.length - _nomsSurLaCouverture,
              )
            : null,
      ),
      final photos => TablCouvertureListe(images: photos),
    },
    nom: l.nom,
    // Sur mon profil, la liste d'un autre dit de qui elle est : sa photo,
    // son pseudo.
    auteur: !l.estAMoi && widget.prenom == null
        ? (pseudo: l.auteurPseudo, photoUrl: l.auteurPhotoUrl)
        : null,
    onPresseAuteur: l.estAMoi
        ? null
        : () => ouvrirProfilDePersonne(
            context,
            id: l.auteurId,
            pseudo: l.auteurPseudo,
          ),
    detail: [
      if (!l.estAMoi && widget.prenom == null)
        tr.deAuteurPseudo(l.auteurPseudo),
      tr.nbAdresses(l.restaurants.length),
    ].join(' · '),
    visibilite: !l.estAMoi
        ? (l.enregistree
              ? (icone: Icons.push_pin_rounded, libelle: tr.epinglee)
              : null)
        : l.publique
        ? (
            icone: Icons.public_rounded,
            libelle: libelleVisibiliteListe(publique: true),
          )
        : (icone: Icons.lock_outline_rounded, libelle: tr.listePrivee),
    onPresse: () => widget.onOuvrirListe(l, couleur),
  );

  /// Les noms posés sur une couverture sans photo, au plus.
  static const _nomsSurLaCouverture = 3;

  /// Une ville ou une cuisine dans le bloc des listes automatiques : son
  /// nom (le drapeau de son pays pour une ville), son nombre d'adresses ;
  /// sa page s'ouvre avec la photo choisie par son auteur, sinon sa
  /// [couleur].
  LigneListeAuto _ligneParRegle(ListeParRegle l, Color couleur) {
    final regle = l.regle;
    final choisie = switch (l.enregistree?.couverture) {
      [final premiere, ...] => _donnees.photosChoisies[premiere],
      _ => null,
    };
    final nom = nomListeParRegle(regle);
    final ville = regle.genre == GenreRegle.ville;
    final privee = _donnees.estMonProfil && !l.publique;
    return (
      nom: nom,
      nombre: l.restaurants.length,
      avecDrapeau: ville,
      codePays: ville ? _donnees.codePaysDeLaVille(regle.valeur) : null,
      privee: privee,
      semantique: [
        nom,
        if (privee) tr.listePrivee,
        tr.nbAdresses(l.restaurants.length),
      ].join(', '),
      onPresse: () => _ouvrirParRegle(
        l,
        titre: nom,
        image: choisie == null
            ? TablFondListe(couleur: couleur)
            : TablImageDeListe(choisie),
      ),
    );
  }

  /// Ma liste par règle s'ouvre modifiable ; celle d'un autre, à lire.
  Future<void> _ouvrirParRegle(
    ListeParRegle l, {
    required String titre,
    required Widget image,
  }) async {
    final mien = _donnees.estMonProfil;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranListe.touteFaite(
          titre: titre,
          restaurants: l.restaurants,
          image: image,
          genre: l.regle.genre == GenreRegle.ville
              ? GenreListe.ville
              : GenreListe.cuisine,
          pseudoAuteur: widget.prenom,
          adresses: _donnees.adressesDe(_donnees.profilId),
          onOuvrirRestaurant: widget.onOuvrirRestaurant,
          parRegle: mien ? l : null,
          listeService: mien ? FournisseurServices.of(context).listes : null,
          candidats: mien ? _candidats() : const [],
          profilPrive: widget.profilPrive,
        ),
      ),
    );
    // Elle a pu changer : rangée, complétée, privée, supprimée.
    if (mien && mounted) await _donnees.charger();
  }

  /// Ce qu'on peut ajouter à une liste par règle : mes restaurants, puis
  /// mes adresses enregistrées (à tester).
  List<RestaurantDeListe> _candidats() {
    final vus = <String>{};
    return [
      for (final v in _donnees.villes ?? const [])
        for (final r in v.restaurants)
          if (restaurantDeListe(r) case final l? when vus.add(l.restaurantId))
            l,
      for (final r in _donnees.enregistrement)
        if (vus.add(r.restaurantId)) r,
    ];
  }

  /// Celles qu'on est en train de rétablir : un second toucher n'y
  /// renvoie rien.
  final _enRetablissement = <String>{};

  Future<void> _retablir(ListeRestaurants l) async {
    if (!_enRetablissement.add(l.id)) return;
    try {
      await FournisseurServices.of(
        context,
      ).listes.supprimerParRegle(l.id, supprimee: false);
      await _donnees.charger();
    } catch (e) {
      debugPrint('OngletListes: rétablir : $e');
      if (mounted) afficherErreur(context);
    } finally {
      _enRetablissement.remove(l.id);
    }
  }
}

/// Des cartes qui glissent de côté.
class _Rangee extends StatelessWidget {
  const _Rangee({required this.hauteur, required this.tuiles});

  final double hauteur;
  final List<Widget> tuiles;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: hauteur,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: TablTokens.margeEcran),
      itemCount: tuiles.length,
      separatorBuilder: (_, _) => const SizedBox(width: TablCarteListe.ecart),
      itemBuilder: (_, i) => tuiles[i],
    ),
  );
}
