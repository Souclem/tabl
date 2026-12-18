import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import 'creation_moment.dart';
import 'ecran_carte.dart';
import 'feuille_nouvelle_liste.dart';
import 'feuille_photos_liste.dart';
import 'ouvrir_profil.dart';

import '../l10n/textes.dart';

/// Ouvre la page d'un restaurant d'une liste, depuis cet écran.
/// [moment] : une publication à ouvrir sur sa page (la photo d'une
/// adresse touchée).
typedef OuvrirRestaurantDeListe =
    Future<void> Function(
      BuildContext contexte,
      RestaurantDeListe restaurant, {
      String? moment,
    });

/// Une liste de restaurants : ses photos en haut, puis ses adresses comme
/// dans l'Explorer, chacune avec sa photo et sa note (elle ouvre sa
/// page). La mienne se modifie (nom, qui la voit, ordre, ajouts, retraits,
/// photos, suppression) ; celle d'un autre s'enregistre. Une liste toute
/// faite ([EcranListe.touteFaite]) — une ville, une cuisine, mon
/// Enregistrement — se lit seulement.
class EcranListe extends StatefulWidget {
  const EcranListe({
    super.key,
    required ListeRestaurants this.liste,
    required ListeService this.listeService,
    required this.mesRestaurants,
    required this.profilPrive,
    required this.onOuvrirRestaurant,
    this.adresses = const {},
    this.photosChoisies = const {},
    this.couleur,
    this.choisirPhotos = photosDuTelephone,
  }) : parRegle = null,
       titre = null,
       restaurantsToutFaits = const [],
       image = null,
       genre = null,
       pseudoAuteur = null;

  const EcranListe.touteFaite({
    super.key,
    required String this.titre,
    required List<RestaurantDeListe> restaurants,
    required Widget this.image,
    required GenreListe this.genre,
    required this.onOuvrirRestaurant,
    this.adresses = const {},
    this.pseudoAuteur,
    this.parRegle,
    this.listeService,
    List<RestaurantDeListe> candidats = const [],
    this.profilPrive = false,
    this.choisirPhotos = photosDuTelephone,
  }) : liste = null,
       couleur = null,
       mesRestaurants = candidats,
       photosChoisies = const {},
       restaurantsToutFaits = restaurants;

  final ListeRestaurants? liste;
  final ListeService? listeService;

  /// Ceux qu'on peut ajouter à sa liste : où l'on est allé (et, à une
  /// liste par règle, ses adresses enregistrées).
  final List<RestaurantDeListe> mesRestaurants;
  final bool profilPrive;
  final OuvrirRestaurantDeListe onOuvrirRestaurant;

  /// Ce que je vois de chaque adresse, par identifiant de restaurant.
  final Map<String, AdresseDeListe> adresses;

  /// Les photos choisies pour sa couverture : chemin → adresse.
  final Map<String, String> photosChoisies;

  /// Sa couleur, quand elle n'a pas de photo (celle de sa carte) ; `null` :
  /// la première.
  final Color? couleur;

  /// Une photo du téléphone pour sa couverture.
  final ChoisirPhotos choisirPhotos;

  /// Une liste toute faite : son nom, ses restaurants, son image.
  final String? titre;
  final List<RestaurantDeListe> restaurantsToutFaits;
  final Widget? image;
  final GenreListe? genre;

  /// De qui sont les notes d'une liste toute faite ; `null` : les miennes.
  final String? pseudoAuteur;

  /// Ma liste par ville ou par cuisine, que je modifie ; `null` : en
  /// lecture seule.
  final ListeParRegle? parRegle;

  @override
  State<EcranListe> createState() => _EcranListeState();
}

/// Ce que réunit une liste toute faite.
enum GenreListe { ville, cuisine, enregistrement }

class _EcranListeState extends State<EcranListe> {
  late ListeRestaurants? _liste = widget.liste;

  late final Map<String, String> _photosChoisies = Map.of(
    widget.photosChoisies,
  );
  var _tri = TriListe.ordre;

  /// La pastille choisie d'une liste toute faite ; `null` : toutes.
  String? _pastille;

  /// Ma liste par règle : sa ligne en base (`null` : jamais touchée), ce
  /// qu'elle montre, la photo choisie pour son en-tête.
  late ListeRestaurants? _enregistree = widget.parRegle?.enregistree;
  late List<RestaurantDeListe> _contenu = widget.restaurantsToutFaits;
  Widget? _imageChoisie;

