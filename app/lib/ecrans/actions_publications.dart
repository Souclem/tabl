import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import 'ecran_finalisation.dart';
import 'ecran_profil_autre.dart';
import 'feuille_audience.dart';
import 'feuille_commentaires.dart';
import 'feuille_restaurant.dart';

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

  /// La publication dépliée sur place (une seule à la fois), voir
  /// [publicationDepliable].
  String? publicationOuverte;

  /// `null` tant que le premier chargement n'est pas terminé. Mutable :
  /// une réaction met à jour la liste en place, sans tout recharger.
  List<SouvenirFeed>? souvenirs;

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
      onNombre: (nombre) {
        final actuel = souvenirs?.where((s) => s.id == souvenir.id).firstOrNull;
        if (actuel == null || actuel.nombreCommentaires == nombre) return;
        remplacer(actuel.copierAvec(nombreCommentaires: nombre));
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
        dateLisible: dateLisibleSouvenir(
          souvenir.dateVisite,
          jourConnu: souvenir.jourConnu,
        ),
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
  /// choisir qui la voit, la supprimer), ou un moment publié chez moi (en
  /// retirer mon nom).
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
          ],
        );
    if (action != null && mounted) await action(souvenir);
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
      dateLisible: dateLisibleSouvenir(
        souvenir.dateVisite,
        jourConnu: souvenir.jourConnu,
      ),
      photoUrl: souvenir.photoUrl,
      autresPhotosUrls: souvenir.autresPhotosUrls,
      restaurantNom: souvenir.restaurantNom,
      ville: souvenir.ville,
      lieuPrive: souvenir.lieuPersonnel,
      hotePseudo: souvenir.hotePseudo,
      hotePhotoUrl: souvenir.hotePhotoUrl,
      emojiEmotion: souvenir.emotion?.emoji,
      legende: legendeAffichee(souvenir.legende),
      impressions: souvenir.impressions,
      jaiReagi: souvenir.jaiReagi,
      libelleReactions: libelleReactionsSouvenir(souvenir),
      bullesReactions: bullesQuiOntAime(souvenir),
      presents: [
        for (final p in souvenir.presents)
          BullePersonne(pseudo: p.pseudo, photoUrl: p.photoUrl),
      ],
      libellePresents: libellePresents(souvenir),
      libelleCommentaires: libelleVoirCommentaires(souvenir.nombreCommentaires),
      enregistre: souvenir.estEnvie,
      audienceRestreinte: souvenir.audienceRestreinte,
      onReagir: () => basculerReaction(souvenir),
      onCommenter: () => ouvrirCommentaires(souvenir),
      onOuvrirLieu: onOuvrirLieu,
      onEnregistrer: () => basculerEnvie(souvenir),
      onOptions: onOptions,
      onTapAuteur: abonnementService == null || souvenir.estAMoi
          ? null
          : () => ouvrirProfil(souvenir),
      instantsTotal: signal?.total ?? 0,
      instantsNonVus: signal?.nonVus ?? 0,
      onOuvrirInstants: onOuvrirInstants,
      onAjouterInstant: onAjouterInstant,
      onVoirRecette: souvenir.aUneRecette ? () => voirRecette(souvenir) : null,
    );
  }

  /// La recette d'un repas fait chez soi ou chez quelqu'un.
  Future<void> voirRecette(SouvenirFeed souvenir) => TablRecette.ouvrir(
    context,
    lieu: souvenir.restaurantNom,
    photoUrl: souvenir.recettePhotoUrl,
    texte: souvenir.recetteTexte,
  );
}

/// Les têtes de ceux qui ont aimé [souvenir], à côté de « a aimé » —
/// sur une publication comme sur un moment agrandi.
List<BullePersonne> bullesQuiOntAime(SouvenirFeed souvenir) => [
  for (final p in visagesQuiOntAime(souvenir))
    BullePersonne(pseudo: p.pseudo, photoUrl: p.photoUrl),
];
