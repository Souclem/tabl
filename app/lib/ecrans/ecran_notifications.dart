import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import 'actions_publications.dart';
import 'ecran_repondre_avis.dart';
import 'feuille_restaurant.dart';
import 'page_publications.dart';
import 'sans_reseau.dart';

import '../l10n/textes.dart';

/// La cloche du Feed : ce qui m'est arrivé. En tête, les demandes de
/// suivi (on y répond sur place) ; puis les nouvelles depuis ma dernière
/// visite, et le reste. Un j'aime ou un commentaire ouvre le moment
/// concerné, le reste ouvre le profil de la personne. Ouvrir l'écran
/// marque tout comme vu.
class EcranNotifications extends StatefulWidget {
  const EcranNotifications({
    super.key,
    required this.notificationService,
    required this.abonnementService,
    required this.souvenirService,
    this.avisService,
    this.carteService,
    this.tableService,
  });

  final NotificationService notificationService;
  final AbonnementService abonnementService;
  final SouvenirService souvenirService;

  /// Pour répondre aux demandes d'avis. `null` : elles ouvrent le profil.
  final AvisService? avisService;

  /// Pour remplir la fiche d'un restaurant (adresse, catégorie) ; `null` :
  /// la fiche s'ouvre sans sous-titre.
  final CarteService? carteService;

  /// Pour « On y va ? » sur la fiche d'un restaurant.
  final TableService? tableService;

  @override
  State<EcranNotifications> createState() => _EcranNotificationsState();
}