  bool get _estRegle => widget.parRegle != null && widget.listeService != null;

  /// Ma liste, faite maison ou par règle : je la range, la complète, la
  /// rends privée, directement dans la page.
  bool get _aMoi => (_liste?.estAMoi ?? false) || _estRegle;

  List<RestaurantDeListe> get _restaurants => _liste?.restaurants ?? _contenu;

  /// Ses adresses dans l'ordre où elle les garde : une liste par règle
  /// jamais touchée va des mieux notées aux autres.
  List<RestaurantDeListe> get _ordre => _liste != null || _enregistree != null
      ? _restaurants
      : trierAdresses(_contenu, TriListe.note, widget.adresses);

  List<RestaurantDeListe> get _retraits => _enregistree?.retraits ?? const [];

  bool get _publique => _liste?.publique ?? _enregistree?.publique ?? true;

  /// La ligne en base de ma liste par règle, créée la première fois que je
  /// la touche.
  Future<ListeRestaurants> _ligneRegle() async => _enregistree ??= await widget
      .listeService!
      .creerParRegle(widget.parRegle!.regle, restaurants: _ordre);

  /// Chaque geste s'enregistre aussitôt : la page change d'abord, et
  /// revient en arrière si la base refuse. `false` : refusé.
  Future<bool> _enregistrer({
    List<RestaurantDeListe>? restaurants,
    List<RestaurantDeListe>? retraits,
    bool? publique,
  }) async {
    final service = widget.listeService!;
    final (liste, enregistree, contenu) = (_liste, _enregistree, _contenu);
    try {
      if (liste != null) {
        final apres = liste.copierAvec(
          restaurants: restaurants,
          publique: publique,
        );
        setState(() => _liste = apres);
        await service.modifier(apres);
        return true;
      }
      setState(() {
        _contenu = restaurants ?? _ordre;
        _enregistree = enregistree?.copierAvec(
          restaurants: restaurants,
          retraits: retraits,
          publique: publique,
        );
      });
      if (enregistree == null) {
        final cree = await service.creerParRegle(
          widget.parRegle!.regle,
          restaurants: restaurants ?? _ordre,
          retraits: retraits ?? const [],
          publique: publique ?? true,
        );
        if (mounted) setState(() => _enregistree = cree);
      } else {
        await service.modifier(_enregistree!);
      }
      return true;
    } catch (e) {
      debugPrint('EcranListe: épingler : $e');
      if (mounted) {
        setState(() {
          _liste = liste;
          _enregistree = enregistree;
          _contenu = contenu;
        });
        afficherErreur(context);
      }
      return false;
    }
  }

  /// Maintenir, puis glisser : l'adresse prend sa nouvelle place.
  void _deplacer(int avant, int apres) {
    final ordre = List.of(_ordre);
    ordre.insert(apres, ordre.removeAt(avant));
    _enregistrer(restaurants: ordre);
  }

  /// Glissée de côté : elle quitte la liste (d'une liste par règle, elle
  /// ne reviendra pas seule) ; « Annuler » la remet à sa place.
  Future<void> _retirer(RestaurantDeListe r) async {
    final ordre = List.of(_ordre);
    final place = ordre.indexWhere((x) => x.restaurantId == r.restaurantId);
    if (place < 0) return;
    ordre.removeAt(place);
    final retires = [..._retraits, r];
    final fait = await _enregistrer(
      restaurants: ordre,
      retraits: _estRegle ? retires : null,
    );
    if (!fait || !mounted) return;
    afficherMessage(
      context,
      tr.nomRetireDeLaListe(r.nom),
      action: (
        libelle: tr.annulerUndo,
        onPresse: () => _remettre(r, place: place),
      ),
    );
  }

  /// Une adresse retirée revient (à [place], ou à la fin).
  void _remettre(RestaurantDeListe r, {int? place}) {
    final ordre = [
      for (final x in _ordre)
        if (x.restaurantId != r.restaurantId) x,
    ];
    ordre.insert((place ?? ordre.length).clamp(0, ordre.length), r);
    _enregistrer(
      restaurants: ordre,
      retraits: _estRegle
          ? [
              for (final x in _retraits)
                if (x.restaurantId != r.restaurantId) x,
            ]
          : null,
    );
  }

