import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/transitions.dart';
import 'actions_publications.dart';
import 'feuille_demander_avis.dart';
import 'page_moment.dart';

/// Ouvre la fiche d'un restaurant, en page : d'où qu'on vienne (Explorer,
/// Feed, profil), c'est la même. Voir [FicheRestaurant]. [surLaCarte] :
/// l'Explorer reste dessiné dessous (la carte Mapbox n'est pas recréée).
Future<void> ouvrirFeuilleRestaurant(
  BuildContext context, {
  required String nom,
  required String sousTitre,
  required SouvenirService souvenirService,
  AbonnementService? abonnementService,
  TableService? tableService,
  AvisService? avisService,
  String? restaurantId,
  double? latitude,
  double? longitude,
  bool estEnvie = false,
  bool surLaCarte = false,
  int personnesReseauEtendu = 0,
  Future<String> Function()? entrerDansTabl,
  VoidCallback? onVoirSurLaCarte,
}) {
  final fiche = FicheRestaurant(
    nom: nom,
    sousTitre: sousTitre,
    latitude: latitude,
    longitude: longitude,
    restaurantId: restaurantId,
    estEnvie: estEnvie,
    personnesReseauEtendu: personnesReseauEtendu,
    entrerDansTabl: entrerDansTabl,
    souvenirService: souvenirService,
    abonnementService: abonnementService,
    tableService: tableService,
    avisService: avisService,
    onVoirSurLaCarte: onVoirSurLaCarte,
  );
  return Navigator.of(context).push(
    surLaCarte
        ? ouvrirSurLaCarte<void>(fiche)
        : MaterialPageRoute<void>(builder: (_) => fiche),
  );
}

/// La fiche d'un restaurant (artefact « Fiche Resto v36 ») : d'abord le
/// menu, avec toutes les notes — la note de l'année et ses cinq
/// catégories, ce qui ressort (ce que chacun a noté lui-même, qui défile)
/// et les dernières visites —, puis les publications, les habitués
/// (« Ici, c'est chez Mathieu »), les infos et les proches qui y sont
/// allés. En bas, « On y va ? » et « Enregistrer ».
///
/// Une adresse du réseau étendu ([personnesReseauEtendu]) que mes
/// abonnements ne connaissent pas : la même fiche, faite des
/// publications du réseau étendu que je peux voir (des comptes publics) ;
/// les autres restent un nombre.
class FicheRestaurant extends StatefulWidget {
  const FicheRestaurant({
    super.key,
    required this.nom,
    required this.sousTitre,
    required this.souvenirService,
    this.abonnementService,
    this.tableService,
    this.avisService,
    this.latitude,
    this.longitude,
    this.restaurantId,
    this.estEnvie = false,
    this.personnesReseauEtendu = 0,
    this.entrerDansTabl,
    this.onVoirSurLaCarte,
  });

  final String nom;

  /// "Italien · Rue du Pont 16, Liège".
  final String sousTitre;

  /// Où il est, s'on le sait : l'Itinéraire part de là, sinon de son nom et
  /// de son adresse.
  final double? latitude;
  final double? longitude;
  final SouvenirService souvenirService;

  /// Pour ouvrir le profil des proches.
  final AbonnementService? abonnementService;

  /// Pour « On y va ? » (proposer à une Table). `null` : pas de bouton.
  final TableService? tableService;

  /// Pour « Demander leur avis » à ceux qui y sont allés. `null` : pas de
  /// bouton.
  final AvisService? avisService;

  /// `null` pour un lieu qui n'est encore que dans l'annuaire : aucun avis.
  final String? restaurantId;
  final bool estEnvie;

  /// Les personnes du réseau étendu qui y sont allées, d'après la carte
  /// (0 : une adresse de mon réseau, ou ouverte d'ailleurs).
  final int personnesReseauEtendu;