class _EcranNotificationsState extends State<EcranNotifications>
    with ActionsPublications<EcranNotifications> {
  List<LigneNotification>? _demandes;
  List<LigneNotification> _autres = const [];

  /// La dernière liste lue pendant la session, par compte : elle s'affiche
  /// tout de suite à la prochaine ouverture, pendant la relecture (la lune
  /// à chaque fois, avant). En mémoire seulement.
  static ({
    String moi,
    List<LigneNotification> demandes,
    List<LigneNotification> autres,
  })?
  _derniere;

  String? get _moi => FournisseurServices.monProfilDe(context)?.id;
  bool _erreur = false;

  /// Les demandes auxquelles on vient de répondre : elles disparaissent
  /// tout de suite, sans attendre la base.
  final Set<String> _repondues = {};

  @override
  SouvenirService get souvenirService => widget.souvenirService;

  @override
  AbonnementService? get abonnementService => widget.abonnementService;

  @override
  TableService? get tableService => widget.tableService;

  @override
  void initState() {
    super.initState();
    final derniere = _derniere;
    if (derniere != null && derniere.moi == _moi) {
      _demandes = derniere.demandes;
      _autres = derniere.autres;
    }
    recharger();
  }

  @override
  Future<void> recharger() async {
    try {
      final (:notifications, :vuesLe) = await widget.notificationService
          .mesNotifications();
      if (!mounted) return;
      final rangees = rangerNotifications(notifications, vuesLe: vuesLe);
      setState(() {
        _demandes = rangees.demandes;
        _autres = rangees.autres;
        _erreur = false;
      });
      if (_moi case final moi?) {
        _derniere = (
          moi: moi,
          demandes: rangees.demandes,
          autres: rangees.autres,
        );
      }
      // Vu : la pastille de la cloche s'éteint. Les nouvelles restent
      // marquées pendant cette visite.
      final plusRecente = notifications.firstOrNull?.creeLe;
      if (plusRecente != null &&
          (vuesLe == null || plusRecente.isAfter(vuesLe))) {
        widget.notificationService.marquerVues(DateTime.now()).catchError((
          Object e,
        ) {
          debugPrint('EcranNotifications: vues : $e');
        });
      }
    } catch (e) {
      debugPrint('EcranNotifications: $e');
      if (mounted) setState(() => _erreur = true);
    }
  }

  Future<void> _repondre(LigneNotification l, {required bool accepter}) async {
    final id = l.acteur.id;
    setState(() => _repondues.add(id));
    try {
      if (accepter) {
        await widget.abonnementService.accepterDemande(id);
      } else {
        await widget.abonnementService.refuserDemande(id);
      }
      if (!mounted) return;
      afficherMessage(
        context,
        accepter
            ? tr.pseudoVousSuitDesormais(l.acteur.pseudo)
            : tr.demandeRefusee,
      );
      recharger();
    } catch (e) {
      debugPrint('EcranNotifications: réponse : $e');
      if (!mounted) return;
      setState(() => _repondues.remove(id));
      afficherErreur(context);
    }
  }

  /// Répondre à une demande d'avis, sur son propre écran.
  Future<void> _repondreAvis(LigneNotification l) async {
    final service = widget.avisService;
    final demandeId = l.demandeId;
    if (service == null || demandeId == null) return;
    final repondu = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EcranRepondreAvis(
          avisService: service,
          demandeId: demandeId,
          demandeur: l.acteur.pseudo,
          demandeurPhotoUrl: l.acteur.photoUrl,
          demandeurId: l.acteur.id,
          question: l.texte ?? questionAvis(l.restaurantNom ?? tr.ceRestaurant),
          restaurantNom: l.restaurantNom,
        ),
      ),
    );
    if (repondu == true && mounted) recharger();
  }

  /// Les mêmes données que sur l'Explorer ; la fiche s'ouvre quand même
  /// sans elles.
  Future<LieuCarte?> _lieu(String restaurantId) async {
    try {
      return await widget.carteService?.lieuDuRestaurant(restaurantId);
    } catch (e) {
      debugPrint('EcranNotifications: restaurant : $e');
      return null;
    }
  }

  /// Une notification est en train de s'ouvrir : un second toucher
  /// ouvrait une seconde page.
  bool _ouverture = false;

  Future<void> _ouvrir(LigneNotification l) async {
    if (_ouverture) return;
    _ouverture = true;
    try {
      await _ouvrirUne(l);
    } finally {
      _ouverture = false;
    }
  }

  Future<void> _ouvrirUne(LigneNotification l) async {
    if (l.type == TypeNotification.demandeAvis && widget.avisService != null) {
      await _repondreAvis(l);
      return;
    }
    final restaurantId = l.restaurantId;
    if ((l.type == TypeNotification.avisRecu ||
            l.type == TypeNotification.proposition) &&
        restaurantId != null) {
      final lieu = await _lieu(restaurantId);
      if (!mounted) return;
      await ouvrirFeuilleRestaurant(
        context,
        nom: lieu?.nom ?? l.restaurantNom ?? '',
        sousTitre: lieu?.description ?? '',
        restaurantId: restaurantId,
        latitude: lieu?.latitude,
        longitude: lieu?.longitude,
        souvenirService: widget.souvenirService,
        abonnementService: widget.abonnementService,
        avisService: widget.avisService,
      );
      return;
    }
    final souvenirId = l.souvenirId;
    if (souvenirId == null) {
      await ouvrirProfilDe(l.acteur.id, l.acteur.pseudo);
      return;
    }
    try {
      final souvenir = await widget.souvenirService.souvenir(souvenirId);
      if (!mounted) return;
      if (souvenir == null) {
        afficherMessage(context, tr.ceMomentNEstPlus);
        return;
      }
      // Comme dans le Feed, la même page que les publications d'un
      // profil ; le moment rejoint la liste de l'écran, pour qu'une
      // réaction ou un commentaire s'y voie aussitôt.
      souvenirs = [souvenir];
      await ouvrirPagePublications(
        context,
        moments: [souvenir],
        depart: souvenir.id,
        changements: souvenirsSuivis,
        aJour: (m) => souvenirs?.where((s) => s.id == m.id).firstOrNull ?? m,
        publication: (m) => construirePublication(
          m,
          contexte: ContextePublication.feed,
          onOuvrirLieu: () => ouvrirRestaurant(m),
          // « X a publié un moment chez vous » : de quoi retirer son nom.
          onOptions: () => optionsPublication(m),
        ),
      );
    } catch (e) {
      debugPrint('EcranNotifications: moment : $e');
      if (mounted) afficherErreur(context);
    }
  }

  Widget _ligne(LigneNotification l) {
    final demande = l.type == TypeNotification.demandeSuivi;
    final avis =
        l.type == TypeNotification.demandeAvis && widget.avisService != null;
    return TablLigneNotification(
      key: ValueKey(
        '${l.type.valeur}-${l.acteur.id}-${l.souvenirId}-${l.creeLe}',
      ),
      // Une tête ou un nom touchés : son profil, pas la notification.
      visages: [
        for (final a in l.acteurs.take(2))
          BullePersonne(
            pseudo: a.pseudo,
            photoUrl: a.photoUrl,
            onPresse: () => ouvrirProfilDe(a.id, a.pseudo),
          ),
      ],
      onPresseActeur: (i) {
        final a = l.acteurs.elementAtOrNull(i);
        if (a != null) ouvrirProfilDe(a.id, a.pseudo);
      },
      phrase: phraseNotification(l),
      quand: dateLisibleCommentaire(l.creeLe),
      nouvelle: l.nouvelle && !demande && !avis,
      vignetteUrl: l.souvenirPhotoUrl,
      onPresse: () => _ouvrir(l),
      onAccepter: demande
          ? () => _repondre(l, accepter: true)
          : avis
          ? () => _repondreAvis(l)
          : null,
      onRefuser: demande ? () => _repondre(l, accepter: false) : null,
      libelleAccepter: avis ? tr.repondre : tr.accepter,
    );
  }

  /// Une section : ses notifications groupées dans une carte pleine.
  Widget _groupe(BuildContext context, List<LigneNotification> lignes) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: TablTokens.margeEcran),
      child: TablListeGroupee(lignes: [for (final l in lignes) _ligne(l)]),
    );
  }

  Widget _section(BuildContext context, String titre) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TablTokens.margeEcran,
        TablTokens.espaceL,
        TablTokens.margeEcran,
        0,
      ),
      child: TablTitreSection(texte: titre),
    );
  }

  @override
  Widget build(BuildContext context) {
    final demandes = [
      for (final d in _demandes ?? const <LigneNotification>[])
        if (!_repondues.contains(d.acteur.id)) d,
    ];
    final nouvelles = [
      for (final l in _autres)
        if (l.nouvelle) l,
    ];
    final avant = [
      for (final l in _autres)
        if (!l.nouvelle) l,
    ];
    final charge = _demandes != null;
    // La liste défile sous la barre du haut.
    final haut = TablEcranVerre.haut(context);
    return TablEcranVerre(
      barre: Padding(
        padding: const EdgeInsets.symmetric(horizontal: TablTokens.margeEcran),
        child: TablTitreAvecRetour(
          titre: tr.notifications,
          onRetour: () => Navigator.of(context).pop(),
        ),
      ),
      corps: TablRafraichir(
        decalage: haut,
        onRefresh: rafraichirEnLeDisant(context, recharger),
        child: ListView(
          padding: EdgeInsets.only(
            top: haut + TablTokens.espaceS,
            bottom: MediaQuery.paddingOf(context).bottom + TablTokens.espaceXl,
          ),
          children: [
            if (_erreur && !charge)
              TablEtatVide(
                icone: Icons.cloud_off_rounded,
                titre: messageErreurGenerique,
              )
            else if (!charge)
              Padding(
                padding: EdgeInsets.all(TablTokens.espaceXl),
                child: Center(child: TablChargementLune()),
              )
            else if (demandes.isEmpty && _autres.isEmpty)
              TablEtatVide(
                icone: Icons.notifications_none_rounded,
                titre: tr.rienDeNeufPourL,
                texte: tr.lesJAimeLesCommentaires,
              )
            else ...[
              if (demandes.isNotEmpty) ...[
                _section(
                  context,
                  demandes.every((d) => d.type == TypeNotification.demandeSuivi)
                      ? (demandes.length == 1
                            ? tr.demandeDeSuivi
                            : tr.demandesDeSuivi)
                      : demandes.length == 1
                      ? tr.uneDemande
                      : tr.demandes,
                ),
                _groupe(context, demandes),
              ],
              if (nouvelles.isNotEmpty) ...[
                _section(context, tr.nouvelles),
                _groupe(context, nouvelles),
              ],
              if (avant.isNotEmpty) ...[
                _section(context, tr.plusTot),
                _groupe(context, avant),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
