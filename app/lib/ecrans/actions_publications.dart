import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import 'ecran_camera.dart';
import 'ecran_carte.dart';
import 'ecran_finalisation.dart';
import 'ecran_profil_autre.dart';
import 'feuille_commentaires.dart';
import 'feuille_restaurant.dart';
import 'moderation.dart';

import '../l10n/textes.dart';

/// Ce que partagent tous les écrans qui affichent une liste de
/// publications (Feed, profils) : la liste chargée, la réaction
/// optimiste, l'ouverture des commentaires, et la traduction d'un
/// [SouvenirFeed] en [TablPublication] prête à afficher.
mixin ActionsPublications<T extends StatefulWidget> on State<T> {
  SouvenirService get souvenirService;

  /// Pour ouvrir le profil d'un auteur ; `null` (par défaut) : les
  /// auteurs ne sont pas touchables, et ses propres publications n'ont
  /// pas de menu « ⋯ ».
  AbonnementService? get abonnementService => null;

  /// Pour « Modifier » ; `null` (par défaut) : ceux
  /// des services de l'app ([FournisseurServices]).
  TableService? get tableService => null;
  RechercheLieuService? get rechercheLieuService => null;
  PositionService? get positionService => null;

  /// Son propre profil (l'onglet Profil), quand on touche sa tête sur sa
  /// publication ou dans « Qui était là » : d'où qu'on soit, les pages
  /// par-dessus se referment ([MonProfil]) ; `null` : sa tête n'est pas
  /// touchable (un test d'écran seul).
  VoidCallback? get ouvrirMonProfil {
    final monProfil = FournisseurServices.monProfilDe(context);
    if (monProfil?.id == null) return null;
    return () => monProfil!.ouvrir(context);
  }

  /// La publication dépliée sur place (une seule à la fois), voir
  /// [publicationDepliable].
  String? publicationOuverte;

  /// `null` tant que le premier chargement n'est pas terminé. Mutable :
  /// une réaction met à jour la liste en place, sans tout recharger.
  List<SouvenirFeed>? get souvenirs => _souvenirs.value;
  set souvenirs(List<SouvenirFeed>? liste) => _souvenirs.value = liste;

  /// Pour une page posée par-dessus cet écran qui montre ses moments (les
  /// publications d'un profil) : elle se redessine à chaque changement de
  /// la liste — une réaction, un commentaire, une relecture.
  ValueListenable<List<SouvenirFeed>?> get souvenirsSuivis => _souvenirs;
  final _souvenirs = ValueNotifier<List<SouvenirFeed>?>(null);

  @override
  void dispose() {
    _souvenirs.dispose();
    super.dispose();
  }

  /// La dernière lecture ratée ; ne compte que tant que rien n'est
  /// affiché ([souvenirs] `null`).
  Object? erreurMoments;

  int _lectureMoments = 0;

  /// Lit la liste avec [lecture] sans jamais vider celle qui est affichée :
  /// elle reste à l'écran, à sa position de défilement, jusqu'à ce que la
  /// nouvelle arrive (pas de roue, pas de retour en haut). Rien encore
  /// d'affiché : la dernière liste connue de [vue] apparaît tout de suite,
  /// le temps de relire. Une réponse dépassée par une lecture plus récente
  /// est ignorée ; un échec garde la liste affichée. Rend `true` quand une
  /// liste fraîche a été posée.
  Future<bool> chargerMoments(
    Future<List<SouvenirFeed>> Function() lecture, {
    VueMoments? vue,
  }) async {
    final numero = ++_lectureMoments;
    final enCours = lecture();
    if (vue != null && souvenirs == null) {
      // Son échec éventuel est traité plus bas, pas ici.
      unawaited(enCours.then<void>((_) {}, onError: (Object _) {}));
      List<SouvenirFeed>? connus;
      try {
        connus = await souvenirService.dejaVu(vue);
      } catch (e) {
        debugPrint('${widget.runtimeType} : déjà vu : $e');
      }
      if (connus != null &&
          mounted &&
          numero == _lectureMoments &&
          souvenirs == null) {
        setState(() => souvenirs = connus);
      }
    }
    try {
      final frais = await enCours;
      if (!mounted || numero != _lectureMoments) return false;
      setState(() {
        souvenirs = frais;
        erreurMoments = null;
      });
      return true;
    } catch (e, pile) {
      if (!mounted || numero != _lectureMoments) return false;
      debugPrint('${widget.runtimeType} : $e\n$pile');
      setState(() => erreurMoments = e);
      return false;
    }
  }

  /// Relance le chargement complet de la liste — appelé au retour d'une
  /// page (restaurant, profil) où ce qui est visible a pu changer.
  void recharger();

  /// [emoji] touché dans le choix des réactions : ma réaction devient cet
  /// émoji, ou part si c'était déjà le mien. Optimiste : le compteur et
  /// les émojis réagissent tout de suite, sans attendre le réseau — on ne
  /// fait pas patienter pour un geste aussi léger. Rend `false` si le
  /// réseau a refusé : la liste est alors revenue à l'état d'avant, et la
  /// page d'un moment agrandi doit en faire autant. Un second toucher
  /// pendant que le premier est en route ne relance rien (un toucher
  /// aime ou retire : deux d'affilée partaient dans le désordre).
  Future<bool> reagir(SouvenirFeed souvenir, String emoji) async {
    if (!_reactionsEnRoute.add(souvenir.id)) return false;
    final voulu = reactionApres(souvenir.maReaction, emoji);
    remplacer(souvenir.avecReaction(voulu));
    try {
      await souvenirService.reagir(
        souvenir.id,
        emoji: voulu,
        avant: souvenir.maReaction,
      );
      return true;
    } catch (_) {
      // Échec réseau : on revient à l'état d'avant plutôt que de laisser
      // affiché quelque chose qui n'a pas vraiment été enregistré.
      if (mounted) {
        remplacer(souvenir);
        afficherErreur(context);
      }
      return false;
    } finally {
      _reactionsEnRoute.remove(souvenir.id);
    }
  }

  /// Les moments dont la réaction est en route vers la base.
  final _reactionsEnRoute = <String>{};

  /// Le cœur d'un commentaire montré sous une publication : mon j'aime,
  /// posé ou retiré sur place. Optimiste, comme la réaction.
  Future<void> aimerCommentaire(String souvenirId, Commentaire c) async {
    final aimer = !c.jaiAime;
    void marquer(bool valeur) {
      final actuel = souvenirs?.where((s) => s.id == souvenirId).firstOrNull;
      if (actuel != null) {
        remplacer(actuel.avecJaimeCommentaire(c.id, aimer: valeur));
      }
    }

    marquer(aimer);
    try {
      await souvenirService.basculerJaimeCommentaire(c.id, aimer: aimer);
    } catch (e) {
      debugPrint('Publication : j\'aime d\'un commentaire : $e');
      if (!mounted) return;
      marquer(!aimer);
      afficherErreur(context);
    }
  }

  /// "Enregistrer" : ajoute le restaurant à mes envies (ou l'en retire).
  /// Optimiste, comme la réaction, et même retour ; tous les posts du
  /// même restaurant changent ensemble, puisque l'envie porte sur le lieu.
  Future<bool> basculerEnvie(SouvenirFeed souvenir) async {
    final restaurantId = souvenir.restaurantId;
    if (restaurantId == null) return false;
    final envie = !souvenir.estEnvie;
    _marquerEnvie(restaurantId, envie);
    try {
      await souvenirService.basculerEnvie(restaurantId, envie: envie);
      return true;
    } catch (_) {
      if (mounted) {
        _marquerEnvie(restaurantId, !envie);
        afficherErreur(context);
      }
      return false;
    }
  }

  void _marquerEnvie(String restaurantId, bool envie) {
    final actuels = souvenirs;
    if (actuels == null) return;
    setState(() {
      souvenirs = [
        for (final s in actuels)
          s.restaurantId == restaurantId ? s.copierAvec(estEnvie: envie) : s,
      ];
    });
  }

  /// Les commentaires, dans une feuille par-dessus la liste : on reste
  /// à sa place dans le Feed, et le moment suit leur nombre.
  Future<void> ouvrirCommentaires(SouvenirFeed souvenir) {
    return ouvrirFeuilleCommentaires(
      context,
      souvenirService: souvenirService,
      souvenir: souvenir,
      onOuvrirProfil: abonnementService == null ? null : ouvrirProfilDe,
      onCommentaires: (commentaires) {
        final actuel = souvenirs?.where((s) => s.id == souvenir.id).firstOrNull;
        if (actuel == null) return;
        remplacer(actuel.avecCommentaires(commentaires));
      },
    );
  }

  /// La page du restaurant d'une publication, en feuille par-dessus
  /// l'écran ; à sa fermeture, la liste est rechargée (une envie, une
  /// réaction ont pu changer).
  Future<void> ouvrirRestaurant(SouvenirFeed souvenir) async {
    // Un lieu personnel n'a pas de page : ni adresse, ni avis à lire.
    // Chez quelqu'un de Tabl, on ouvre son profil.
    if (souvenir.lieuPersonnel) {
      final hoteId = souvenir.hoteId;
      if (souvenir.jeSuisLHote) {
        ouvrirMonProfil?.call();
      } else if (hoteId != null) {
        await ouvrirProfilDe(hoteId, souvenir.hotePseudo ?? '');
      }
      return;
    }
    await ouvrirFeuilleRestaurant(
      context,
      nom: souvenir.restaurantNom,
      sousTitre: nomVilleLisible(souvenir.ville),
      restaurantId: souvenir.restaurantId,
      estEnvie: souvenir.estEnvie,
      souvenirService: souvenirService,
      abonnementService: abonnementService,
    );
    if (!mounted) return;
    _rechargerAuRetour();
  }

  /// La ville d'une publication : son restaurant sur la carte de
  /// l'Explorer, en page par-dessus l'écran (le retour y ramène).
  void voirSurLaCarte(String restaurantId) =>
      ouvrirLaCarte(context, DemandeCarte(restaurantAMontrer: restaurantId));

  /// Le profil de l'auteur d'une publication.
  Future<void> ouvrirProfil(SouvenirFeed souvenir) async {
    final auteurId = souvenir.auteurId;
    if (auteurId == null) return;
    await ouvrirProfilDe(auteurId, souvenir.auteurPseudo);
  }

  /// Le profil de quelqu'un, en page ; à son retour, la liste est
  /// rechargée (un abonnement a pu changer ce qui est visible).
  Future<void> ouvrirProfilDe(String profilId, String pseudo) async {
    // Le mien : mon onglet Profil.
    final monProfil = FournisseurServices.monProfilDe(context);
    if (monProfil != null && monProfil.id == profilId) {
      monProfil.ouvrir(context);
      return;
    }
    final service = abonnementService;
    if (service == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EcranProfilAutre(
          profilId: profilId,
          pseudo: pseudo,
          abonnementService: service,
          souvenirService: souvenirService,
        ),
      ),
    );
    if (!mounted) return;
    _rechargerAuRetour();
  }

  /// Une publication en ligne compacte, qui se déplie sur place en
  /// publication complète au tap (page d'un restaurant, profils). La
  /// ligne compacte montre ce qui varie sur la page : l'auteur sur un
  /// restaurant ([titreAuteur]), le restaurant sur un profil.
  Widget publicationDepliable(
    SouvenirFeed souvenir, {
    required ContextePublication contexte,
    bool titreAuteur = false,
    VoidCallback? onOuvrirLieu,
    VoidCallback? onOptions,
  }) {
    return TablPublicationDepliable(
      key: ValueKey(souvenir.id),
      ouvert: publicationOuverte == souvenir.id,
      photoUrl: souvenir.photoUrl,
      compact: TablLigneAvis(
        titre: titreAuteur ? souvenir.auteurPseudo : souvenir.restaurantNom,
        avatarPseudo: titreAuteur ? souvenir.auteurPseudo : null,
        avatarPhotoUrl: titreAuteur ? souvenir.auteurPhotoUrl : null,
        dateLisible: moisLisibleSouvenir(souvenir.dateVisite),
        photoUrl: souvenir.photoPetite,
        emoji: souvenir.emotion?.emoji,
        legende: legendeAffichee(souvenir.legende),
        resumeReactions: souvenir.nombreReactions == 0
            ? null
            : libelleReactionsSouvenir(souvenir),
        onPresse: () => setState(() => publicationOuverte = souvenir.id),
      ),
      complet: construirePublication(
        souvenir,
        contexte: contexte,
        onOuvrirLieu: onOuvrirLieu ?? () => ouvrirRestaurant(souvenir),
        onOptions: onOptions,
      ),
      onReduire: () => setState(() => publicationOuverte = null),
    );
  }

  /// Le menu « ⋯ » d'une publication : l'une des miennes (la modifier —
  /// qui la voit compris — ou la supprimer), un moment publié chez moi (en
  /// retirer mon nom), un moment où je suis tagué (m'en retirer), celle
  /// d'un autre (la signaler, bloquer son auteur).
  Future<void> optionsPublication(SouvenirFeed souvenir) async {
    final action =
        await TablFeuilleMenu.ouvrir<Future<void> Function(SouvenirFeed)>(
          context,
          options: [
            if (souvenir.jeSuisLHote)
              OptionFeuilleMenu(
                valeur: retirerMonNom,
                icone: Icons.home_outlined,
                libelle: tr.retirerMonNomDeCe,
              ),
            if (souvenir.jeSuisTague)
              OptionFeuilleMenu(
                valeur: retirerMonTag,
                icone: Icons.person_remove_outlined,
                libelle: tr.retirerMonTag,
              ),
            if (souvenir.estAMoi) ...[
              // Tout se modifie, un souvenir (un repas d'avant) aussi.
              OptionFeuilleMenu(
                valeur: modifierPublication,
                icone: Icons.edit_outlined,
                libelle: tr.modifier,
              ),
              OptionFeuilleMenu(
                valeur: supprimerPublication,
                icone: Icons.delete_outline_rounded,
                libelle: tr.supprimer,
                destructive: true,
              ),
            ],
            if (!souvenir.estAMoi) ...[
              OptionFeuilleMenu(
                valeur: signalerPublication,
                icone: Icons.flag_outlined,
                libelle: tr.signaler,
              ),
              if (abonnementService != null && souvenir.auteurId != null)
                OptionFeuilleMenu(
                  valeur: bloquerAuteur,
                  icone: Icons.block_rounded,
                  libelle: tr.bloquerAuteurPseudo(souvenir.auteurPseudo),
                  destructive: true,
                ),
            ],
          ],
        );
    if (action != null && mounted) await action(souvenir);
  }

  Future<void> signalerPublication(SouvenirFeed souvenir) => signalerContenu(
    context,
    objet: ObjetSignale.moment,
    id: souvenir.id,
    pseudo: souvenir.auteurPseudo,
    extrait: souvenir.legende,
  );

  /// Ses moments quittent la liste tout de suite ; la relecture suit.
  Future<void> bloquerAuteur(SouvenirFeed souvenir) async {
    final abonnements = abonnementService;
    final auteurId = souvenir.auteurId;
    if (abonnements == null || auteurId == null) return;
    final bloque = await bloquerCompte(
      context,
      abonnements: abonnements,
      profilId: auteurId,
      pseudo: souvenir.auteurPseudo,
    );
    if (!bloque || !mounted) return;
    setState(() {
      souvenirs = [
        for (final s in souvenirs ?? const <SouvenirFeed>[])
          if (s.auteurId != auteurId) s,
      ];
    });
    _revenirIci();
    recharger();
  }

  TableService get _tables =>
      tableService ?? FournisseurServices.of(context).tables;

  /// Le moment s'ouvre exactement comme à la création — la caméra, ses
  /// photos dans la pile, la finalisation posée dessus — prérempli, sans
  /// cloche : « Enregistrer » à la place de « Publier ».
  Future<void> modifierPublication(SouvenirFeed souvenir) async {
    final abonnements = abonnementService;
    if (abonnements == null) return;
    final services = FournisseurServices.of(context);
    final position = positionService ?? services.position;
    final camera = services.nouvelleCamera();
    final modifie = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => EcranFinalisation(
          souvenirService: souvenirService,
          abonnementService: abonnements,
          brouillons: services.envois.brouillons,
          tableService: _tables,
          rechercheLieuService: rechercheLieuService ?? services.rechercheLieu,
          positionService: position,
          aModifier: souvenir,
          camera: (pieces, brouillons, brouillon, _) => EcranCamera(
            camera: camera,
            brouillons: brouillons,
            brouillon: brouillon,
            pieces: pieces,
            positionService: position,
          ),
        ),
      ),
    );
    if (modifie != true || !mounted) return;
    _revenirIci();
    recharger();
    afficherMessage(context, tr.modificationsEnregistrees);
  }

  /// Un moment publié chez moi : après confirmation, le lieu devient
  /// « Chez quelqu'un » (pour tous les moments qui y sont).
  Future<void> retirerMonNom(SouvenirFeed souvenir) async {
    final restaurantId = souvenir.restaurantId;
    if (restaurantId == null) return;
    final confirme = await demanderConfirmation(
      context,
      titre: tr.retirerVotreNom,
      texte: tr.leLieuNeDiraPlus(
        souvenir.hotePseudo == null
            ? tr.chezVous
            : tr.chezPseudo(souvenir.hotePseudo!),
      ),
      action: tr.retirer,
    );
    if (confirme != true || !mounted) return;
    try {
      await souvenirService.retirerMonNomDuLieu(restaurantId);
    } catch (e) {
      debugPrint('ActionsPublications: retirer mon nom : $e');
      if (mounted) afficherErreur(context);
      return;
    }
    if (!mounted) return;
    _revenirIci();
    recharger();
    afficherMessage(context, tr.votreNomEstRetireDe);
  }

  /// Je ne figure plus parmi les présents ; le moment reste à son auteur.
  Future<void> retirerMonTag(SouvenirFeed souvenir) async {
    try {
      await souvenirService.retirerMonTag(souvenir.id);
    } catch (e) {
      debugPrint('ActionsPublications: retirer mon tag : $e');
      if (mounted) afficherErreur(context);
      return;
    }
    if (!mounted) return;
    _revenirIci();
    recharger();
    afficherMessage(context, tr.votreTagEstRetire);
  }

  /// Après confirmation : c'est définitif.
  Future<void> supprimerPublication(SouvenirFeed souvenir) async {
    final quoi = souvenir.estSouvenir ? tr.ceSouvenir : tr.ceMoment;
    final confirme = await demanderConfirmation(
      context,
      titre: tr.supprimerQuoi(quoi),
      texte: tr.ilDisparaitraDeVotreProfil,
      action: tr.supprimer,
      destructive: true,
    );
    if (confirme != true || !mounted) return;
    // Aussitôt : il disparaît, le message le dit ; la base suit (il restait
    // là près d'une seconde, et le menu permettait de recommencer). S'il
    // reste en base, il revient, avec l'erreur.
    final avant = souvenirs;
    _revenirIci();
    setState(() {
      souvenirs = [
        for (final s in avant ?? const <SouvenirFeed>[])
          if (s.id != souvenir.id) s,
      ];
    });
    afficherMessage(
      context,
      souvenir.estSouvenir ? tr.souvenirSupprime : tr.momentSupprime,
    );
    try {
      await souvenirService.supprimer(souvenir.id);
    } catch (e) {
      debugPrint('ActionsPublications: suppression : $e');
      if (!mounted) return;
      setState(() => souvenirs = avant);
      afficherErreur(context);
      return;
    }
    if (mounted) recharger();
  }

  /// Revenu d'une page (un restaurant, un profil) : la liste se relit un
  /// peu après, seulement si on est resté ici. Relue tout de suite, ses
  /// dix à seize requêtes passaient en même temps que celles de la page
  /// qu'on ouvrait ensuite, qui attendait d'autant (2026-12-17).
  void _rechargerAuRetour() {
    Future<void>.delayed(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      if (ModalRoute.of(context)?.isCurrent ?? true) recharger();
    });
  }

  /// Le moment agrandi, s'il était ouvert par-dessus, n'est plus à jour :
  /// on revient sur cet écran.
  void _revenirIci() {
    final ici = ModalRoute.of(context);
    Navigator.of(context).popUntil((route) => ici == null || route == ici);
  }

  void remplacer(SouvenirFeed souvenir) {
    final actuels = souvenirs;
    if (actuels == null) return;
    setState(() {
      souvenirs = [
        for (final s in actuels)
          if (s.id == souvenir.id) souvenir else s,
      ];
    });
  }

  /// Le seul endroit où un [SouvenirFeed] devient une [TablPublication] —
  /// ce qui varie d'un écran à l'autre arrive en paramètres. [onTapAuteur]
  /// remplace ce que fait la tête de l'auteur (son profil, ou l'onglet
  /// Profil pour soi).
  TablPublication construirePublication(
    SouvenirFeed souvenir, {
    required ContextePublication contexte,
    required VoidCallback onOuvrirLieu,
    VoidCallback? onOptions,
    VoidCallback? onTapAuteur,
    SignalInstants? signal,
    VoidCallback? onOuvrirInstants,
    VoidCallback? onAjouterInstant,
  }) {
    return TablPublication(
      contexte: contexte,
      auteurPseudo: souvenir.auteurPseudo,
      auteurPhotoUrl: souvenir.auteurPhotoUrl,
      dateLisible: moisLisibleSouvenir(souvenir.dateVisite),
      photoUrl: souvenir.photoUrl,
      autresPhotosUrls: souvenir.autresPhotosUrls,
      restaurantNom: souvenir.restaurantNom,
      ville: souvenir.lieuPersonnel ? '' : nomVilleLisible(souvenir.ville),
      onVoirSurLaCarte: switch (souvenir.restaurantId) {
        final id? when !souvenir.lieuPersonnel => () => voirSurLaCarte(id),
        _ => null,
      },
      lieuPrive: souvenir.lieuPersonnel,
      hotePseudo: souvenir.hotePseudo,
      hotePhotoUrl: souvenir.hotePhotoUrl,
      emojiEmotion: souvenir.emotion?.emoji,
      legende: texteLegende(souvenir.legende),
      maReaction: souvenir.maReaction,
      emojisReactions: souvenir.emojisAffiches,
      choixReactions: emojisReaction,
      reactionParDefaut: emojiReactionParDefaut,
      compteReactions: compteReactions(souvenir),
      compteCommentaires: compteLisible(souvenir.nombreCommentaires),
      onVoirPresents: () => voirPresents(souvenir),
      presents: [
        for (final p in souvenir.presents)
          BullePersonne(pseudo: p.pseudo, photoUrl: p.photoUrl),
      ],
      libellePresents: libellePresents(souvenir),
      commentaires: [
        for (final c in souvenir.derniersCommentaires)
          (
            pseudo: c.auteurPseudo,
            texte: c.texte,
            jaiAime: c.jaiAime,
            onAimer: () => aimerCommentaire(souvenir.id, c),
            onTapAuteur: switch (c.auteurId) {
              _ when c.estLeMien => ouvrirMonProfil,
              final id? when abonnementService != null => () => ouvrirProfilDe(
                id,
                c.auteurPseudo,
              ),
              _ => null,
            },
          ),
      ],
      visite: switch (souvenir.rangVisite) {
        final rang? when !souvenir.lieuPersonnel => libelleVisite(rang),
        _ => null,
      },
      titreNotes: titreNotes(souvenir.auteurPseudo, estAMoi: souvenir.estAMoi),
      lignesNote: [
        for (final l in lignesNote(souvenir.notes))
          (libelle: l.libelle, etoiles: l.note, note: libelleNote(l.note)),
      ],
      enregistre: souvenir.estEnvie,
      audienceRestreinte: souvenir.audienceRestreinte,
      onReagir: (emoji) => reagir(souvenir, emoji),
      onCommenter: () => ouvrirCommentaires(souvenir),
      onOuvrirLieu: onOuvrirLieu,
      // Publié sans restaurant (2026-12-22) : son auteur seul se voit
      // proposer de le dire, chez les autres l'étiquette n'a pas de nom.
      onOuEtaitCe: souvenir.sansLieu && souvenir.estAMoi
          ? () => modifierPublication(souvenir)
          : null,
      // Sans restaurant, rien à garder en envie.
      onEnregistrer: souvenir.sansLieu ? null : () => basculerEnvie(souvenir),
      onOptions: onOptions,
      onTapAuteur:
          onTapAuteur ??
          (souvenir.estAMoi
              ? ouvrirMonProfil
              : abonnementService == null
              ? null
              : () => ouvrirProfil(souvenir)),
      instantsTotal: signal?.total ?? 0,
      instantsNonVus: signal?.nonVus ?? 0,
      onOuvrirInstants: onOuvrirInstants,
      onAjouterInstant: onAjouterInstant,
      onVoirRecette: souvenir.aUneRecette ? () => voirRecette(souvenir) : null,
      ciblesPremiersPas:
          contexte == ContextePublication.feed && !souvenir.estAMoi,
    );
  }

  /// Qui était là : la liste, ouverte depuis leur nombre dans la bulle.
  /// Chacun ouvre son profil ; soi, l'onglet Profil.
  Future<void> voirPresents(SouvenirFeed souvenir) =>
      TablFeuillePresents.ouvrir(
        context,
        personnes: [
          for (final p in souvenir.presents)
            (
              pseudo: p.estMoi ? tr.vous : p.pseudo,
              photoUrl: p.photoUrl,
              onPresse: switch ((p.estMoi, ouvrirMonProfil)) {
                (true, final monProfil?) => () {
                  Navigator.of(context).pop();
                  monProfil();
                },
                (true, null) => null,
                _ when abonnementService == null => null,
                _ => () {
                  Navigator.of(context).pop();
                  ouvrirProfilDe(p.id, p.pseudo);
                },
              },
            ),
        ],
      );

  /// La recette d'un repas fait chez soi ou chez quelqu'un.
  Future<void> voirRecette(SouvenirFeed souvenir) => TablRecette.ouvrir(
    context,
    lieu: souvenir.restaurantNom,
    photosUrls: souvenir.recettePhotosUrls,
    texte: souvenir.recetteTexte,
  );
}
