import 'dart:typed_data';

import 'audience_souvenir.dart';
import 'commentaire.dart';
import 'couverture_profil.dart';
import 'moment_modifiable.dart';
import 'nouveau_souvenir.dart';
import 'souvenir_feed.dart';
import 'memoire_moments.dart';

/// Les moments et les souvenirs : les lire (Feed, profil, lieu), les
/// ajouter (un repas passé), les modifier, y réagir et les commenter.
///
/// Publier un moment ne passe pas par ici : voir `PublicationEnDeuxTemps`
/// (la photo d'abord, le reste ensuite, rejouable après une coupure).
abstract interface class SouvenirService {
  /// Ajoute un repas passé à son profil ([NouveauSouvenir]) : il se range
  /// à sa date sur le profil et la carte, jamais dans le Feed. Retourne
  /// les Tables dont l'association a échoué (vide si tout a réussi) : le
  /// souvenir, lui, est créé quoi qu'il arrive.
  Future<List<String>> ajouterSouvenir(NouveauSouvenir souvenir);

  /// Les empreintes des photos déjà rangées dans mes souvenirs, pour
  /// qu'un import les ignore.
  Future<Set<String>> empreintesImportees();

  /// L'audience actuelle d'un souvenir déjà publié, et les amis tagués
  /// (ils voient toujours le moment : [ContexteAudience.personnesVisibles]) — pour
  /// préremplir la feuille "Qui peut voir ?". Réservé à l'auteur (RLS).
  Future<({AudienceSouvenir audience, Set<String> amisTaguesIds})>
  audienceActuelle(String souvenirId);

  /// Remplace l'audience d'un souvenir déjà publié : mode, personnes et
  /// Tables (les Tables retirées sont désassociées, les nouvelles
  /// ajoutées — règle 42, 48). Ne change jamais la date d'origine du
  /// souvenir (règle 40, 68) ni ne recrée d'item Feed (règle 41, 65).
  /// Retourne les Tables dont l'association a échoué. Réservé à
  /// l'auteur (RLS).
  Future<List<String>> modifierAudience(
    String souvenirId,
    AudienceSouvenir audience,
  );

  /// Un de ses moments tel qu'il est, pour le modifier. Réservé à
  /// l'auteur (RLS).
  Future<MomentModifiable> momentModifiable(String souvenirId);

  /// Enregistre [moment] sur l'un de ses moments, à la place de ce qu'il
  /// disait. Ses photos, sa date et sa place dans le Feed ne bougent pas
  /// (comme [modifierAudience]). Même retour : les Tables dont
  /// l'association a échoué.
  Future<List<String>> modifier(String souvenirId, MomentModifiable moment);

  /// Le contenu d'une photo publiée ([chemin] dans le stockage) : un
  /// moment qu'on modifie remet ses photos dans la caméra.
  Future<Uint8List> octetsPhoto(String chemin);

  /// Le Feed : les souvenirs qu'on a le droit de voir (les siens, et ceux
  /// des abonnements acceptés — la RLS de `souvenirs` s'en charge, ce
  /// service n'a rien à filtrer lui-même), du plus récent au plus ancien.
  /// Sans les repas passés ajoutés après coup ([ajouterSouvenir]).
  Future<List<SouvenirFeed>> feed();

  /// La liste de [vue] telle qu'on l'a lue la dernière fois sur ce
  /// téléphone, à montrer tout de suite pendant qu'on la relit ; `null` si
  /// rien de récent n'est connu (voir `MemoireMoments`).
  Future<List<SouvenirFeed>?> dejaVu(VueMoments vue);

  /// Un seul souvenir, s'il est visible (une notification y mène) ;
  /// `null` sinon.
  Future<SouvenirFeed?> souvenir(String souvenirId);

  /// Les souvenirs publiés d'un seul auteur, même ordre que [feed] —
  /// pour une page de profil. La RLS reste seule juge : sur le profil de
  /// quelqu'un qu'on ne suit pas, la liste revient simplement vide.
  Future<List<SouvenirFeed>> souvenirsDe(String auteurId);

  /// Tous les repas publiés d'un auteur, réduits à leur lieu et leur date
  /// (la couverture et l'onglet Restaurants du profil), du plus récent au
  /// plus ancien. Même juge que [souvenirsDe] : la RLS.
  Future<List<VisiteProfil>> visitesDe(String auteurId);