  /// « + » : mes restaurants et mes adresses enregistrées, et, à une liste
  /// faite maison, tous les autres par la recherche ; à la fin de la
  /// liste.
  Future<void> _ajouter() async {
    final dedans = {for (final r in _ordre) r.restaurantId};
    // Une liste à moi faite maison : aussi les restaurants où je ne suis
    // jamais allé, trouvés par la recherche (2026-12-15).
    final libre = !_estRegle && widget.listeService != null;
    final ajoutes = await choisirRestaurantsListe(
      context,
      restaurants: [
        for (final r in widget.mesRestaurants)
          if (!dedans.contains(r.restaurantId)) r,
      ],
      adresses: widget.adresses,
      chercher: libre
          ? FournisseurServices.maybeOf(context)?.rechercheLieu.rechercher
          : null,
      restaurantPour: libre ? widget.listeService!.restaurantPour : null,
    );
    if (ajoutes == null || ajoutes.isEmpty || !mounted) return;
    final remis = {for (final r in ajoutes) r.restaurantId};
    await _enregistrer(
      restaurants: [..._ordre, ...ajoutes],
      retraits: _estRegle
          ? [
              for (final r in _retraits)
                if (!remis.contains(r.restaurantId)) r,
            ]
          : null,
    );
  }

  /// Dans le menu « ⋯ », d'un toucher : privée ou publique.
  Future<void> _basculerVisibilite() async {
    final publique = !_publique;
    final fait = await _enregistrer(publique: publique);
    if (!fait || !mounted) return;
    afficherMessage(context, libelleVisibiliteListe(publique: publique));
  }

  /// Renommer ma liste faite maison (une liste par règle porte le nom de
  /// sa ville ou de sa cuisine).
  Future<void> _renommer() async {
    final liste = _liste!;
    final nom = await ouvrirDialogue<String>(
      context,
      builder: (_) => _DialogueRenommer(nom: liste.nom),
    );
    if (nom == null || nom.trim().isEmpty || !mounted) return;
    final apres = liste.copierAvec(nom: nom.trim());
    setState(() => _liste = apres);
    try {
      await widget.listeService!.modifier(apres);
    } catch (e) {
      debugPrint('EcranListe: renommer : $e');
      if (!mounted) return;
      setState(() => _liste = liste);
      afficherErreur(context);
    }
  }

  /// Supprimée, une liste par règle se retrouve dans « Listes
  /// supprimées » ; une liste faite maison part pour de bon.
  Future<void> _supprimerRegle() async {
    final confirme = await demanderConfirmation(
      context,
      titre: tr.supprimerNom(widget.titre!),
      texte: tr.onLaRetrouveDansSupprimees,
      action: tr.supprimer,
      destructive: true,
    );
    if (confirme != true || !mounted) return;
    try {
      final ligne = await _ligneRegle();
      await widget.listeService!.supprimerParRegle(ligne.id, supprimee: true);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      debugPrint('EcranListe: supprimer la liste par règle : $e');
      if (mounted) afficherErreur(context);
    }
  }

  Future<void> _supprimer() async {
    if (_liste == null) return _supprimerRegle();
    final liste = _liste!;
    final confirme = await demanderConfirmation(
      context,
      titre: tr.supprimerNom(liste.nom),
      texte: tr.lesRestaurantsRestentSurVotre,
      action: tr.supprimer,
      destructive: true,
    );
    if (confirme != true || !mounted) return;
    try {
      await widget.listeService!.supprimer(liste.id);
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      debugPrint('EcranListe: supprimer : $e');
      if (mounted) afficherErreur(context);
    }
  }

  Future<void> _basculerEpinglee() async {
    final liste = _liste!;
    final enregistrer = !liste.enregistree;
    setState(() => _liste = liste.copierAvec(enregistree: enregistrer));
    try {
      await widget.listeService!.enregistrer(
        liste.id,
        enregistrer: enregistrer,
      );
    } catch (e) {
      debugPrint('EcranListe: épingler : $e');
      if (!mounted) return;
      setState(() => _liste = liste);
      afficherErreur(context);
    }
  }

