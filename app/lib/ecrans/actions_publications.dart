import 'dart:async';

import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import 'ecran_finalisation.dart';
import 'ecran_profil_autre.dart';
import 'feuille_audience.dart';
import 'feuille_commentaires.dart';
import 'feuille_restaurant.dart';
import 'moderation.dart';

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

  /// Pour « Qui peut voir » et « Modifier » ; `null` (par défaut) : ceux
  /// des services de l'app ([FournisseurServices]).
  TableService? get tableService => null;
  RechercheLieuService? get rechercheLieuService => null;
  PositionService? get positionService => null;

  /// Son propre profil (l'onglet Profil), quand on touche sa tête sur sa
  /// publication ou dans « Qui était là » ; `null` : sa tête n'est pas
  /// touchable.
  VoidCallback? get ouvrirMonProfil => null;

  /// La publication dépliée sur place (une seule à la fois), voir
  /// [publicationDepliable].
  String? publicationOuverte;

  /// `null` tant que le premier chargement n'est pas terminé. Mutable :
  /// une réaction met à jour la liste en place, sans tout recharger.
  List<SouvenirFeed>? souvenirs;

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

  /// « J'aime » posé ou retiré. Optimiste : l'animation et le compteur
  /// réagissent tout de suite, sans attendre le réseau — on ne fait pas
  /// patienter pour un geste aussi léger. Rend `false` si le réseau a
  /// refusé : la liste est alors revenue à l'état d'avant, et la page
  /// d'un moment agrandi doit en faire autant.
  Future<bool> basculerReaction(SouvenirFeed souvenir) async {
    final apres = souvenir.reactionBasculee();
    remplacer(apres);
    try {
      await souvenirService.basculerReaction(
        souvenir.id,
        reagir: apres.jaiReagi,
      );
      return true;
    } catch (_) {
      // Échec réseau : on revient à l'état d'avant plutôt que de laisser
      // affiché quelque chose qui n'a pas vraiment été enregistré.
      if (mounted) {
        remplacer(souvenir);
        afficherMessage(context, messageErreurGenerique);
      }
      return false;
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
        afficherMessage(context, messageErreurGenerique);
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
      if (hoteId != null && !souvenir.jeSuisLHote) {
        await ouvrirProfilDe(hoteId, souvenir.hotePseudo ?? '');
      }
      return;
    }
    await ouvrirFeuilleRestaurant(
      context,
      nom: souvenir.restaurantNom,
      sousTitre: souvenir.ville,
      restaurantId: souvenir.restaurantId,
      estEnvie: souvenir.estEnvie,
      souvenirService: souvenirService,
      abonnementService: abonnementService,
      tableService: _tables,
    );
    if (!mounted) return;
    recharger();
  }

  /// Le profil de l'auteur d'une publication.
  Future<void> ouvrirProfil(SouvenirFeed souvenir) async {
    final auteurId = souvenir.auteurId;
    if (auteurId == null) return;
    await ouvrirProfilDe(auteurId, souvenir.auteurPseudo);
  }

  /// Le profil de quelqu'un, en page ; à son retour, la liste est
  /// rechargée (un abonnement a pu changer ce qui est visible).
  Future<void> ouvrirProfilDe(String profilId, String pseudo) async {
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
    recharger();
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
        photoUrl: souvenir.photoUrl,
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

  /// Le menu « ⋯ » d'une publication : l'une des miennes (la modifier,
  /// choisir qui la voit, la supprimer), un moment publié chez moi (en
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
                libelle: 'Retirer mon nom de ce lieu',
              ),
            if (souvenir.jeSuisTague)
              OptionFeuilleMenu(
                valeur: retirerMonTag,
                icone: Icons.person_remove_outlined,
                libelle: 'Retirer mon tag',
              ),
            if (souvenir.estAMoi) ...[
              // Un souvenir se range par sa date : il a son propre
              // écran, pas encore modifiable.
              if (!souvenir.estSouvenir)
                OptionFeuilleMenu(
                  valeur: modifierPublication,
                  icone: Icons.edit_outlined,
                  libelle: 'Modifier',
                ),
              OptionFeuilleMenu(
                valeur: modifierAudience,
                icone: Icons.visibility_outlined,
                libelle: 'Qui peut voir',
              ),
              OptionFeuilleMenu(
                valeur: supprimerPublication,
                icone: Icons.delete_outline_rounded,
                libelle: 'Supprimer',
                destructive: true,
              ),
            ],
            if (!souvenir.estAMoi) ...[
              OptionFeuilleMenu(
                valeur: signalerPublication,
                icone: Icons.flag_outlined,
                libelle: 'Signaler',
              ),
              if (abonnementService != null && souvenir.auteurId != null)
                OptionFeuilleMenu(
                  valeur: bloquerAuteur,
                  icone: Icons.block_rounded,
                  libelle: 'Bloquer ${souvenir.auteurPseudo}',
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

  /// Le moment s'ouvre dans la finalisation, en mode édition : prérempli,
  /// sans cloche.
  Future<void> modifierPublication(SouvenirFeed souvenir) async {
    final abonnements = abonnementService;
    if (abonnements == null) return;
    final modifie = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EcranFinalisation(
          souvenirService: souvenirService,
          abonnementService: abonnements,
          tableService: _tables,
          rechercheLieuService:
              rechercheLieuService ??
              FournisseurServices.of(context).rechercheLieu,
          positionService:
              positionService ?? FournisseurServices.of(context).position,
          aModifier: souvenir,
        ),
      ),
    );
    if (modifie != true || !mounted) return;
    _revenirIci();
    recharger();
    afficherMessage(context, 'Modifications enregistrées.');
  }

  Future<void> modifierAudience(SouvenirFeed souvenir) async {
    final abonnements = abonnementService;
    if (abonnements == null) return;
    final ({AudienceSouvenir audience, Set<String> amisTaguesIds}) actuelle;
    try {
      actuelle = await souvenirService.audienceActuelle(souvenir.id);
    } catch (_) {
      if (!mounted) return;
      afficherMessage(context, messageErreurGenerique);
      return;
    }
    if (!mounted) return;
    final choisie = await ouvrirFeuilleAudience(
      context,
      audienceInitiale: actuelle.audience,
      abonnementService: abonnements,
      tableService: _tables,
      amisTaguesIds: actuelle.amisTaguesIds,
    );
    if (choisie == null || !mounted) return;
    try {
      final tablesEnEchec = await souvenirService.modifierAudience(
        souvenir.id,
        choisie,
      );
      if (!mounted) return;
      afficherMessage(
        context,
        tablesEnEchec.isEmpty
            ? 'Audience mise à jour.'
            : 'Mise à jour, mais impossible de partager avec '
                  '${pluriel(tablesEnEchec.length, 'Table')}.',
      );
      recharger();
    } catch (_) {
      if (!mounted) return;
      afficherMessage(context, messageErreurGenerique);
    }
  }

  /// Un moment publié chez moi : après confirmation, le lieu devient
  /// « Chez quelqu'un » (pour tous les moments qui y sont).
  Future<void> retirerMonNom(SouvenirFeed souvenir) async {
    final restaurantId = souvenir.restaurantId;
    if (restaurantId == null) return;
    final c = TablCouleurs.of(context);
    final confirme = await showDialog<bool>(
      context: context,
      builder: (contexteDialogue) => AlertDialog(
        backgroundColor: c.plein,
        title: const Text('Retirer votre nom ?'),
        content: Text(
          'Le lieu ne dira plus « Chez ${souvenir.hotePseudo ?? 'vous'} » '
          'mais « Chez quelqu\'un », sur ce moment et sur ceux publiés au '
          'même endroit. Aucune adresse n\'est jamais enregistrée.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexteDialogue).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(contexteDialogue).pop(true),
            child: const Text('Retirer'),
          ),
        ],
      ),
    );
    if (confirme != true || !mounted) return;
    try {
      await souvenirService.retirerMonNomDuLieu(restaurantId);
    } catch (e) {
      debugPrint('ActionsPublications: retirer mon nom : $e');
      if (mounted) afficherMessage(context, messageErreurGenerique);
      return;
    }
    if (!mounted) return;
    _revenirIci();
    recharger();
    afficherMessage(context, 'Votre nom est retiré de ce lieu.');
  }

  /// Je ne figure plus parmi les présents ; le moment reste à son auteur.
  Future<void> retirerMonTag(SouvenirFeed souvenir) async {
    try {
      await souvenirService.retirerMonTag(souvenir.id);
    } catch (e) {
      debugPrint('ActionsPublications: retirer mon tag : $e');
      if (mounted) afficherMessage(context, messageErreurGenerique);
      return;
    }
    if (!mounted) return;
    _revenirIci();
    recharger();
    afficherMessage(context, 'Votre tag est retiré.');
  }

  /// Après confirmation : c'est définitif.
  Future<void> supprimerPublication(SouvenirFeed souvenir) async {
    final quoi = souvenir.estSouvenir ? 'ce souvenir' : 'ce moment';
    final c = TablCouleurs.of(context);
    final confirme = await showDialog<bool>(
      context: context,
      builder: (contexteDialogue) => AlertDialog(
        backgroundColor: c.plein,
        title: Text('Supprimer $quoi ?'),
        content: const Text(
          'Il disparaîtra de votre profil, avec ses photos, ses réactions '
          'et ses commentaires. C\'est définitif.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexteDialogue).pop(false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.of(contexteDialogue).pop(true),
            child: Text('Supprimer', style: TextStyle(color: c.erreur)),
          ),
        ],
      ),
    );
    if (confirme != true || !mounted) return;
    try {
      await souvenirService.supprimer(souvenir.id);
    } catch (e) {
      debugPrint('ActionsPublications: suppression : $e');
      if (mounted) afficherMessage(context, messageErreurGenerique);
      return;
    }
    if (!mounted) return;
    _revenirIci();
    recharger();
    afficherMessage(
      context,
      souvenir.estSouvenir ? 'Souvenir supprimé.' : 'Moment supprimé.',
    );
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
  /// ce qui varie d'un écran à l'autre arrive en paramètres.
  TablPublication construirePublication(
    SouvenirFeed souvenir, {
    required ContextePublication contexte,
    required VoidCallback onOuvrirLieu,
    VoidCallback? onOptions,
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
      ville: souvenir.ville,
      lieuPrive: souvenir.lieuPersonnel,
      hotePseudo: souvenir.hotePseudo,
      hotePhotoUrl: souvenir.hotePhotoUrl,
      emojiEmotion: souvenir.emotion?.emoji,
      legende: texteLegende(souvenir.legende),
      jaiReagi: souvenir.jaiReagi,
      compteJaime: compteLisible(souvenir.nombreReactions),
      compteCommentaires: compteLisible(souvenir.nombreCommentaires),
      onVoirPresents: () => voirPresents(souvenir),
      presents: [
        for (final p in souvenir.presents)
          BullePersonne(pseudo: p.pseudo, photoUrl: p.photoUrl),
      ],
      libellePresents: libellePresents(souvenir),
      libelleCommentaires: libelleVoirTousLesCommentaires(souvenir),
      commentaire: switch (souvenir.dernierCommentaire) {
        final c? => (
          pseudo: c.auteurPseudo,
          photoUrl: c.auteurPhotoUrl,
          texte: c.texte,
        ),
        null => null,
      },
      note: switch (noteDuMoment(souvenir.notes)) {
        final note? => libelleNote(note),
        null => null,
      },
      couronne: switch (souvenir.rangVisite) {
        final rang? when !souvenir.lieuPersonnel => libelleCouronne(rang),
        _ => null,
      },
      titreNotes: titreNotes(souvenir.auteurPseudo, estAMoi: souvenir.estAMoi),
      lignesNote: [
        for (final l in lignesNote(souvenir.notes))
          (
            libelle: l.libelle,
            etoiles: l.note,
            note: libelleNote(l.note.toDouble()),
          ),
      ],
      enregistre: souvenir.estEnvie,
      audienceRestreinte: souvenir.audienceRestreinte,
      onReagir: () => basculerReaction(souvenir),
      onCommenter: () => ouvrirCommentaires(souvenir),
      onOuvrirLieu: onOuvrirLieu,
      onEnregistrer: () => basculerEnvie(souvenir),
      onOptions: onOptions,
      onTapAuteur: souvenir.estAMoi
          ? ouvrirMonProfil
          : abonnementService == null
          ? null
          : () => ouvrirProfil(souvenir),
      instantsTotal: signal?.total ?? 0,
      instantsNonVus: signal?.nonVus ?? 0,
      onOuvrirInstants: onOuvrirInstants,
      onAjouterInstant: onAjouterInstant,
      onVoirRecette: souvenir.aUneRecette ? () => voirRecette(souvenir) : null,
    );
  }

  /// Qui était là : la liste, ouverte depuis les têtes en bas de la photo.
  /// Chacun ouvre son profil ; soi, l'onglet Profil.
  Future<void> voirPresents(SouvenirFeed souvenir) =>
      TablFeuillePresents.ouvrir(
        context,
        personnes: [
          for (final p in souvenir.presents)
            (
              pseudo: p.estMoi ? 'Vous' : p.pseudo,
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
    photoUrl: souvenir.recettePhotoUrl,
    texte: souvenir.recetteTexte,
  );
}

/// Les têtes de ceux qui ont aimé [souvenir], à côté de « a aimé », sur
/// un moment agrandi.
List<BullePersonne> bullesQuiOntAime(SouvenirFeed souvenir) => [
  for (final p in visagesQuiOntAime(souvenir))
    BullePersonne(pseudo: p.pseudo, photoUrl: p.photoUrl),
];
