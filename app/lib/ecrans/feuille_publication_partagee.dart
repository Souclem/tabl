import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import 'feuille_choix_restaurant.dart';
import 'feuille_restaurant.dart';
import 'recherche_lieu_en_direct.dart';

import '../l10n/textes.dart';

/// Ce que la feuille rend : le restaurant enregistré, et s'il faut ouvrir
/// sa fiche (sinon on dit seulement qu'il est enregistré).
typedef IssuePartage = ({
  LieuRestaurant lieu,
  EnregistrementPartage enregistrement,
  bool ficheDemandee,
});

/// Une publication partagée vers Tabl depuis TikTok, Instagram, YouTube…
/// (2026-12-07) : « Depuis TikTok ». La publication est lue (sa légende,
/// son lieu tagué), puis son restaurant repéré ([PartageService.reperer]).
/// Sans doute possible (une adresse, une ville et un nom sans pareil) : il
/// entre aussitôt dans « Enregistrement », avec « Ce n'est pas le bon
/// restaurant » pour se reprendre. Sinon on le choisit, en liste ou sur
/// la carte (comme à la création d'un moment), autour de là où la
/// publication se passe.
Future<void> ouvrirPublicationPartagee(
  BuildContext context,
  PublicationPartagee publication,
) async {
  final services = FournisseurServices.of(context);
  final issue = await showModalBottomSheet<IssuePartage>(
    context: context,
    isScrollControlled: true,
    backgroundColor: TablCouleurs.of(context).plein,
    showDragHandle: true,
    builder: (_) => FeuillePublicationPartagee(
      publication: publication,
      partage: services.partage,
      rechercheLieuService: services.rechercheLieu,
      positionService: services.position,
    ),
  );
  if (issue == null || !context.mounted) return;
  if (issue.ficheDemandee) {
    final lieu = issue.lieu;
    await ouvrirFeuilleRestaurant(
      context,
      nom: lieu.nom,
      sousTitre: detailLieuSouvenir(lieu),
      souvenirService: services.souvenirs,
      abonnementService: services.abonnements,
      avisService: services.avis,
      restaurantId: issue.enregistrement.restaurantId,
      latitude: lieu.latitude,
      longitude: lieu.longitude,
      estEnvie: true,
    );
    return;
  }
  afficherMessage(
    context,
    messagePublicationEnregistree(nouveau: issue.enregistrement.nouveau),
  );
}

class FeuillePublicationPartagee extends StatefulWidget {
  const FeuillePublicationPartagee({
    super.key,
    required this.publication,
    required this.partage,
    required this.rechercheLieuService,
    required this.positionService,
  });

  final PublicationPartagee publication;
  final PartageService partage;
  final RechercheLieuService rechercheLieuService;
  final PositionService? positionService;

  @override
  State<FeuillePublicationPartagee> createState() =>
      _FeuillePublicationPartageeState();
}

