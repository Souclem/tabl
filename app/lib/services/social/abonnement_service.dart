import 'dart:typed_data';

import 'profil_public.dart';
import 'style_couverture.dart';
import 'suggestion_ami.dart';

/// Contrat du graphe social de Tabl.
///
/// Suivi asymétrique type Instagram, pas amitié mutuelle type Facebook :
/// `A` peut suivre `B` sans que `B` suive `A`. Vers un profil privé (le
/// réglage par défaut), suivre crée une demande que l'autre accepte ou
/// refuse ; vers un profil public, l'abonnement est immédiat.
abstract interface class AbonnementService {
  /// Cherche des profils par pseudo (jamais soi-même), avec la relation
  /// déjà résolue pour chacun.
  Future<List<ProfilPublic>> rechercher(String requete);

  /// Le profil d'une autre personne, avec où j'en suis avec elle.
  Future<ProfilVisite> profil(String id);

  /// Le dernier [profil] lu de [id] pendant cette session, par le compte
  /// connecté : il s'affiche tout de suite pendant qu'on le relit (le
  /// profil d'un autre montrait la lune à chaque ouverture). `null` :
  /// jamais lu.
  ProfilVisite? profilDejaVu(String id);

  /// Moments publiés, abonnés et abonnements d'un profil (relations
  /// acceptées seulement). Visibles sur tout profil, même privé, comme
  /// Instagram : les moments et les listes restent protégés.
  Future<CompteursProfil> compteurs(String profilId);

  /// Suit [suiviId] : abonnement immédiat si son profil est public
  /// ([StatutAbonnement.abonne]), demande en attente sinon
  /// ([StatutAbonnement.demandeEnvoyee]).
  Future<StatutAbonnement> suivre(String suiviId);

  /// Annule une demande envoyée, ou se désabonne si elle était déjà
  /// acceptée — même opération côté base : supprimer la ligne où on est
  /// le suiveur.
  Future<void> arreterDeSuivre(String suiviId);

  /// Les demandes reçues, en attente de réponse.
  Future<List<DemandeAbonnement>> demandesRecues();

  Future<void> accepterDemande(String suiveurId);

  /// Refuse une demande reçue, ou retire un abonné déjà accepté — même
  /// opération côté base : supprimer la ligne où on est le suivi.
  Future<void> refuserDemande(String suiveurId);

  /// Nombre de demandes en attente de réponse — pour le badge sur
  /// l'entrée vers l'écran Abonnés.
  Future<int> nombreDemandesEnAttente();

  /// Mes abonnés et mes abonnements (relations acceptées, dans un sens
  /// ou l'autre), sans doublon. Sert à proposer qui taguer comme présent
  /// et qui choisir dans "Qui peut voir ?".
  Future<List<ProfilPublic>> mesRelations();

  /// Mes abonnés (ceux qui me suivent) et mes abonnements (ceux que je
  /// suis), relations acceptées seulement. Le statut de chaque profil
  /// dit où j'en suis avec lui ("Suivre en retour" possible pour un
  /// abonné que je ne suis pas).
  Future<({List<ProfilPublic> abonnes, List<ProfilPublic> abonnements})>
  abonnesEtAbonnements();

  /// Identifiants de mes abonnés acceptés (ceux qui me suivent) — c'est
  /// "Tout le monde" quand mon profil est privé.
  Future<Set<String>> mesAbonnesIds();

  /// `true` si mon profil est privé (réglage par défaut).
  Future<bool> monProfilEstPrive();

  /// Remplace ma photo de profil (déjà recadrée, JPEG) ; retourne son
  /// adresse publique.
  Future<String> definirPhotoProfil(Uint8List photo);

  /// Le style de couverture d'un profil (le mien compris).
  Future<StyleCouverture> styleCouverture(String profilId);

  /// Change le style de ma couverture.
  Future<void> definirStyleCouverture(StyleCouverture style);

  /// Rend mon profil privé ou public. Passer en public accepte toutes
  /// les demandes en attente, comme Instagram : elles n'ont plus de
  /// raison d'attendre.
  Future<void> definirProfilPrive(bool prive);

  /// Des gens que je connais peut-être, déjà classés (voir
  /// [classerSuggestions]) : ni moi, ni ceux que je suis ou à qui j'ai
  /// demandé, ni ceux qui attendent ma réponse, ni ceux que j'ai écartés.
  Future<List<SuggestionAmi>> suggestions();

  /// Le « ✕ » d'une suggestion : elle ne revient plus. La personne n'en
  /// sait rien, et reste trouvable par la recherche.
  Future<void> ecarterSuggestion(String profilId);

  /// Bloque [profilId] : plus rien ne passe entre nous, dans les deux sens
  /// (moments, commentaires, j'aime, suivre, taguer — la base y veille),
  /// et nos abonnements mutuels sont retirés, comme nos tags l'un sur
  /// l'autre (le sien sur mes moments, le mien sur les siens). Personne
  /// n'en est prévenu.
  Future<void> bloquer(String profilId);

  /// Lève le blocage. Les abonnements et les tags retirés ne reviennent
  /// pas.
  Future<void> debloquer(String profilId);

  /// Les comptes que j'ai bloqués, du plus récent au plus ancien : on les
  /// débloque depuis les Réglages (leur profil n'est plus trouvable).
  Future<List<ProfilPublic>> comptesBloques();
}
