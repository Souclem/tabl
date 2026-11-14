import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'actions_publications.dart';
import 'ecran_repondre_avis.dart';
import 'feuille_restaurant.dart';
import 'page_moment.dart';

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
            ? '${l.acteur.pseudo} vous suit désormais.'
            : 'Demande refusée.',
      );
      recharger();
    } catch (e) {
      debugPrint('EcranNotifications: réponse : $e');
      if (!mounted) return;
      setState(() => _repondues.remove(id));
      afficherMessage(context, messageErreurGenerique);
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
          question: l.texte ?? questionAvis(l.restaurantNom ?? 'ce restaurant'),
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

  Future<void> _ouvrir(LigneNotification l) async {
    if (l.type == TypeNotification.demandeAvis && widget.avisService != null) {
      await _repondreAvis(l);
      return;
    }
    final restaurantId = l.restaurantId;
    if (l.type == TypeNotification.avisRecu && restaurantId != null) {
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
        tableService: tableService,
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
        afficherMessage(context, 'Ce moment n\'est plus disponible.');
        return;
      }
      await ouvrirPageMoment(
        context,
        souvenir: souvenir,
        cleHero: 'notification-$souvenirId-${l.creeLe}',
        souvenirService: widget.souvenirService,
        onReagir: basculerReaction,
        onOuvrirLieu: ouvrirRestaurant,
        onOuvrirPersonne: (p) => ouvrirProfilDe(p.id, p.pseudo),
        // « X a publié un moment chez vous » : de quoi retirer son nom.
        onOptions: souvenir.estAMoi || souvenir.jeSuisLHote
            ? optionsPublication
            : null,
      );
    } catch (e) {
      debugPrint('EcranNotifications: moment : $e');
      if (mounted) afficherMessage(context, messageErreurGenerique);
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
      visages: [
        for (final a in l.acteurs.take(2))
          BullePersonne(pseudo: a.pseudo, photoUrl: a.photoUrl),
      ],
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
      libelleAccepter: avis ? 'Répondre' : 'Accepter',
    );
  }

  /// Charte « verre » : chaque notification est sa propre bulle de verre,
  /// posée sur la photo floutée du fond.
  Widget _groupe(BuildContext context, List<LigneNotification> lignes) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          for (final l in lignes)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: VerreCamera(
                arrondi: 24,
                child: Material(
                  type: MaterialType.transparency,
                  child: _ligne(l),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String titre) {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TablTokens.espaceL - 4,
        TablTokens.espaceL,
        TablTokens.espaceL - 4,
        TablTokens.espaceXs,
      ),
      child: Text(
        titre.toUpperCase(),
        style: c.legende.copyWith(
          fontSize: 11,
          letterSpacing: 1.5,
          fontWeight: FontWeight.w700,
          color: c.texte.withValues(alpha: 0.7),
          shadows: const [Shadow(blurRadius: 8, color: Color(0x8C000000))],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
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
    // Charte « verre » : la liste défile sous une barre de verre.
    final haut = TablEcranVerre.haut(context);
    return TablEcranVerre(
      barre: Padding(
        padding: const EdgeInsets.symmetric(horizontal: TablTokens.espaceM),
        child: Row(
          children: [
            TablBoutonRetour(onPresse: () => Navigator.of(context).pop()),
            const SizedBox(width: TablTokens.espaceS),
            Text(
              'Notifications',
              style: c.titreAffichage.copyWith(fontSize: 26),
            ),
          ],
        ),
      ),
      // La photo du moment le plus récent qu'une notification montre,
      // floutée derrière la liste.
      corps: TablFondPhoto(
        photoUrl: [
          ...demandes,
          ..._autres,
        ].map((l) => l.souvenirPhotoUrl).nonNulls.firstOrNull,
        child: RefreshIndicator(
          color: c.primaire,
          edgeOffset: haut,
          onRefresh: recharger,
          child: ListView(
            padding: EdgeInsets.only(
              top: haut + TablTokens.espaceS,
              bottom:
                  MediaQuery.paddingOf(context).bottom + TablTokens.espaceXl,
            ),
            children: [
              if (_erreur && !charge)
                const _Vide(texte: messageErreurGenerique)
              else if (!charge)
                Padding(
                  padding: EdgeInsets.all(TablTokens.espaceXl),
                  child: Center(
                    child: CircularProgressIndicator(color: c.primaire),
                  ),
                )
              else if (demandes.isEmpty && _autres.isEmpty)
                const _Vide(
                  texte: 'Rien de neuf pour l\'instant.',
                  detail:
                      'Les j\'aime, les commentaires et les demandes '
                      'de suivi arriveront ici.',
                )
              else ...[
                if (demandes.isNotEmpty) ...[
                  _section(
                    context,
                    demandes.every(
                          (d) => d.type == TypeNotification.demandeSuivi,
                        )
                        ? (demandes.length == 1
                              ? 'Demande de suivi'
                              : 'Demandes de suivi')
                        : demandes.length == 1
                        ? 'Une demande'
                        : 'Demandes',
                  ),
                  _groupe(context, demandes),
                ],
                if (nouvelles.isNotEmpty) ...[
                  _section(context, 'Nouvelles'),
                  _groupe(context, nouvelles),
                ],
                if (avant.isNotEmpty) ...[
                  _section(context, 'Plus tôt'),
                  _groupe(context, avant),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Vide extends StatelessWidget {
  const _Vide({required this.texte, this.detail});

  final String texte;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TablTokens.espaceXl,
        TablTokens.espaceXxl,
        TablTokens.espaceXl,
        0,
      ),
      child: Column(
        children: [
          Icon(Icons.notifications_none_rounded, size: 36, color: c.texteDoux),
          const SizedBox(height: TablTokens.espaceM),
          Text(
            texte,
            textAlign: TextAlign.center,
            style: c.titreAffichage.copyWith(fontSize: 21),
          ),
          if (detail != null) ...[
            const SizedBox(height: TablTokens.espaceS),
            Text(
              detail!,
              textAlign: TextAlign.center,
              style: c.legende.copyWith(fontSize: 14),
            ),
          ],
        ],
      ),
    );
  }
}