  /// Pour un lieu de l'annuaire : le fait entrer dans Tabl et renvoie son
  /// identifiant (nécessaire pour le garder).
  final Future<String> Function()? entrerDansTabl;

  /// « Carte » : le montre sur la carte. `null` : pas de bouton.
  final VoidCallback? onVoirSurLaCarte;

  @override
  State<FicheRestaurant> createState() => _FicheRestaurantState();
}

class _FicheRestaurantState extends State<FicheRestaurant>
    with ActionsPublications<FicheRestaurant> {
  late String? _restaurantId = widget.restaurantId;
  late bool _estEnvie = widget.estEnvie;
  bool _envieEnCours = false;
  List<ResumeTable> _tables = const [];

  /// Les publications du réseau étendu que je peux voir, pour une
  /// adresse du réseau étendu.
  List<SouvenirFeed> _momentsEtendus = const [];

  @override
  SouvenirService get souvenirService => widget.souvenirService;

  @override
  AbonnementService? get abonnementService => widget.abonnementService;

  @override
  void initState() {
    super.initState();
    recharger();
    _chargerTables();
  }

  @override
  void recharger() {
    final id = _restaurantId;
    if (id == null) {
      setState(() => souvenirs = const []);
      return;
    }
    chargerMoments(
      () => widget.souvenirService.souvenirsDuRestaurant(id),
      vue: VueMoments.restaurant(id),
    );
    if (widget.personnesReseauEtendu > 0) _chargerReseauEtendu(id);
  }

  Future<void> _chargerReseauEtendu(String id) async {
    try {
      final moments = await widget.souvenirService.souvenirsDuReseauEtendu(id);
      if (mounted) setState(() => _momentsEtendus = moments);
    } catch (e) {
      // Sans elles, la fiche dit seulement combien y sont allés.
      debugPrint('FicheRestaurant: réseau étendu : $e');
    }
  }

  Future<void> _chargerTables() async {
    try {
      final tables = await widget.tableService?.mesTables() ?? const [];
      if (mounted) setState(() => _tables = tables);
    } catch (e) {
      debugPrint('FicheRestaurant: tables : $e');
    }
  }

  Future<void> _basculerEnvieRestaurant() async {
    if (_envieEnCours) return;
    setState(() => _envieEnCours = true);
    try {
      final id = _restaurantId ?? await widget.entrerDansTabl?.call();
      if (id == null) return;
      final envie = !_estEnvie;
      await widget.souvenirService.basculerEnvie(id, envie: envie);
      if (!mounted) return;
      setState(() {
        _restaurantId = id;
        _estEnvie = envie;
      });
      afficherMessage(context, messageEnvie(envie: envie));
    } catch (e) {
      debugPrint('FicheRestaurant: envie : $e');
      if (mounted) afficherErreur(context);
    } finally {
      if (mounted) setState(() => _envieEnCours = false);
    }
  }

  Future<void> _proposer(String ville) async {
    final c = TablCouleurs.of(context);
    final service = widget.tableService;
    if (service == null || _tables.isEmpty) return;
    final table = await showModalBottomSheet<ResumeTable>(
      context: context,
      backgroundColor: c.pleinBas,
      showDragHandle: true,
      builder: (contexte) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
            TablTokens.margeFeuille,
            0,
            TablTokens.margeFeuille,
            TablTokens.espaceM,
          ),
          children: [
            Text('Proposer ${widget.nom}', style: c.titreEcran),
            const SizedBox(height: 4),
            Text(
              'À quelle Table ? Elle répondra GO ou non, puis on trouvera la date.',
              style: c.detail,
            ),
            const SizedBox(height: TablTokens.espaceM),
            for (final t in _tables)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Text(
                  t.emoji ?? '🍽',
                  style: const TextStyle(fontSize: 22),
                ),
                title: Text(t.nom, style: c.corps),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: c.texteDetail,
                ),
                onTap: () => Navigator.of(contexte).pop(t),
              ),
          ],
        ),
      ),
    );
    if (table == null || !mounted) return;
    try {
      final resultat = await service.proposer(
        tableId: table.id,
        nomRestaurant: widget.nom,
        ville: ville,
      );
      if (!mounted) return;
      afficherMessage(
        context,
        resultat.dejaExistante
            ? 'Déjà proposé à ${table.nom}.'
            : 'Proposé à ${table.nom}.',
      );
    } catch (e) {
      debugPrint('FicheRestaurant: proposer : $e');
      if (mounted) afficherErreur(context);
    }
  }

  /// La liste de qui y est allé, chacun avec son nombre de visites.
  void _voirProches(List<ProcheFiche> proches) {
    final c = TablCouleurs.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.pleinBas,
      showDragHandle: true,
      builder: (contexte) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(
            TablTokens.margeFeuille,
            0,
            TablTokens.margeFeuille,
            TablTokens.espaceM,
          ),
          children: [
            Text('Qui y est allé', style: c.titreEcran),
            const SizedBox(height: TablTokens.espaceS),
            for (final p in proches)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: TablAvatar(
                  pseudo: p.pseudo,
                  photoUrl: p.photoUrl,
                  rayon: 20,
                ),
                title: Text(p.pseudo, style: c.corps),
                subtitle: Text(
                  p.fois == 1 ? 'Une fois' : '${p.fois} fois',
                  style: c.detail,
                ),
                onTap: abonnementService == null
                    ? null
                    : () {
                        Navigator.of(contexte).pop();
                        ouvrirProfilDe(p.id, p.pseudo);
                      },
              ),
          ],
        ),
      ),
    );
  }

  /// Tout ce qui a été noté ici, du plus récent au plus ancien : chacun
  /// sa ligne, jamais regroupées.
  void _voirRessort(List<PlatFiche> plats) {
    final c = TablCouleurs.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.pleinBas,
      showDragHandle: true,
      builder: (contexte) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(contexte).height * 0.85,
        ),
        child: SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(
              TablTokens.margeFeuille,
              0,
              TablTokens.margeFeuille,
              TablTokens.espaceM,
            ),
            children: [
              Text('Ce qui ressort', style: c.titreEcran),
              const SizedBox(height: TablTokens.espaceS),
              for (final (i, p) in plats.indexed)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: i == 0
                      ? null
                      : BoxDecoration(
                          border: Border(top: BorderSide(color: c.bordFin)),
                        ),
                  child: TablLignePlat(
                    plat: p,
                    onPresse: p.auteurId == null || abonnementService == null
                        ? null
                        : () {
                            Navigator.of(contexte).pop();
                            ouvrirProfilDe(p.auteurId!, p.pseudo);
                          },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Object _cleHero(SouvenirFeed s) => 'fiche-${s.id}';

  /// Une publication en grand : sa photo vole depuis sa carte.
  Future<void> _ouvrirMoment(SouvenirFeed s) => ouvrirPageMoment(
    context,
    souvenir: s,
    cleHero: _cleHero(s),
    souvenirService: souvenirService,
    onReagir: reagir,
    // On est déjà sur ce restaurant : on y revient.
    onOuvrirLieu: (_) => Navigator.of(context).pop(),
    onOuvrirPersonne: abonnementService == null
        ? null
        : (p) => ouvrirProfilDe(p.id, p.pseudo),
  );

  Widget _panneau(ResumeFiche r) {
    final c = TablCouleurs.of(context);
    Widget message(String texte) => Padding(
      padding: const EdgeInsets.symmetric(vertical: TablTokens.espaceM),
      child: Text(
        texte,
        textAlign: TextAlign.center,
        style: c.corps.copyWith(color: c.texteDetail),
      ),
    );
    if (souvenirs == null) {
      return erreurMoments != null
          ? message(messageErreurGenerique)
          : const Padding(
              padding: EdgeInsets.all(TablTokens.espaceL),
              child: CircularProgressIndicator(),
            );
    }
    if (r.estVide) {
      return message(
        widget.personnesReseauEtendu > 0
            ? menuReseauEtendu(widget.personnesReseauEtendu)
            : 'Aucun de vos abonnements n\'y est encore allé. '
                  'Enregistrez-la pour ne pas l\'oublier.',
      );
    }
    final note = r.note;
    final tendance = r.tendance;
    return TablPanneauNotes(
      parties: [
        if (note != null)
          TablNoteMenu(
            titre: note.titre,
            note: note.note,
            autre: note.autre,
            categories: r.categories,
          ),
        if (r.plats.isNotEmpty)
          TablRessortMenu(
            plats: r.plats.take(platsQuiDefilent).toList(),
            libelleTout: libelleToutLeRessort(r.plats.length),
            onTout: () => _voirRessort(r.plats),
          ),
        if (r.visites.isNotEmpty)
          TablVisitesMenu(
            visites: r.visites,
            tendance: tendance?.texte,
            hausse: tendance?.hausse ?? true,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final reseau = souvenirs ?? const <SouvenirFeed>[];
    // Une adresse du réseau étendu que mes abonnements ne connaissent
    // pas : ses publications visibles font la fiche.
    final etendu =
        widget.personnesReseauEtendu > 0 && !reseau.any((m) => !m.estAMoi);
    final moments = etendu ? [...reseau, ..._momentsEtendus] : reseau;
    final r = resumerFiche(moments, maintenant: DateTime.now());
    final lieu = lieuFiche(widget.sousTitre);
    final lien = lienItineraireIci(
      latitude: widget.latitude,
      longitude: widget.longitude,
      nom: widget.nom,
      adresse: lieu.adresse,
    );
    final recents = parDateDecroissante(moments);
    final classement = r.classement;
    final proches = etendu
        ? prochesReseauEtendu(widget.personnesReseauEtendu)
        : prochesFiche(r);
    final marges = MediaQuery.paddingOf(context);
    const espaceSection = 36.0;
    const bande = EdgeInsets.symmetric(horizontal: TablTokens.margeEcran);
    final itineraire = lien == null
        ? null
        : () => allerAuRestaurant(context, lien);
    // Demander un avis, c'est à ses abonnements : pas au réseau étendu.
    final demander =
        !etendu &&
            widget.avisService != null &&
            _restaurantId != null &&
            r.connaissent.isNotEmpty
        ? () => demanderUnAvis(
            context,
            avisService: widget.avisService!,
            restaurantId: _restaurantId!,
            nom: widget.nom,
            detail: widget.sousTitre,
            proches: r.connaissent,
          )
        : null;

    return Scaffold(
      backgroundColor: c.fond,
      body: Stack(
        children: [
          ListView(
            padding: EdgeInsets.only(
              top: marges.top + 64,
              bottom: marges.bottom + 120,
            ),
            children: [
              Padding(
                padding: bande,
                child: TablMenuFiche(
                  nom: widget.nom,
                  genre: lieu.genre,
                  panneau: _panneau(r),
                ),
              ),
              if (recents.isNotEmpty) ...[
                const SizedBox(height: espaceSection),
                Padding(
                  padding: bande,
                  child: TablTitreSectionFiche(
                    titre: 'Publications',
                    compte: '${recents.length}',
                  ),
                ),
                const SizedBox(height: 12),
                TablPublicationsFiche(
                  publications: [
                    for (final m in recents)
                      (
                        cleHero: _cleHero(m),
                        photoUrl: m.photoUrl,
                        note: noteLisibleMoment(m),
                        pseudo: pseudoFiche(m),
                        photoAuteur: m.auteurPhotoUrl,
                        quand: moisLisibleSouvenir(m.dateVisite),
                      ),
                  ],
                  onOuvrir: (i) => _ouvrirMoment(recents[i]),
                ),
              ],
              if (classement != null) ...[
                const SizedBox(height: espaceSection),
                Padding(
                  padding: bande,
                  child: TablTitreSectionFiche(
                    titre: classement.titre,
                    detail: classement.detail,
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: bande,
                  child: TablClassementFiche(
                    rangs: classement.rangs,
                    onPresse: abonnementService == null
                        ? null
                        : (rang) => ouvrirProfilDe(rang.id!, rang.pseudo),
                  ),
                ),
              ],
              if (lieu.adresse.isNotEmpty || r.connaissent.isNotEmpty) ...[
                const SizedBox(height: espaceSection),
                const Padding(
                  padding: bande,
                  child: TablTitreSectionFiche(titre: 'Infos'),
                ),
                const SizedBox(height: 12),
              ],
              if (lieu.adresse.isNotEmpty)
                Padding(
                  padding: bande,
                  child: TablInfosFiche(
                    lignes: [
                      LigneInfoFiche(
                        icone: Icons.place_outlined,
                        titre: lieu.adresse,
                        detail: itineraire == null ? null : 'Itinéraire',
                        onPresse: itineraire,
                      ),
                    ],
                  ),
                ),
              if (r.connaissent.isNotEmpty) ...[
                if (lieu.adresse.isNotEmpty) const SizedBox(height: 12),
                Padding(
                  padding: bande,
                  child: TablProchesFiche(
                    visages: [
                      for (final p in r.connaissent.take(5))
                        BullePersonne(pseudo: p.pseudo, photoUrl: p.photoUrl),
                    ],
                    titre: proches.titre,
                    detail: proches.detail,
                    onVoir: () => _voirProches(r.connaissent),
                    onDemander: demander,
                  ),
                ),
              ],
            ],
          ),
          // En bas, la barre, sur un fondu du papier.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [c.fond.withValues(alpha: 0), c.fond],
                          stops: const [0, 0.6],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(14, 40, 14, marges.bottom + 14),
                  child: TablBarreFiche(
                    gardee: _estEnvie,
                    onGarder: _basculerEnvieRestaurant,
                    onYVa: widget.tableService != null && _tables.isNotEmpty
                        ? () => _proposer(lieu.ville)
                        : null,
                    emojisTables: [for (final t in _tables) ?t.emoji],
                    onItineraire: itineraire,
                    detailItineraire: lieu.adresse.isEmpty
                        ? null
                        : lieu.adresse,
                  ),
                ),
              ],
            ),
          ),
          // En haut, un fondu du papier sous l'heure et les boutons : ce
          // qui défile y disparaît.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: marges.top + 60,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [c.fond, c.fond.withValues(alpha: 0)],
                    stops: const [0.6, 1],
                  ),
                ),
              ),
            ),
          ),
          // En haut, le retour et la carte, en verre.
          Positioned(
            top: marges.top + 8,
            left: 14,
            right: 14,
            child: Row(
              children: [
                TablBoutonVerre(
                  icone: Icons.arrow_back_rounded,
                  libelle: 'Retour',
                  onPresse: () => Navigator.of(context).pop(),
                ),
                const Spacer(),
                if (widget.onVoirSurLaCarte != null)
                  TablBoutonVerre(
                    icone: Icons.map_outlined,
                    libelle: 'Voir sur la carte',
                    onPresse: () {
                      Navigator.of(context).pop();
                      widget.onVoirSurLaCarte!();
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// « Itinéraire » : l'application de plans s'ouvre vers [lien] ; si le
/// téléphone ne peut pas, on le dit. Pour la fiche et l'Explorer.
Future<void> allerAuRestaurant(BuildContext context, Uri lien) async {
  try {
    if (await ouvrirItineraire(lien)) return;
  } catch (e) {
    debugPrint('Itinéraire : $e');
  }
  if (context.mounted) {
    afficherMessage(context, 'Impossible d\'ouvrir l\'application de plans.');
  }
}