  /// L'Explorer, sur les restaurants de la liste : leurs pastilles, leurs
  /// tuiles, ce que mes proches en disent ; la carte cadrée sur eux, et la
  /// liste en pastille, qu'on retire pour revenir à toute la carte.
  void _voirSurLaCarte() {
    final services = FournisseurServices.of(context);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranCarte(
          carteService: services.carte,
          positionService: services.position,
          tableService: services.tables,
          abonnementService: services.abonnements,
          souvenirService: services.souvenirs,
          avisService: services.avis,
          filtresInitiaux: FiltresCarte(
            liste: (
              nom: _liste?.nom ?? widget.titre!,
              restaurantsIds: [for (final r in _restaurants) r.restaurantId],
            ),
          ),
          cadrage: zoneDesLieux(lieuxDeListe(_restaurants)),
          estOnglet: false,
        ),
      ),
    );
  }

  Future<void> _changerPhotos() async {
    if (_liste == null) return _changerPhotosRegle();
    final choisies = await ouvrirFeuillePhotosListe(
      context,
      choisirPhotos: widget.choisirPhotos,
      liste: _liste!,
      listeService: widget.listeService!,
    );
    if (choisies == null || !mounted) return;
    setState(() {
      for (final p in choisies) {
        _photosChoisies[p.chemin] = p.url;
      }
      _liste = _liste!.copierAvec(
        couverture: [for (final p in choisies) p.chemin],
      );
    });
  }

  /// Une liste par règle choisit la photo de son en-tête parmi les
  /// miennes ; « Automatique » lui rend celle de sa ville ou de sa cuisine.
  Future<void> _changerPhotosRegle() async {
    final ListeRestaurants ligne;
    try {
      ligne = await _ligneRegle();
    } catch (e) {
      debugPrint('EcranListe: photos de la liste par règle : $e');
      if (mounted) afficherErreur(context);
      return;
    }
    if (!mounted) return;
    final choisies = await ouvrirFeuillePhotosListe(
      context,
      choisirPhotos: widget.choisirPhotos,
      liste: ligne,
      listeService: widget.listeService!,
    );
    if (choisies == null || !mounted) return;
    setState(() {
      _enregistree = ligne.copierAvec(
        couverture: [for (final p in choisies) p.chemin],
      );
      _imageChoisie = choisies.isEmpty
          ? null
          : TablCouvertureListe(images: [for (final p in choisies) p.url]);
    });
  }

  Future<void> _ouvrirMenu(Rect ancre) async {
    final choix = await ouvrirMenuAncre<VoidCallback>(
      context,
      ancre: ancre,
      options: [
        if (_liste != null)
          OptionFeuilleMenu(
            valeur: _renommer,
            icone: Icons.edit_outlined,
            libelle: tr.renommer,
          ),
        OptionFeuilleMenu(
          valeur: _basculerVisibilite,
          icone: _publique ? Icons.lock_outline_rounded : Icons.public_rounded,
          libelle: _publique ? tr.rendrePrivee : tr.rendrePublique,
        ),
        OptionFeuilleMenu(
          valeur: _changerPhotos,
          icone: Icons.photo_library_outlined,
          libelle: tr.changerLesPhotos,
        ),
        OptionFeuilleMenu(
          valeur: _supprimer,
          icone: Icons.delete_outline_rounded,
          libelle: tr.supprimerLaListe,
          destructive: true,
        ),
      ],
    );
    choix?.call();
  }

  /// La photo de l'auteur de la liste à cette adresse ; sans elle, des
  /// couverts sur le papier.
  Widget _imageAdresse(RestaurantDeListe r) =>
      TablImageDeListe(imageAdresse(widget.adresses[r.restaurantId]));

  Widget _carte(RestaurantDeListe r) {
    final liste = _liste;
    final adresse = widget.adresses[r.restaurantId];
    final note = adresse == null
        ? null
        : noteAdresse(
            adresse,
            pseudoAuteur: liste == null
                ? widget.pseudoAuteur
                : liste.estAMoi
                ? null
                : liste.auteurPseudo,
          );
    return TablCarteAdresse(
      key: ValueKey(r.restaurantId),
      image: _imageAdresse(r),
      nom: r.nom,
      detail: detailAdresse(
        r,
        avecCuisine: widget.genre != GenreListe.cuisine,
        avecVille: widget.genre != GenreListe.ville,
      ),
      note: note == null ? null : noteLisible(note.note),
      titreNote: note?.titre,
      visages: adresse?.visages ?? const [],
      proches: adresse == null ? null : prochesAdresse(adresse),
      aTester:
          widget.genre == GenreListe.enregistrement &&
          (adresse?.ressentis.isEmpty ?? true) &&
          adresse?.photoUrl == null,
      onPresse: () => widget.onOuvrirRestaurant(context, r),
      // Une tête : son profil ; la photo : sa publication, sur la page du
      // restaurant (règle du propriétaire, 2026-12-17).
      onPresseVisage: adresse == null || adresse.idsVisages.isEmpty
          ? null
          : (i) {
              final id = adresse.idsVisages.elementAtOrNull(i);
              if (id == null) return;
              ouvrirProfilDePersonne(
                context,
                id: id,
                pseudo: adresse.visages[i].pseudo,
              );
            },
      onPressePhoto: switch (adresse?.souvenirPhoto) {
        final moment? => () => widget.onOuvrirRestaurant(
          context,
          r,
          moment: moment,
        ),
        null => null,
      },
    );
  }

  Widget _enTete(ListeRestaurants? liste, {required bool surLaCarte}) {
    final Widget image;
    if (liste == null) {
      image = _imageChoisie ?? widget.image!;
    } else {
      final photos = couvertureDe(
        liste,
        widget.adresses,
        choisies: _photosChoisies,
      );
      image = photos.isEmpty
          ? TablFondListe(couleur: widget.couleur ?? couleurDeListe(0))
          : TablCouvertureListe(images: photos);
    }
    return TablEnTeteListe(
      titre: liste?.nom ?? widget.titre!,
      image: image,
      retour: TablBoutonVerre(
        icone: Icons.arrow_back_rounded,
        libelle: tr.retour,
        onPresse: () => Navigator.of(context).pop(),
      ),
      actions: [
        if (surLaCarte)
          TablBoutonVerre(
            icone: Icons.map_outlined,
            libelle: tr.voirSurLaCarte,
            onPresse: _voirSurLaCarte,
          ),
        if (_aMoi)
          Builder(
            builder: (contexte) => TablBoutonVerre(
              icone: Icons.more_horiz_rounded,
              libelle: tr.plus,
              onPresse: () {
                final boite = contexte.findRenderObject()! as RenderBox;
                _ouvrirMenu(boite.localToGlobal(Offset.zero) & boite.size);
              },
            ),
          ),
        if (liste != null && !liste.estAMoi)
          // « Épingler » (2026-12-15) : la liste rejoint les miennes.
          TablBoutonVerre(
            icone: liste.enregistree
                ? Icons.push_pin_rounded
                : Icons.push_pin_outlined,
            libelle: liste.enregistree ? tr.epinglee : tr.epingler,
            enAccent: liste.enregistree,
            onPresse: _basculerEpinglee,
            // Épinglée : l'épingle tombe et se plante.
            dessin: TablIconeAnimee(
              vide: Icons.push_pin_outlined,
              pleine: Icons.push_pin_rounded,
              active: liste.enregistree,
              taille: 20,
              couleurVide: TablCouleurs.of(context).texte,
              couleurPleine: TablCouleurs.of(context).accentTexte,
              mouvement: MouvementIcone.planter,
            ),
          ),
      ],
    );
  }

  Widget _titre(ListeRestaurants? liste, int nombre) {
    final c = TablCouleurs.of(context);
    final description = liste?.description ?? '';
    final aMoi = _aMoi;
    final publique = _publique;
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          TablTokens.margeFeuille,
          TablTokens.espaceM,
          TablTokens.margeFeuille,
          0,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(liste?.nom ?? widget.titre!, style: c.titreAccueil),
            const SizedBox(height: TablTokens.espaceXs),
            Row(
              children: [
                // Ma liste privée : un cadenas, comme sur sa tuile ; qui la
                // voit se règle dans le menu « ⋯ ».
                if (aMoi && !publique) ...[
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 14,
                    color: c.texteDetail,
                    semanticLabel: tr.listePrivee,
                  ),
                  const SizedBox(width: TablTokens.espaceXs),
                ],
                // La liste d'un autre : sa photo et son nom, qui mènent à
                // son profil.
                if (!aMoi && liste != null) ...[
                  Flexible(
                    child: TablVersProfil(
                      pseudo: liste.auteurPseudo,
                      onPresse: () => ouvrirProfilDePersonne(
                        context,
                        id: liste.auteurId,
                        pseudo: liste.auteurPseudo,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TablAvatar(
                            pseudo: liste.auteurPseudo,
                            photoUrl: liste.auteurPhotoUrl,
                            rayon: 11,
                          ),
                          const SizedBox(width: TablTokens.espaceXs + 2),
                          Flexible(
                            child: Text(
                              tr.listeDeAuteurPseudo(liste.auteurPseudo),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: c.detail.copyWith(
                                color: c.texte,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Text(' · ', style: c.detail),
                ],
                Expanded(child: Text(tr.nbAdresses(nombre), style: c.detail)),
                // Ma liste : on la complète d'ici.
                if (aMoi)
                  TablBoutonRondPlein(
                    icone: Icons.add_rounded,
                    libelle: tr.ajouterDesRestaurants,
                    onPresse: _ajouter,
                  ),
              ],
            ),
            if (description.isNotEmpty) ...[
              const SizedBox(height: TablTokens.espaceS),
              Text(description, style: c.corps),
            ],
          ],
        ),
      ),
    );
  }

  /// Les pastilles d'une liste toute faite, ou le tri d'une liste.
  Widget _rangement(List<RestaurantDeListe> restaurants) {
    final genre = widget.genre;
    if (genre == null || genre == GenreListe.enregistrement) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: TablTokens.margeFeuille,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TablMenuTri(
              options: [
                for (final t in TriListe.values)
                  (
                    libelle: t.libelle(
                      enregistrement: genre == GenreListe.enregistrement,
                    ),
                    description: t.description(
                      enregistrement: genre == GenreListe.enregistrement,
                    ),
                  ),
              ],
              choisi: _tri.index,
              onChoisir: (i) => setState(() => _tri = TriListe.values[i]),
            ),
          ),
        ),
      );
    }
    final pastilles = pastillesDeListe(
      restaurants,
      parCuisine: genre == GenreListe.ville,
    );
    if (pastilles.isEmpty) {
      return const SliverToBoxAdapter(
        child: SizedBox(height: TablTokens.espaceM),
      );
    }
    Widget pastille(String libelle, bool actif, String? cle) => Padding(
      padding: const EdgeInsets.only(right: 6),
      child: TablPuceFiltre(
        libelle: libelle,
        actif: actif,
        onPresse: () => setState(() => _pastille = cle),
      ),
    );
    return SliverToBoxAdapter(
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: TablTokens.margeEcran,
          vertical: TablTokens.espaceM,
        ),
        child: Row(
          children: [
            pastille(tr.tout, _pastille == null, null),
            for (final p in pastilles)
              pastille(
                '${p.libelle}  ${p.nombre}',
                _pastille == p.libelle,
                p.libelle,
              ),
          ],
        ),
      ),
    );
  }

  /// Les adresses à montrer, dans leur ordre : une liste toute faite va
  /// des mieux notées aux autres.
  List<RestaurantDeListe> _rangees(List<RestaurantDeListe> restaurants) {
    final genre = widget.genre;
    final touteFaite = genre == GenreListe.ville || genre == GenreListe.cuisine;
    final pastille = _pastille;
    final garde = pastille == null
        ? null
        : pastillesDeListe(
            restaurants,
            parCuisine: genre == GenreListe.ville,
          ).where((p) => p.libelle == pastille).firstOrNull?.garde;
    return trierAdresses(
      garde == null ? restaurants : restaurants.where(garde).toList(),
      // Ma liste par règle, une fois rangée, garde son ordre.
      !touteFaite
          ? _tri
          : _enregistree == null
          ? TriListe.note
          : TriListe.ordre,
      widget.adresses,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final liste = _liste;
    final restaurants = _restaurants;
    final rangees = _rangees(restaurants);
    final surLaCarte = lieuxDeListe(_restaurants).isNotEmpty;
    // Ranger à la main : toute la liste, dans son ordre à elle.
    final ranger =
        _aMoi &&
        _pastille == null &&
        rangees.length > 1 &&
        (liste == null || _tri == TriListe.ordre);
    return Scaffold(
      backgroundColor: TablPageListe.fond(context),
      body: TablColonne(
        child: CustomScrollView(
          slivers: [
            _enTete(liste, surLaCarte: surLaCarte),
            _titre(liste, restaurants.length),
            if (restaurants.length > 1) _rangement(restaurants),
            if (restaurants.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(TablTokens.espaceXl),
                  child: Text(
                    tr.aucunRestaurantDansCetteListe,
                    textAlign: TextAlign.center,
                    style: c.corps.copyWith(color: c.texteDetail),
                  ),
                ),
              )
            else ...[
              if (restaurants.length == 1)
                const SliverToBoxAdapter(
                  child: SizedBox(height: TablTokens.espaceM),
                ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TablTokens.margeEcran,
                ),
                sliver: ranger
                    ? SliverReorderableList(
                        itemCount: rangees.length,
                        onReorderItem: _deplacer,
                        proxyDecorator: (enfant, _, _) => Material(
                          type: MaterialType.transparency,
                          child: enfant,
                        ),
                        itemBuilder: (_, i) =>
                            ReorderableDelayedDragStartListener(
                              key: ValueKey(rangees[i].restaurantId),
                              index: i,
                              child: _adresse(rangees[i]),
                            ),
                      )
                    : SliverList.builder(
                        itemCount: rangees.length,
                        itemBuilder: (_, i) => KeyedSubtree(
                          key: ValueKey(rangees[i].restaurantId),
                          child: _adresse(rangees[i]),
                        ),
                      ),
              ),
            ],
            if (_aMoi && _retraits.isNotEmpty) ...[
              SliverToBoxAdapter(child: TablEnTeteRubrique(titre: tr.retirees)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TablTokens.margeEcran,
                    0,
                    TablTokens.margeEcran,
                    TablTokens.espaceS,
                  ),
                  child: Text(
                    tr.ellesNYReviennentPas,
                    style: c.corps.copyWith(color: c.texteDetail),
                  ),
                ),
              ),
              SliverList.list(
                children: [
                  for (final r in _retraits)
                    TablLigneFeuille(
                      key: ValueKey('retire-${r.restaurantId}'),
                      icone: Icons.visibility_off_outlined,
                      libelle: r.nom,
                      detail: nomVilleLisible(r.ville),
                      fin: Text(
                        tr.remettre,
                        style: c.bouton.copyWith(color: c.accent),
                      ),
                      onPresse: () => _remettre(r),
                    ),
                ],
              ),
            ],
            const SliverToBoxAdapter(
              child: SizedBox(height: TablTokens.espaceXxl),
            ),
          ],
        ),
      ),
    );
  }

  /// Une adresse de la liste, et l'espace qui la suit. À moi : elle se
  /// retire en la faisant glisser de côté (et VoiceOver peut la retirer).
  Widget _adresse(RestaurantDeListe r) {
    final carte = Padding(
      padding: const EdgeInsets.only(bottom: TablTokens.espaceS),
      child: _carte(r),
    );
    if (!_aMoi) return carte;
    return Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: tr.retirer): () => _retirer(r),
      },
      child: Dismissible(
        key: ValueKey('glisser-${r.restaurantId}'),
        background: const TablFondRetirer(cote: Alignment.centerLeft),
        secondaryBackground: const TablFondRetirer(cote: Alignment.centerRight),
        onDismissed: (_) => _retirer(r),
        child: carte,
      ),
    );
  }
}

class _DialogueRenommer extends StatefulWidget {
  const _DialogueRenommer({required this.nom});

  final String nom;

  @override
  State<_DialogueRenommer> createState() => _DialogueRenommerState();
}

class _DialogueRenommerState extends State<_DialogueRenommer> {
  late final _nom = TextEditingController(text: widget.nom);

  @override
  void dispose() {
    _nom.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TablDialogue(
    titre: tr.renommer,
    contenu: TablChampTexte(
      libelle: tr.nom,
      controleur: _nom,
      longueurMax: longueurMaxNomListe,
    ),
    actions: [
      (
        libelle: tr.renommer,
        onPresse: () => Navigator.of(context).pop(_nom.text),
        style: StyleAction.principale,
      ),
      (
        libelle: tr.annulerCancel,
        onPresse: () => Navigator.of(context).pop(),
        style: StyleAction.refus,
      ),
    ],
  );
}