class _FeuillePublicationPartageeState extends State<FeuillePublicationPartagee>
    with RechercheLieuEnDirect<FeuillePublicationPartagee> {
  @override
  RechercheLieuService? get rechercheLieuService => widget.rechercheLieuService;

  @override
  PositionService? get positionService => widget.positionService;

  late PublicationPartagee _publication = widget.publication;
  bool _lue = false;

  /// Le repérage fini : on choisit (ou on voit celui trouvé).
  bool _repere = false;

  /// Là où la publication se passe ; `null` : on ne sait pas.
  Coordonnees? _centre;
  bool _precis = false;

  /// Trouvé sans doute possible, et déjà enregistré.
  ({LieuRestaurant lieu, EnregistrementPartage enregistrement})? _ajoute;

  bool _surLaCarte = false;

  /// Le restaurant touché, le temps de l'enregistrer.
  LieuRestaurant? _enCours;

  @override
  void initState() {
    super.initState();
    unawaited(_lire());
  }

  Future<Coordonnees?> _ici() async {
    if (position case final ici?) return ici;
    try {
      return await widget.positionService?.positionActuelle().timeout(
        const Duration(seconds: 2),
        onTimeout: () => null,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _lire() async {
    final lue = await widget.partage.lire(widget.publication);
    if (!mounted) return;
    setState(() {
      _publication = lue;
      _lue = true;
    });
    var repere = const RestaurantRepere();
    try {
      repere = await widget.partage.reperer(lue, ici: await _ici());
    } catch (e) {
      debugPrint('FeuillePublicationPartagee: $e');
    }
    if (!mounted) return;
    _centre = repere.centre;
    _precis = repere.precis;
    // Ce qu'on tape ensuite se cherche autour de là où elle se passe.
    if (repere.centre case final centre?) position = centre;
    // Déjà en train de taper : on ne le remplace pas.
    if (recherche.text.isEmpty) {
      recherche.text = repere.recherche ?? '';
      suggestions = repere.candidats;
      if (repere.trouve case final lieu?) {
        await _enregistrerDOffice(lieu);
        return;
      }
    }
    setState(() => _repere = true);
  }

  Future<void> _enregistrerDOffice(LieuRestaurant lieu) async {
    try {
      final enregistrement = await widget.partage.enregistrer(
        lieu,
        _publication,
      );
      if (!mounted) return;
      setState(() {
        _ajoute = (lieu: lieu, enregistrement: enregistrement);
        _repere = true;
      });
    } catch (e) {
      debugPrint('FeuillePublicationPartagee: $e');
      if (!mounted) return;
      setState(() => _repere = true);
      afficherErreur(context);
    }
  }

  /// « Ce n'est pas le bon restaurant » : il ressort de mes envies (s'il
  /// vient d'y entrer), on choisit le bon ; lui passe en dernier.
  /// « Ce n'est pas le bon » est en cours : un second toucher n'y fait
  /// rien.
  bool _pasLeBonEnCours = false;

  Future<void> _pasLeBon() async {
    final ajoute = _ajoute;
    if (ajoute == null || _pasLeBonEnCours) return;
    _pasLeBonEnCours = true;
    try {
      await _pasLeBonUne(ajoute);
    } finally {
      _pasLeBonEnCours = false;
    }
  }

  Future<void> _pasLeBonUne(
    ({LieuRestaurant lieu, EnregistrementPartage enregistrement}) ajoute,
  ) async {
    if (ajoute.enregistrement.nouveau) {
      try {
        await widget.partage.retirer(ajoute.enregistrement.restaurantId);
      } catch (e) {
        debugPrint('FeuillePublicationPartagee: $e');
        if (mounted) afficherErreur(context);
        return;
      }
    }
    if (!mounted) return;
    setState(() {
      _ajoute = null;
      suggestions = [
        ...suggestions.where((l) => l.cle != ajoute.lieu.cle),
        ajoute.lieu,
      ];
    });
  }

  Future<void> _enregistrer(LieuRestaurant lieu) async {
    if (_enCours != null) return;
    setState(() => _enCours = lieu);
    try {
      final enregistrement = await widget.partage.enregistrer(
        lieu,
        _publication,
      );
      if (mounted) {
        Navigator.of(context).pop<IssuePartage>((
          lieu: lieu,
          enregistrement: enregistrement,
          ficheDemandee: false,
        ));
      }
    } catch (e) {
      debugPrint('FeuillePublicationPartagee: $e');
      if (!mounted) return;
      setState(() => _enCours = null);
      afficherErreur(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final texte = _publication.texte;
    final ecran = MediaQuery.sizeOf(context).height;
    final clavier = MediaQuery.viewInsetsOf(context).bottom;
    // Haute pour choisir (liste, carte) ; à sa mesure le temps de lire et
    // pour montrer celui trouvé. Elle grandit en douceur.
    final pourChoisir = _repere && _ajoute == null;
    return Padding(
      padding: EdgeInsets.only(bottom: clavier),
      child: AnimatedSize(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: SizedBox(
          height: pourChoisir
              ? (ecran * 0.85 - clavier).clamp(280.0, ecran * 0.85)
              : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              TablTokens.espaceM,
              0,
              TablTokens.espaceM,
              TablTokens.espaceM,
            ),
            child: Column(
              mainAxisSize: pourChoisir ? MainAxisSize.max : MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        titrePublicationPartagee(_publication.plateforme),
                        style: c.titreFeuille,
                      ),
                    ),
                    if (_repere && _ajoute == null)
                      TablSegmentModeCarte(
                        options: [tr.liste, tr.carte],
                        selectionne: _surLaCarte ? 1 : 0,
                        onSelection: (i) {
                          FocusScope.of(context).unfocus();
                          setState(() => _surLaCarte = i == 1);
                        },
                      ),
                  ],
                ),
                const SizedBox(height: TablTokens.espaceXs),
                Text(
                  !_lue
                      ? tr.lectureDeLaPublication
                      : texte ?? tr.cEstQuelRestaurant,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: c.detail,
                ),
                const SizedBox(height: TablTokens.espaceM),
                // L'étape en cours sous la lune : lire la publication, puis
                // chercher son restaurant (jusqu'à une vingtaine de secondes,
                // avec un seul message avant).
                if (!_repere)
                  SizedBox(
                    height: 160,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const TablChargementLune(),
                        const SizedBox(height: TablTokens.espaceS),
                        AnimatedSwitcher(
                          duration: TablTokens.dureeCourte,
                          child: Text(
                            _lue
                                ? tr.rechercheDuRestaurant
                                : tr.lectureDeLaPublication,
                            key: ValueKey(_lue),
                            style: c.detail,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (_ajoute != null)
                  _vueTrouve(c)
                else
                  Expanded(child: _surLaCarte ? _vueCarte() : _vueListe(c)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _vueTrouve(TablCouleurs c) {
    final ajoute = _ajoute!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TablCarteChoixLieu(
          nom: ajoute.lieu.nom,
          detail: detailLieuSouvenir(ajoute.lieu),
          libelleBouton: tr.voirLaFiche,
          onChoisir: () => Navigator.of(context).pop<IssuePartage>((
            lieu: ajoute.lieu,
            enregistrement: ajoute.enregistrement,
            ficheDemandee: true,
          )),
        ),
        const SizedBox(height: TablTokens.espaceM),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_rounded, size: 18, color: c.accent),
            const SizedBox(width: TablTokens.espaceXs),
            Flexible(
              child: Text(
                messagePublicationEnregistree(
                  nouveau: ajoute.enregistrement.nouveau,
                ),
                style: c.corps,
              ),
            ),
          ],
        ),
        const SizedBox(height: TablTokens.espaceS),
        TablBoutonTexte(
          libelle: tr.ceNEstPasLe,
          discret: true,
          onPresse: _pasLeBon,
        ),
      ],
    );
  }

  Widget _vueListe(TablCouleurs c) {
    final aCherche = recherche.text.trim().length >= 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TablBarreRecherche(
          controleur: recherche,
          indication: tr.nomDuRestaurant,
          onChanged: (t) {
            setState(() {});
            rechercherAvecAttente(t);
          },
        ),
        const SizedBox(height: TablTokens.espaceS),
        Expanded(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              for (final lieu in suggestions)
                Opacity(
                  opacity: _enCours == null || _enCours == lieu ? 1 : 0.4,
                  child: TablLigneSuggestionLieu(
                    nom: lieu.nom,
                    description: detailLieuSouvenir(lieu),
                    onSelection: () => _enregistrer(lieu),
                  ),
                ),
              if (suggestions.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: TablTokens.espaceM,
                  ),
                  child: Text(
                    rechercheEnCours
                        ? ''
                        : aCherche
                        ? tr.aucunRestaurantACeNom
                        : tr.cherchezLeRestaurantDeLa,
                    textAlign: TextAlign.center,
                    style: c.detail,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// La carte de « Quel restaurant ? », là où la publication se passe :
  /// les restaurants proposés y sont, avec tous ceux du quartier.
  Widget _vueCarte() => ClipRRect(
    borderRadius: BorderRadius.circular(TablTokens.arrondiM),
    child: CarteChoixRestaurant(
      rechercheLieuService: widget.rechercheLieuService,
      position: _centre ?? position,
      positionService: widget.positionService,
      endroits: const [],
      prochesParEndroit: [
        [
          for (final l in suggestions)
            if (l.latitude != null && l.longitude != null) l,
        ],
      ],
      repere: RepereDistance.vous,
      choisi: null,
      // Une ville : de quoi voir ses quartiers ; une adresse : ses rues.
      zoomInitial: _centre != null && !_precis ? 14 : 17,
      onChoisir: _enregistrer,
    ),
  );
}
