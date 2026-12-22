import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import '../navigation/transitions.dart';
import 'actions_publications.dart';
import 'feuille_demander_avis.dart';
import 'feuille_proposer.dart';
import 'formulaire_infos.dart';
import 'page_publications.dart';
import 'parcours_creation.dart';

import '../l10n/textes.dart';

/// Ouvre la fiche d'un restaurant, en page : d'où qu'on vienne (Fil,
/// profil, liste), c'est la même. Voir [FicheRestaurant]. [surLaCarte] :
/// depuis l'Explorer, elle monte en feuille sur la carte, qui reste
/// dessinée dessous (la carte Mapbox n'est pas recréée), sous un en-tête
/// fait du nom et de [detail] (cuisine · quartier · distance ; maquette
/// « Explorer, carte et liste », piste C, 2026-12-22).
Future<void> ouvrirFeuilleRestaurant(
  BuildContext context, {
  required String nom,
  required String sousTitre,
  required SouvenirService souvenirService,
  AbonnementService? abonnementService,
  AvisService? avisService,
  String? restaurantId,
  double? latitude,
  double? longitude,
  bool estEnvie = false,
  bool surLaCarte = false,
  String? detail,
  int personnesReseauEtendu = 0,
  Future<String> Function()? entrerDansTabl,
  VoidCallback? onVoirSurLaCarte,
  String? momentAOuvrir,
}) {
  FicheRestaurant fiche({ScrollController? defilement}) => FicheRestaurant(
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
    avisService: avisService,
    onVoirSurLaCarte: onVoirSurLaCarte,
    momentAOuvrir: momentAOuvrir,
    defilement: defilement,
  );
  if (!surLaCarte) {
    // Glisser vers la droite, de n'importe où, la referme (comme une
    // publication ouverte).
    return Navigator.of(context).push(ouvrirEnGlissant<void>((_) => fiche()));
  }
  // Glissée vers le bas depuis son haut, elle se referme ; vers la
  // droite aussi.
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    builder: (feuille) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 1,
      minChildSize: 0,
      snap: true,
      builder: (feuille, defilement) => TablFeuilleFiche(
        nom: nom,
        detail: detail ?? sousTitre,
        onFermer: () => Navigator.of(feuille).pop(),
        child: fiche(defilement: defilement),
      ),
    ),
  );
}

/// La fiche d'un restaurant (artefacts « Fiche Resto v36 », puis « 39a ») :
/// d'abord le menu — la note de l'année et ses cinq catégories, qui montent
/// de zéro, ce qui ressort (ce que chacun a noté lui-même, qui défile), les
/// dernières visites, le prix et ce qu'on y a vu, les proches qui y sont
/// allés —, puis l'adresse, les publications, le classement et, si j'y suis
/// allé, le formulaire ([FormulaireInfos]). En bas, « On y va ? »
/// (proposer à quelqu'un que je suis) et « Enregistrer ». Rien ne tourne pendant le chargement : la page est là,
/// les notes à « 0,0 ».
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
    this.avisService,
    this.latitude,
    this.longitude,
    this.restaurantId,
    this.estEnvie = false,
    this.personnesReseauEtendu = 0,
    this.entrerDansTabl,
    this.onVoirSurLaCarte,
    this.momentAOuvrir,
    this.defilement,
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

  /// Une publication à ouvrir dès que la fiche l'a lue (la photo d'une
  /// adresse touchée dans une liste) : on la voit tout de suite, la fiche
  /// derrière ; `null` : la fiche seule.
  final String? momentAOuvrir;

  /// Posée en feuille sur la carte de l'Explorer : la feuille la fait
  /// défiler et a son en-tête (ni retour ni carte en haut). `null` : en
  /// page.
  final ScrollController? defilement;

  @override
  State<FicheRestaurant> createState() => _FicheRestaurantState();
}