  /// Mes propres moments où [profilId] est tagué comme présent — avec
  /// ceux de son profil où c'est moi qui le suis, ils font « vos
  /// moments à deux ».
  Future<List<SouvenirFeed>> mesMomentsAvec(String profilId);

  /// Les moments publiés par d'autres où [profilId] est tagué (l'onglet
  /// de ses tags, maquette « G » du 2026-12-03), du plus récent au plus
  /// ancien. **Seulement ceux d'un auteur au profil public, visibles par
  /// « Tout le monde »** (décision du 2026-12-03 : on ne voit pas qui a un
  /// profil privé, alors ce qu'un compte privé réserve à ses abonnés ne
  /// se retrouve jamais sur le profil d'un autre) ; les mêmes pour tous,
  /// son propre profil compris. La RLS garde le
  /// reste (blocages) ; un tag retiré n'y est plus.
  Future<List<SouvenirFeed>> momentsOuTague(String profilId);

  /// Les avis de mon réseau sur un restaurant (même réseau que le Feed :
  /// les miens, ceux des personnes que je suis, ceux qui m'ont été
  /// adressés), du plus récent au plus ancien — pour sa page.
  Future<List<SouvenirFeed>> souvenirsDuRestaurant(String restaurantId);

  /// Les mêmes, sans la limite de [nombreMaxSouvenirsCharges] mais réduits
  /// à ce qui se compte (qui, quand, le ressenti, les notes) : ni photo, ni
  /// réactions, ni commentaires. Pour un restaurant très fréquenté.
  Future<List<SouvenirFeed>> visitesDuRestaurant(String restaurantId);

  /// Les publications du réseau étendu (les abonnements de mes
  /// abonnements) sur un restaurant, seulement celles que la règle de
  /// visibilité me laisse voir (en pratique, des comptes publics), du
  /// plus récent au plus ancien — pour la fiche d'une adresse du réseau
  /// étendu.
  Future<List<SouvenirFeed>> souvenirsDuReseauEtendu(String restaurantId);

  /// Ajoute le restaurant à mes envies ("Enregistrer") ou l'en retire.
  Future<void> basculerEnvie(String restaurantId, {required bool envie});

  /// Supprime l'un de ses souvenirs ou de ses moments, définitivement :
  /// ses photos, réactions, commentaires et Instants partent avec lui.
  /// Réservé à l'auteur (RLS).
  Future<void> supprimer(String souvenirId);

  /// On a publié un moment « chez moi » ([SouvenirFeed.jeSuisLHote]) : je
  /// retire mon nom de ce lieu, qui devient « Chez quelqu'un » sur tous
  /// les moments qui y sont. Réservé à l'hôte (RLS).
  Future<void> retirerMonNomDuLieu(String restaurantId);

  /// Je suis tagué sur ce moment ([SouvenirFeed.jeSuisTague]) : je m'en
  /// retire. Le moment reste à son auteur ; je n'y figure plus.
  Future<void> retirerMonTag(String souvenirId);

  /// Ma réaction à ce moment devient [emoji] (un de `emojisReaction`) ;
  /// `null` la retire. [avant] : ma réaction affichée jusqu'ici, pour
  /// savoir s'il faut la poser ou seulement changer son émoji.
  Future<void> reagir(
    String souvenirId, {
    required String? emoji,
    required String? avant,
  });

  /// Les commentaires d'un souvenir et leurs réponses, du plus ancien au
  /// plus récent — [filsDeCommentaires] les range en fils.
  Future<List<Commentaire>> commentaires(String souvenirId);

  /// Publie un commentaire ; avec [parentId], une réponse à ce
  /// commentaire-là, qui doit répondre au moment lui-même (un seul
  /// niveau : voir [Commentaire.filId]).
  Future<void> commenter(String souvenirId, String texte, {String? parentId});

  /// Ajoute son j'aime à un commentaire si [aimer] est vrai, le retire
  /// sinon.
  Future<void> basculerJaimeCommentaire(
    String commentaireId, {
    required bool aimer,
  });

  /// Retire son propre commentaire.
  Future<void> supprimerCommentaire(String commentaireId);

  /// Remplace le texte de son propre commentaire.
  Future<void> modifierCommentaire(String commentaireId, String texte);
}