class _FicheRestaurantState extends State<FicheRestaurant>
    with ActionsPublications<FicheRestaurant> {
  late String? _restaurantId = widget.restaurantId;
  late bool _estEnvie = widget.estEnvie;

  /// La publication d'où vient mon enregistrement (TikTok, Instagram…) :
  /// « Voir sur TikTok » en haut, tant que le restaurant est enregistré.
  PublicationPartagee? _publication;
  bool _envieEnCours = false;

  /// À qui proposer « On y va ? » : les comptes que je suis.
  List<ProfilPublic> _personnes = const [];

  /// D'où je pars, pour la distance et la durée du trajet ; `null` :
  /// inconnu (pas d'autorisation, pas de signal).
  Coordonnees? _position;

  /// Le trajet choisi ; tant que je n'ai pas choisi, d'après la distance.
  bool? _aPiedChoisi;

  /// Les publications du réseau étendu que je peux voir, pour une
  /// adresse du réseau étendu.
  List<SouvenirFeed> _momentsEtendus = const [];

  /// Toutes les visites de mon réseau, quand il y en a plus que de moments
  /// chargés : c'est d'elles que sortent les comptes.
  List<SouvenirFeed>? _toutesLesVisites;

  /// Ce que l'app sait de l'adresse, en plus des moments. Rien tant que ce
  /// n'est pas lu (ou si ça ne se lit pas) : la fiche s'en passe.
  late final _fiche = FournisseurServices.maybeOf(context)?.ficheRestaurant;
  ComptesInfos _infos = const ComptesInfos();
  List<PlaceRestaurant> _places = const [];
  ReponseInfos? _maReponse;

  /// Qui y a publié le premier moment (« Découvert par ») ; lu quand
  /// [_decouverteLue]. Illisible : pas de ligne ([_sansDecouverte]).
  Decouverte? _decouverte;
  bool _decouverteLue = false;
  bool _sansDecouverte = false;

  /// Les badges, relatifs à mes abonnements ; aucun tant qu'ils se lisent.
  BadgesFiche _badges = (gauche: null, droite: null);

  /// « Ajouter mon moment ici » : la création est ouverte.
  bool _creationEnCours = false;

  /// On sait si j'ai déjà répondu : le formulaire peut se montrer.
  bool _reponseLue = false;
  bool _formulaireFini = false;

  @override
  SouvenirService get souvenirService => widget.souvenirService;

  @override
  AbonnementService? get abonnementService => widget.abonnementService;

  @override
  void initState() {
    super.initState();
    recharger();
    _chargerPersonnes();
    _chargerPosition();
    _chargerFiche();
  }

  void _chargerFiche() {
    final id = _restaurantId;
    final fiche = _fiche;
    // Pas encore dans Tabl : personne n'a pu y publier de moment.
    if (id == null && fiche != null) _decouverteLue = true;
    if (id == null || fiche == null) return;
    Future<void> lire<T>(
      String quoi,
      Future<T> lecture,
      void Function(T) garder,
    ) async {
      try {
        final lu = await lecture;
        if (mounted) setState(() => garder(lu));
      } catch (e) {
        debugPrint('FicheRestaurant: $quoi : $e');
      }
    }

    lire('infos', fiche.infos(id), (lu) => _infos = lu);
    lire('classement', fiche.classement(id), (lu) => _places = lu);
    fiche
        .decouverte(id)
        .then(
          (lu) {
            if (!mounted) return;
            setState(() {
              _decouverte = lu;
              _decouverteLue = true;
            });
          },
          onError: (Object e) {
            debugPrint('FicheRestaurant: découverte : $e');
            if (mounted) setState(() => _sansDecouverte = true);
          },
        );
    lire(
      'badges',
      fiche.restaurantsDeMesAbonnements(),
      (lu) => _badges = badgesFiche(id, lu),
    );
    final partage = FournisseurServices.maybeOf(context)?.partage;
    if (partage != null) {
      lire('publication', partage.source(id), (lu) => _publication = lu);
    }
    lire(tr.maReponse, fiche.maReponse(id), (lu) {
      _maReponse = lu;
      _reponseLue = true;
    });
  }

  /// Le formulaire s'est replié : ce que tous ont vu a pu changer.
  Future<void> _finirFormulaire() async {
    setState(() => _formulaireFini = true);
    try {
      final infos = await _fiche!.infos(_restaurantId!);
      if (mounted) setState(() => _infos = infos);
    } catch (e) {
      debugPrint('FicheRestaurant: infos : $e');
    }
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
    ).then((_) {
      _chargerToutesLesVisites(id);
      _ouvrirLeMomentDemande();
      // Ouverte d'ailleurs que la carte (Fil, recherche, profil) : mes
      // abonnements n'y sont pas allés, le réseau étendu peut-être. Après
      // les moments, voulu : une adresse de mon réseau ne lui demande rien.
      final lus = souvenirs;
      if (mounted &&
          widget.personnesReseauEtendu == 0 &&
          lus != null &&
          !lus.any((m) => !m.estAMoi)) {
        _chargerReseauEtendu(id);
      }
    });
    if (widget.personnesReseauEtendu > 0) _chargerReseauEtendu(id);
  }

  /// Un restaurant très fréquenté : seuls ses derniers moments sont
  /// chargés, il faut les compter tous.
  Future<void> _chargerToutesLesVisites(String id) async {
    if (!mounted) return;
    if ((souvenirs?.length ?? 0) < nombreMaxSouvenirsCharges) {
      if (_toutesLesVisites != null) setState(() => _toutesLesVisites = null);
      return;
    }
    try {
      final toutes = await widget.souvenirService.visitesDuRestaurant(id);
      if (mounted && toutes.length >= souvenirs!.length) {
        setState(() => _toutesLesVisites = toutes);
      }
    } catch (e) {
      // Sans elles, la fiche compte les derniers moments.
      debugPrint('FicheRestaurant: toutes les visites : $e');
    }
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

  Future<void> _chargerPersonnes() async {
    final service =
        widget.abonnementService ??
        FournisseurServices.maybeOf(context)?.abonnements;
    if (service == null || _fiche == null) return;
    try {
      final relations = await service.abonnesEtAbonnements();
      if (!mounted) return;
      setState(() => _personnes = personnesAProposer(relations.abonnements));
    } catch (e) {
      debugPrint('FicheRestaurant: personnes : $e');
    }
  }

  Future<void> _chargerPosition() async {
    if (widget.latitude == null || widget.longitude == null) return;
    final position = await FournisseurServices.maybeOf(
      context,
    )?.position.positionActuelle();
    if (position != null && mounted) setState(() => _position = position);
  }

  /// « On y va ? » : à qui, quand.
  Future<void> _proposer() async {
    final fiche = _fiche;
    if (fiche == null) return;
    await proposerUnRestaurant(
      context,
      fiche: fiche,
      restaurantId: () async {
        final id = _restaurantId ?? await widget.entrerDansTabl?.call();
        if (id != null && mounted) setState(() => _restaurantId = id);
        return id;
      },
      nom: widget.nom,
      personnes: _personnes,
    );
  }

  void _ouvrirPublication(PublicationPartagee publication) =>
      _ouvrirPublicationDe(context, publication);

  Future<void> _basculerEnvieRestaurant() async {
    if (_envieEnCours) return;
    // Aussitôt, comme sur la carte et dans le Fil : le bouton change, le
    // message le dit ; la base suit (une seconde sans rien pour une adresse
    // pas encore dans Tabl). En cas d'échec, il revient.
    final envie = !_estEnvie;
    setState(() {
      _envieEnCours = true;
      _estEnvie = envie;
    });
    afficherMessage(context, messageEnvie(envie: envie));
    try {
      final id = _restaurantId ?? await widget.entrerDansTabl?.call();
      if (id == null) throw StateError('Restaurant introuvable.');
      await widget.souvenirService.basculerEnvie(id, envie: envie);
      if (!mounted) return;
      setState(() => _restaurantId = id);
    } catch (e) {
      debugPrint('FicheRestaurant: envie : $e');
      if (mounted) {
        setState(() => _estEnvie = !envie);
        afficherErreur(context);
      }
    } finally {
      if (mounted) setState(() => _envieEnCours = false);
    }
  }

  /// « Ajouter mon moment ici » : la création, ce restaurant déjà choisi.
  /// Publié, la fiche se relit (la découverte est peut-être la mienne).
  Future<void> _ajouterMonMoment() async {
    if (_creationEnCours) return;
    _creationEnCours = true;
    try {
      final id = _restaurantId ?? await widget.entrerDansTabl?.call();
      if (id == null || !mounted) return;
      final nouveau = _restaurantId == null;
      if (nouveau) setState(() => _restaurantId = id);
      final lieu = lieuFiche(widget.sousTitre);
      final resultat = await ParcoursCreation.avecLesServices(
        context,
        lieuPropose: LieuRestaurant(
          nom: widget.nom,
          ville: lieu.ville,
          restaurantId: id,
          adresse: lieu.adresse,
          latitude: widget.latitude,
          longitude: widget.longitude,
        ),
      );
      if (!mounted) return;
      final suite = resultat == null ? null : suiteApresCloche(resultat);
      if (suite?.message case final message?) afficherMessage(context, message);
      if (nouveau || (suite?.montrerLeFil ?? false)) {
        recharger();
        _chargerFiche();
      }
    } catch (e) {
      debugPrint('FicheRestaurant: ajouter mon moment : $e');
      if (mounted) afficherErreur(context);
    } finally {
      _creationEnCours = false;
    }
  }

  /// La ligne « Découvert par » ; sa place tant qu'elle se lit ; rien
  /// sans elle.
  Widget? _ligneDecouverte() {
    if (_fiche == null || _sansDecouverte) return null;
    if (!_decouverteLue) {
      return const SizedBox(
        key: ValueKey('découverte en lecture'),
        height: TablDecouvertPar.hauteur,
      );
    }
    final l = ligneDecouverte(_decouverte);
    return TablDecouvertPar(
      key: ValueKey(l.libelle),
      debut: l.debut,
      nom: l.nom,
      fin: l.fin,
      libelle: l.libelle,
      libre: l.libre,
      personne: l.personne,
      onPresse: switch (_decouverte) {
        Decouverte(personneId: final id?, pseudo: final pseudo?) =>
          () => ouvrirProfilDe(id, pseudo),
        _ => null,
      },
    );
  }

  /// Un badge dans un coin du menu ; le toucher les explique tous.
  Widget? _badge(BadgeFiche? b, {required double angle}) => b == null
      ? null
      : TablBadgeFiche(
          key: ValueKey(b.titre),
          haut: b.haut,
          avant: b.avant,
          grand: b.grand,
          apres: b.apres,
          bas: b.bas,
          or: b.or,
          angle: angle,
          libelle: '${b.titre} : ${b.detail}',
          onPresse: _voirBadges,
        );

  /// Ce que veut dire chaque badge de la fiche.
  void _voirBadges() {
    final c = TablCouleurs.of(context);
    final badges = [?_badges.gauche, ?_badges.droite];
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
            TablTokens.espaceL,
          ),
          children: [
            for (final b in badges) ...[
              Text(b.titre, style: c.nom),
              const SizedBox(height: TablTokens.espaceXs),
              Text(b.detail, style: c.corps.copyWith(color: c.texteDetail)),
              const SizedBox(height: TablTokens.espaceM),
            ],
          ],
        ),
      ),
    );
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
            Text(tr.quiYEstAlle, style: c.titreEcran),
            const SizedBox(height: TablTokens.espaceS),
            for (final p in proches)
              ListTile(
                contentPadding: EdgeInsets.zero,
                // Profil : toute la ligne ouvre son profil (onTap, plus bas).
                leading: TablAvatar(
                  pseudo: p.pseudo,
                  photoUrl: p.photoUrl,
                  rayon: 20,
                ),
                title: Text(p.pseudo, style: c.corps),
                subtitle: Text(
                  p.fois == 1 ? tr.uneFois : tr.foisFois(p.fois),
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

  /// Tout ce qu'on y a vu, sans dire par combien de personnes. Qui y est allé
  /// (et a déjà dit ce qu'il a vu) touche une info pour la confirmer ou
  /// dire « Pas d'accord » ([peutDonnerAvis]).
  void _voirInfos(List<LabelFiche> infos, {required bool peutDonnerAvis}) {
    final c = TablCouleurs.of(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.pleinBas,
      showDragHandle: true,
      builder: (contexte) => StatefulBuilder(
        builder: (contexte, rafraichir) => ConstrainedBox(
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
                Text(tr.vuSurPlace, style: c.titreEcran),
                const SizedBox(height: TablTokens.espaceS),
                for (final label in infos)
                  if (InfoRestaurant.deCle(label.cle) case final info?)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: TablRondInfo(cle: label.cle),
                      title: Text(label.libelle, style: c.corps),
                      subtitle: switch (libelleMonAvis(
                        monAvis(_maReponse, info),
                      )) {
                        final avis? => Text(avis, style: c.detail),
                        null => null,
                      },
                      trailing: peutDonnerAvis
                          ? Icon(Icons.chevron_right, color: c.texteDetail)
                          : null,
                      onTap: peutDonnerAvis
                          ? () async {
                              await _avisSurInfo(label, info);
                              if (contexte.mounted) rafraichir(() {});
                            }
                          : null,
                    ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Une info en grand, « Je confirme » et « Pas d'accord » (maquette
  /// « 39a »).
  Future<void> _avisSurInfo(LabelFiche label, InfoRestaurant info) {
    final c = TablCouleurs.of(context);
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: c.pleinBas,
      showDragHandle: true,
      builder: (contexte) {
        final mien = monAvis(_maReponse, info);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              TablTokens.margeFeuille,
              0,
              TablTokens.margeFeuille,
              TablTokens.espaceL,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    TablRondInfo(cle: label.cle),
                    const SizedBox(width: 14),
                    Expanded(child: Text(label.libelle, style: c.titreEcran)),
                  ],
                ),
                const SizedBox(height: TablTokens.espaceL),
                TablAvisInfo(
                  confirme: mien == AvisInfo.confirme,
                  conteste: mien == AvisInfo.pasDAccord,
                  onConfirmer: () =>
                      _donnerAvis(contexte, info, mien, AvisInfo.confirme),
                  onContester: () =>
                      _donnerAvis(contexte, info, mien, AvisInfo.pasDAccord),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Retoucher son avis le retire.
  Future<void> _donnerAvis(
    BuildContext feuille,
    InfoRestaurant info,
    AvisInfo? mien,
    AvisInfo choisi,
  ) async {
    // Aussitôt : la feuille se ferme, l'avis compte, le message le dit ;
    // l'envoi suit (un double toucher envoyait deux fois, et rien ne
    // bougeait le temps du réseau).
    if (_avisEnCours) return;
    _avisEnCours = true;
    final avant = _maReponse;
    final avis = mien == choisi ? null : choisi;
    final reponse = avecAvis(_maReponse, info, avis);
    setState(() => _maReponse = reponse.enregistreeLe(DateTime.now()));
    if (feuille.mounted) Navigator.of(feuille).pop();
    afficherMessage(context, messageAvis(avis));
    try {
      await _fiche!.repondre(_restaurantId!, reponse);
      final infos = await _fiche.infos(_restaurantId!);
      if (mounted) setState(() => _infos = infos);
    } catch (e) {
      debugPrint('FicheRestaurant: avis : $e');
      if (mounted) {
        setState(() => _maReponse = avant);
        afficherErreur(context);
      }
    } finally {
      _avisEnCours = false;
    }
  }

  bool _avisEnCours = false;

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
              Text(tr.ceQuiRessort, style: c.titreEcran),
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
                    onPresse: p.auteurId == null && ouvrirMonProfil == null
                        ? null
                        : () {
                            Navigator.of(contexte).pop();
                            _ouvrirAuteurPlat(p);
                          },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Qui a noté ce plat : son profil ; le mien (sans id) : mon onglet
  /// Profil.
  void _ouvrirAuteurPlat(PlatNote p) {
    final id = p.auteurId;
    if (id == null) {
      ouvrirMonProfil?.call();
    } else {
      ouvrirProfilDe(id, p.pseudo);
    }
  }

  /// La publication demandée ([FicheRestaurant.momentAOuvrir]), une
  /// seule fois : parmi celles de la fiche (on glisse de l'une à l'autre),
  /// sinon lue à part (un compte public que je ne suis pas).
  bool _momentDemandeOuvert = false;

  Future<void> _ouvrirLeMomentDemande() async {
    final id = widget.momentAOuvrir;
    if (id == null || _momentDemandeOuvert || !mounted) return;
    _momentDemandeOuvert = true;
    final recents = parDateDecroissante(souvenirs ?? const <SouvenirFeed>[]);
    final present = recents.where((m) => m.id == id).firstOrNull;
    if (present != null) {
      await _ouvrirMoment(present, recents);
      return;
    }
    try {
      final lu = await widget.souvenirService.souvenir(id);
      if (lu != null && mounted) await _ouvrirMoment(lu, [lu]);
    } catch (e) {
      debugPrint('FicheRestaurant: moment demandé : $e');
    }
  }

  /// Les publications de la fiche ([recents], dans leur ordre) comme dans
  /// le Feed — la même page que celles d'un profil —, ouvertes sur [s] ;
  /// on revient à la fiche en glissant vers la droite (2026-12-07).
  Future<void> _ouvrirMoment(SouvenirFeed s, List<SouvenirFeed> recents) =>
      ouvrirPagePublications(
        context,
        moments: recents,
        depart: s.id,
        changements: souvenirsSuivis,
        aJour: (m) =>
            souvenirs?.where((x) => x.id == m.id).firstOrNull ??
            _momentsEtendus.where((x) => x.id == m.id).firstOrNull ??
            m,
        publication: (m) => construirePublication(
          m,
          contexte: ContextePublication.feed,
          // On est déjà sur ce restaurant : on y revient.
          onOuvrirLieu: () => Navigator.of(context).maybePop(),
        ),
      );

  /// Les publications du réseau étendu sont une liste à part : une
  /// réaction, un commentaire la mettent à jour aussi.
  @override
  void remplacer(SouvenirFeed souvenir) {
    if (_momentsEtendus.any((s) => s.id == souvenir.id)) {
      setState(() {
        _momentsEtendus = [
          for (final s in _momentsEtendus)
            if (s.id == souvenir.id) souvenir else s,
        ];
      });
    }
    super.remplacer(souvenir);
  }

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
      // La note montera de zéro (la maquette 39a) ; d'ici là, le reflet des
      // formes grises dit que ça charge (un « 0,0 » seul ressemblait à une
      // mauvaise note).
      return erreurMoments != null
          ? message(messageErreurGenerique)
          : TablReflet(
              child: TablPanneauNotes(
                parties: [TablNoteMenu(titre: tr.note, note: '0,0', autre: '')],
              ),
            );
    }
    if (r.estVide) {
      // Personne n'y a publié de moment sur Tabl : la découverte est à
      // prendre.
      final personne =
          _decouverteLue &&
          _decouverte == null &&
          widget.personnesReseauEtendu == 0;
      return TablMenuVide(
        titre: personne ? menuPersonne.titre : null,
        texte: personne
            ? menuPersonne.texte
            : widget.personnesReseauEtendu > 0
            ? menuReseauEtendu(widget.personnesReseauEtendu)
            : tr.aucunDeVosAbonnementsN,
        libelleAjouter: ajouterMonMomentIci,
        onAjouter: FournisseurServices.maybeOf(context) == null
            ? null
            : _ajouterMonMoment,
        contour: !personne,
      );
    }
    if (r.sansNotes) return const SizedBox(width: double.infinity);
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
            onPresseAuteur: _ouvrirAuteurPlat,
          ),
        if (r.montrerVisites)
          TablVisitesMenu(
            visites: r.visites,
            onPresseVisite: (i) {
              final id = r.idsVisites.elementAtOrNull(i);
              if (id != null) ouvrirProfilDe(id, r.visites[i].pseudo);
            },
            tendance: tendance?.texte,
            hausse: tendance?.hausse ?? true,
          ),
      ],
    );
  }

  /// Une envie venue d'une publication (TikTok, Instagram…) : de quoi la
  /// revoir.
  Widget? _pilulePublication() => switch (_publication) {
    final publication? when _estEnvie => TablPiluleVerre(
      icone: Icons.play_circle_outline_rounded,
      libelle: libelleVoirPublication(publication.plateforme),
      onPresse: () => _ouvrirPublication(publication),
    ),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final reseau = souvenirs ?? const <SouvenirFeed>[];
    // Une adresse du réseau étendu que mes abonnements ne connaissent
    // pas : ses publications visibles (des comptes publics) font la fiche.
    final personnesEtendues = personnesDuReseauEtendu(
      widget.personnesReseauEtendu,
      _momentsEtendus,
    );
    final etendu = personnesEtendues > 0 && !reseau.any((m) => !m.estAMoi);
    final moments = etendu ? [...reseau, ..._momentsEtendus] : reseau;
    final r = resumerFiche(
      etendu ? moments : _toutesLesVisites ?? moments,
      maintenant: DateTime.now(),
      places: _places,
    );
    final labels = labelsFiche(_infos);
    final prix = prixFiche(_infos);
    final lieu = lieuFiche(widget.sousTitre);
    final position = _position;
    final metres = position == null
        ? null
        : distanceEnMetres(
            position.latitude,
            position.longitude,
            widget.latitude!,
            widget.longitude!,
          );
    final durees = metres == null ? null : dureesTrajet(metres);
    final aPied = _aPiedChoisi ?? aPiedParDefaut(metres);
    final lien = lienItineraireIci(
      latitude: widget.latitude,
      longitude: widget.longitude,
      nom: widget.nom,
      adresse: lieu.adresse,
      ville: lieu.ville,
      aPied: aPied,
    );
    final recents = parDateDecroissante(moments);
    final classement = r.classement;
    final proches = etendu
        ? prochesReseauEtendu(personnesEtendues)
        : prochesFiche(r);
    final marges = MediaQuery.paddingOf(context);
    // En feuille sur la carte : son en-tête tient lieu de haut de page.
    final enFeuille = widget.defilement != null;
    const espaceSection = 36.0;
    const bande = EdgeInsets.symmetric(horizontal: TablTokens.margeEcran);
    final itineraire = lien == null
        ? null
        : () => allerAuRestaurant(context, lien);
    // Un lieu personnel n'a pas de fiche : c'est toujours un restaurant.
    final onYVa =
        _fiche != null &&
            (_restaurantId != null || widget.entrerDansTabl != null)
        ? _proposer
        : null;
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
      body: TablColonne(
        child: Stack(
          // Toute la page, même courte : la barre reste en bas.
          fit: StackFit.expand,
          children: [
            // Une colonne, pas une liste : la fiche est courte, et ce qui est
            // déjà arrivé ne doit pas rejouer son entrée au retour.
            SingleChildScrollView(
              controller: widget.defilement,
              padding: EdgeInsets.only(
                top: enFeuille ? 14 : marges.top + 64,
                bottom: marges.bottom + 120,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (enFeuille)
                    if (_pilulePublication() case final pilule?)
                      Padding(
                        padding: bande.copyWith(bottom: 12),
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: pilule,
                        ),
                      ),
                  Padding(
                    padding: bande,
                    child: TablMenuFiche(
                      nom: widget.nom,
                      genre: lieu.genre,
                      decouverte: _ligneDecouverte(),
                      badgeGauche: _badge(_badges.gauche, angle: -8),
                      badgeDroite: _badge(_badges.droite, angle: 6),
                      panneau: AnimatedSize(
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: _panneau(r),
                      ),
                      suite: [
                        if (prix != null || labels.isNotEmpty)
                          TablApparition(
                            key: const ValueKey('infos'),
                            deplie: true,
                            child: TablPrixEtInfosFiche(
                              prix: prix,
                              detailPrix: prix == null
                                  ? null
                                  : tranchesPrix[prix - 1].libelle,
                              infos: labels,
                              onVoir: labels.isEmpty
                                  ? null
                                  : () => _voirInfos(
                                      labels,
                                      peutDonnerAvis: peutDonnerSonAvis(
                                        maDerniere: r.maDerniere,
                                        reponse: _maReponse,
                                        formulaireFini: _formulaireFini,
                                      ),
                                    ),
                            ),
                          ),
                        if (r.connaissent.isNotEmpty)
                          TablApparition(
                            key: const ValueKey('proches'),
                            deplie: true,
                            retard: const Duration(milliseconds: 120),
                            child: TablProchesFiche(
                              nombre: proches.nombre,
                              texte: proches.texte,
                              libelleDemander: proches.demander,
                              habitues: proches.habitues,
                              nombreHabitues: etendu ? 0 : r.yRetournent.length,
                              visages: [
                                for (final p in r.connaissent)
                                  BullePersonne(
                                    pseudo: p.pseudo,
                                    photoUrl: p.photoUrl,
                                    onPresse: () =>
                                        ouvrirProfilDe(p.id, p.pseudo),
                                  ),
                              ],
                              onVoir: () => _voirProches(r.connaissent),
                              onDemander: demander,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (lieu.adresse.isNotEmpty)
                    Padding(
                      padding: bande.copyWith(top: 12),
                      child: TablAdresseFiche(
                        adresse: lieu.rue,
                        ville: lieu.ville,
                        distance: metres == null
                            ? null
                            : distanceLisible(metres),
                        dureeAPied: durees?.aPied,
                        dureeEnVoiture: durees?.enVoiture,
                        aPied: aPied,
                        onChoisirAPied: (choix) =>
                            setState(() => _aPiedChoisi = choix),
                        onItineraire: itineraire,
                      ),
                    ),
                  if (recents.isNotEmpty)
                    TablApparition(
                      key: const ValueKey('publications'),
                      deplie: true,
                      retard: const Duration(milliseconds: 220),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: espaceSection),
                          Padding(
                            padding: bande,
                            child: TablTitreSectionFiche(
                              titre: tr.publications,
                              compte:
                                  '${_toutesLesVisites?.length ?? recents.length}',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TablPublicationsFiche(
                            publications: [
                              for (final m in recents)
                                (
                                  photoUrl: m.photoPetite,
                                  note: noteLisibleMoment(m),
                                  pseudo: pseudoFiche(m),
                                  photoAuteur: m.auteurPhotoUrl,
                                  quand: moisLisibleSouvenir(m.dateVisite),
                                ),
                            ],
                            onOuvrir: (i) => _ouvrirMoment(recents[i], recents),
                            onOuvrirAuteur: (i) => ouvrirProfil(recents[i]),
                          ),
                        ],
                      ),
                    ),
                  if (classement != null)
                    TablApparition(
                      key: const ValueKey('classement'),
                      deplie: true,
                      retard: const Duration(milliseconds: 320),
                      child: Padding(
                        padding: bande.copyWith(top: espaceSection),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TablTitreSectionFiche(titre: tr.classement),
                            const SizedBox(height: 12),
                            TablClassementFiche(
                              roi: classement.roi,
                              rangs: classement.rangs,
                              maPlace: classement.maPlace,
                              onPresse: abonnementService == null
                                  ? null
                                  : (rang) => switch (rang.id) {
                                      final id? => ouvrirProfilDe(
                                        id,
                                        rang.pseudo,
                                      ),
                                      null => ouvrirMonProfil?.call(),
                                    },
                              onPresseRoi: switch ((
                                classement.idRoi,
                                classement.roi,
                              )) {
                                (final id?, final roi?) => () => ouvrirProfilDe(
                                  id,
                                  roi.pseudo,
                                ),
                                (null, _?) => ouvrirMonProfil,
                                _ => null,
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_reponseLue &&
                      !_formulaireFini &&
                      demanderInfos(
                        maDerniere: r.maDerniere,
                        reponse: _maReponse,
                      ))
                    Padding(
                      padding: bande.copyWith(top: espaceSection),
                      child: FormulaireInfos(
                        precedente: _maReponse,
                        onEnvoyer: (reponse) async {
                          await _fiche!.repondre(_restaurantId!, reponse);
                          _maReponse = reponse.enregistreeLe(DateTime.now());
                        },
                        onFini: _finirFormulaire,
                      ),
                    ),
                ],
              ),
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
                    padding: EdgeInsets.fromLTRB(
                      14,
                      40,
                      14,
                      marges.bottom + 14,
                    ),
                    child: TablBarreFiche(
                      gardee: _estEnvie,
                      onGarder: _basculerEnvieRestaurant,
                      onYVa: onYVa,
                      visages: [
                        for (final p in _personnes.take(2))
                          BullePersonne(pseudo: p.pseudo, photoUrl: p.photoUrl),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // En haut, un fondu du papier sous l'heure et les boutons : ce
            // qui défile y disparaît.
            if (!enFeuille)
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
            if (!enFeuille)
              Positioned(
                top: marges.top + 8,
                left: 14,
                right: 14,
                child: Row(
                  children: [
                    TablBoutonVerre(
                      icone: Icons.arrow_back_rounded,
                      libelle: tr.retour,
                      onPresse: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    if (_pilulePublication() case final pilule?) ...[
                      pilule,
                      const SizedBox(width: TablTokens.espaceS),
                    ],
                    if (widget.onVoirSurLaCarte != null)
                      TablBoutonVerre(
                        icone: Icons.map_outlined,
                        libelle: tr.voirSurLaCarte,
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
      ),
    );
  }
}

/// La publication d'où vient l'enregistrement, dans son app ; si le
/// téléphone ne peut pas, on le dit.
Future<void> _ouvrirPublicationDe(
  BuildContext context,
  PublicationPartagee publication,
) async {
  try {
    if (await ouvrirPublication(publication)) return;
  } catch (e) {
    debugPrint('Publication : $e');
  }
  if (context.mounted) {
    afficherMessage(context, tr.impossibleDOuvrirLeLien);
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
    afficherMessage(context, tr.impossibleDOuvrirLApplication);
  }
}
