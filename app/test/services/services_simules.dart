import 'package:app/services/services.dart';
import 'package:flutter/foundation.dart';

// Les services simulés partagés par les tests d'écrans : une base en
// mémoire, où les lectures rendent vide et les écritures ne font rien,
// et [ServicesSimules] pour les poser tous d'un coup au-dessus de l'app.
// Un test n'y redéfinit que ce qui compte pour lui :
//
//   class _FauxSouvenirService extends SouvenirServiceSimule {
//     @override
//     Future<List<SouvenirFeed>> feed() async => [monMoment];
//   }
//
// Ce qui n'a pas de valeur « vide » naturelle (un profil, un statut)
// lève une erreur qui dit quoi redéfinir.

Never _aRedefinir(String methode) =>
    throw UnimplementedError('$methode : à redéfinir dans le test');

/// [SouvenirService] en mémoire, vide.
class SouvenirServiceSimule implements SouvenirService {
  const SouvenirServiceSimule();

  @override
  Future<List<SouvenirFeed>?> dejaVu(VueMoments vue) async => null;

  @override
  Future<List<String>> ajouterSouvenir(NouveauSouvenir souvenir) async =>
      const [];

  @override
  Future<Set<String>> empreintesImportees() async => {};

  @override
  Future<Uint8List> octetsPhoto(String chemin) async => Uint8List(0);

  @override
  Future<({AudienceSouvenir audience, Set<String> amisTaguesIds})>
  audienceActuelle(String souvenirId) async => _aRedefinir('audienceActuelle');

  @override
  Future<List<String>> modifierAudience(
    String souvenirId,
    AudienceSouvenir audience,
  ) async => const [];

  @override
  Future<MomentModifiable> momentModifiable(String souvenirId) async =>
      _aRedefinir('momentModifiable');

  @override
  Future<List<String>> modifier(
    String souvenirId,
    MomentModifiable moment,
  ) async => const [];

  @override
  Future<List<SouvenirFeed>> feed() async => const [];

  @override
  Future<SouvenirFeed?> souvenir(String souvenirId) async => null;

  @override
  Future<List<SouvenirFeed>> souvenirsDe(String auteurId) async => const [];

  @override
  Future<List<VisiteProfil>> visitesDe(String auteurId) async => const [];

  @override
  Future<List<SouvenirFeed>> mesMomentsAvec(String profilId) async => const [];

  @override
  Future<List<SouvenirFeed>> momentsOuTague(String profilId) async => const [];

  @override
  Future<List<SouvenirFeed>> souvenirsDuRestaurant(String restaurantId) async =>
      const [];

  @override
  Future<List<SouvenirFeed>> visitesDuRestaurant(String restaurantId) async =>
      const [];

  @override
  Future<List<SouvenirFeed>> souvenirsDuReseauEtendu(
    String restaurantId,
  ) async => const [];

  @override
  Future<void> basculerEnvie(
    String restaurantId, {
    required bool envie,
  }) async {}

  @override
  Future<void> supprimer(String souvenirId) async {}

  @override
  Future<void> retirerMonNomDuLieu(String restaurantId) async {}
  @override
  Future<void> retirerMonTag(String souvenirId) async {}

  @override
  Future<void> reagir(
    String souvenirId, {
    required String? emoji,
    required String? avant,
  }) async {}

  @override
  Future<List<Commentaire>> commentaires(String souvenirId) async => const [];

  @override
  Future<void> commenter(
    String souvenirId,
    String texte, {
    String? parentId,
  }) async {}

  @override
  Future<void> basculerJaimeCommentaire(
    String commentaireId, {
    required bool aimer,
  }) async {}

  @override
  Future<void> supprimerCommentaire(String commentaireId) async {}

  @override
  Future<void> modifierCommentaire(String commentaireId, String texte) async {}
}

/// [AbonnementService] en mémoire, vide : personne, aucune demande, un
/// profil public.
class AbonnementServiceSimule implements AbonnementService {
  @override
  ProfilVisite? profilDejaVu(String id) => null;

  const AbonnementServiceSimule();

  @override
  Future<List<ProfilPublic>> rechercher(String requete) async => const [];

  @override
  Future<ProfilVisite> profil(String id) async => _aRedefinir('profil');

  @override
  Future<CompteursProfil> compteurs(String profilId) async =>
      _aRedefinir('compteurs');

  @override
  Future<StatutAbonnement> suivre(String suiviId) async =>
      _aRedefinir('suivre');

  @override
  Future<void> arreterDeSuivre(String suiviId) async {}

  @override
  Future<List<DemandeAbonnement>> demandesRecues() async => const [];

  @override
  Future<void> accepterDemande(String suiveurId) async {}

  @override
  Future<void> refuserDemande(String suiveurId) async {}

  @override
  Future<int> nombreDemandesEnAttente() async => 0;

  @override
  Future<List<ProfilPublic>> mesRelations() async => const [];

  @override
  Future<({List<ProfilPublic> abonnes, List<ProfilPublic> abonnements})>
  abonnesEtAbonnements() async =>
      (abonnes: const <ProfilPublic>[], abonnements: const <ProfilPublic>[]);

  @override
  Future<Set<String>> mesAbonnesIds() async => {};

  @override
  Future<bool> monProfilEstPrive() async => false;

  @override
  Future<String> definirPhotoProfil(Uint8List photo) async =>
      _aRedefinir('definirPhotoProfil');

  @override
  Future<StyleCouverture> styleCouverture(String profilId) async =>
      StyleCouverture.parDefaut;

  @override
  Future<void> definirStyleCouverture(StyleCouverture style) async {}

  @override
  Future<void> definirProfilPrive(bool prive) async {}

  @override
  Future<List<SuggestionAmi>> suggestions() async => const [];

  @override
  Future<void> ecarterSuggestion(String profilId) async {}

  @override
  Future<void> bloquer(String profilId) async {}

  @override
  Future<void> debloquer(String profilId) async {}

  @override
  Future<List<ProfilPublic>> comptesBloques() async => const [];
}

/// [RetourService] en mémoire : garde ce qui est envoyé à l'équipe.
class RetourServiceSimule implements RetourService {
  final List<({TypeRetour type, String texte, int captures})> envoyes = [];

  @override
  Future<void> envoyer({
    required TypeRetour type,
    required String texte,
    List<Uint8List> captures = const [],
  }) async =>
      envoyes.add((type: type, texte: texte, captures: captures.length));
}

/// [InstantService] en mémoire, vide : aucun Instant.
class InstantServiceSimule implements InstantService {
  const InstantServiceSimule();

  @override
  Future<void> creer({
    required String experienceId,
    required TypeMediaInstant type,
    required Uint8List media,
  }) async {}

  @override
  Future<List<InstantAffichable>> instantsDe(String experienceId) async =>
      const [];

  @override
  Future<void> marquerVu(String instantId) async {}

  @override
  Future<void> supprimer(String instantId) async {}

  @override
  Future<Map<String, SignalInstants>> signaux(
    List<String> experienceIds,
  ) async => const {};
}

/// [VersionAppService] sans exigence : l'app n'est jamais bloquée.
class VersionAppServiceSimule implements VersionAppService {
  const VersionAppServiceSimule();

  @override
  Future<ExigenceVersion?> exigence() async => null;
  @override
  Future<int?> buildInstalle() async => 1;
  @override
  Future<void> ouvrir(Uri lien) async {}
}

/// [NotificationService] en mémoire, vide : rien de neuf.
class NotificationServiceSimule
    with NouveautesParLaListe
    implements NotificationService {
  const NotificationServiceSimule();

  @override
  Future<({List<NotificationTabl> notifications, DateTime? vuesLe})>
  mesNotifications() async =>
      (notifications: const <NotificationTabl>[], vuesLe: null);

  @override
  Future<void> marquerVues(DateTime moment) async {}
}

/// [PositionService] sans position : la localisation est refusée.
class PositionServiceSimule implements PositionService {
  const PositionServiceSimule();

  @override
  Future<Coordonnees?> positionActuelle() async => null;
}

/// La fiche d'un restaurant, sans infos ni classement.
class FicheRestaurantServiceSimule implements FicheRestaurantService {
  const FicheRestaurantServiceSimule();

  @override
  Future<ComptesInfos> infos(String restaurantId) async => const ComptesInfos();
  @override
  Future<ReponseInfos?> maReponse(String restaurantId) async => null;
  @override
  Future<void> repondre(String restaurantId, ReponseInfos reponse) async {}
  @override
  Future<List<PlaceRestaurant>> classement(String restaurantId) async =>
      const [];
  @override
  Future<Decouverte?> decouverte(String restaurantId) async => null;

  @override
  Future<List<ChiffresRestaurant>> restaurantsDeMesAbonnements() async =>
      const [];

  @override
  Future<void> proposer(
    String restaurantId, {
    required List<String> a,
    required QuandProposition quand,
  }) async {}
}

/// Aucune liste ; créer rend la liste telle quelle, à moi.
class ListeServiceSimule implements ListeService {
  const ListeServiceSimule();

  @override
  Future<List<ListeRestaurants>> listesDe(String auteurId) async => const [];

  @override
  Future<List<ListeRestaurants>> listesEnregistrees() async => const [];

  @override
  Future<ListeRestaurants> creer({
    required String nom,
    String? description,
    required bool publique,
    required List<RestaurantDeListe> restaurants,
  }) async => ListeRestaurants(
    id: 'liste-$nom',
    auteurId: 'moi',
    auteurPseudo: 'moi',
    nom: nom,
    description: description,
    publique: publique,
    restaurants: restaurants,
    estAMoi: true,
  );

  @override
  Future<void> modifier(ListeRestaurants liste) async {}

  @override
  Future<void> supprimer(String listeId) async {}

  @override
  Future<ListeRestaurants> creerParRegle(
    RegleListe regle, {
    required List<RestaurantDeListe> restaurants,
    List<RestaurantDeListe> retraits = const [],
    bool publique = true,
  }) async => ListeRestaurants(
    id: 'regle-${regle.genre.name}-${regle.valeur}',
    auteurId: 'moi',
    auteurPseudo: '',
    nom: regle.valeur,
    publique: publique,
    estAMoi: true,
    restaurants: restaurants,
    regle: regle,
    retraits: retraits,
  );

  @override
  Future<void> supprimerParRegle(
    String listeId, {
    required bool supprimee,
  }) async {}

  @override
  Future<Set<RegleListe>> listesMasquees(String auteurId) async => const {};

  @override
  Future<void> enregistrer(String listeId, {required bool enregistrer}) async {}

  @override
  Future<Map<String, AdresseDeListe>> adresses(
    String profilId,
    Iterable<String> restaurants,
  ) async => const {};

  @override
  Future<List<RestaurantDeListe>> enregistrement() async => const [];

  @override
  Future<Map<String, String>> photos(Iterable<String> chemins) async =>
      const {};

  @override
  Future<List<ListeRestaurants>> listesDeMesAbonnements() async => const [];

  @override
  Future<RestaurantDeListe> restaurantPour(LieuRestaurant lieu) async =>
      RestaurantDeListe(
        restaurantId: lieu.restaurantId ?? 'trouve-${lieu.nom}',
        nom: lieu.nom,
        ville: lieu.ville,
        categories: lieu.categories,
      );

  @override
  Future<List<PhotoDeListe>> mesPhotos(Iterable<String> restaurants) async =>
      const [];

  @override
  Future<PhotoDeListe> deposerCouverture(
    String listeId,
    Uint8List photo,
  ) async => (
    chemin: '${prefixeCouverture}moi/$listeId/telephone.jpg',
    url: 'https://exemple.test/telephone.jpg',
  );

  @override
  Future<void> retirerCouvertures(Iterable<String> chemins) async {}

  @override
  Future<void> choisirCouverture(String listeId, List<String> chemins) async {}
}

/// Les Tables : aucune, et les actions ne font rien.
class TableServiceSimule implements TableService {
  const TableServiceSimule();

  @override
  Future<List<ResumeTable>> mesTables() async => const [];

  @override
  Future<List<ResumeTable>> mesInvitations() async => const [];

  @override
  Future<Map<String, Set<String>>> membresActifsParTable(
    List<String> tableIds,
  ) async => {for (final id in tableIds) id: <String>{}};

  @override
  Future<GroupeTable> creer({
    required String nom,
    String? emoji,
    List<String> membresInvitesIds = const [],
  }) async => _aRedefinir('creer');

  @override
  Future<GroupeTable> table(String tableId) async => _aRedefinir('table');

  @override
  Future<void> accepterInvitation(String tableId) async {}

  @override
  Future<void> refuserInvitation(String tableId) async {}

  @override
  Future<void> inviter(String tableId, String profilId) async {}

  @override
  Future<void> quitter(String tableId) async {}

  @override
  Future<void> retirerMembre(String tableId, String profilId) async {}

  @override
  Future<void> renommer(String tableId, String nom) async {}

  @override
  Future<void> supprimer(String tableId) async {}

  @override
  Future<
    ({
      List<ExperienceHistoireTable> experiences,
      List<RecurrenceTable> laOuOnRevient,
    })
  >
  histoire(String tableId) async => (
    experiences: const <ExperienceHistoireTable>[],
    laOuOnRevient: const <RecurrenceTable>[],
  );

  @override
  Future<List<PropositionTable>> propositions(String tableId) async => const [];

  @override
  Future<({PropositionTable proposition, bool dejaExistante})> proposer({
    required String tableId,
    required String nomRestaurant,
    required String ville,
  }) async => _aRedefinir('proposer');

  @override
  Future<void> repondreProposition(
    String propositionId, {
    required bool go,
  }) async {}

  @override
  Future<List<DecouverteTable>> decouvertes(String tableId) async => const [];

  @override
  Future<DetailProposition> detailProposition(String propositionId) async =>
      _aRedefinir('detailProposition');

  @override
  Future<void> definirDatesCandidates(
    String propositionId,
    List<DateTime> datesLocales,
  ) async {}

  @override
  Future<void> soumettreDisponibilites(
    String propositionId,
    List<String> dateCandidateIds,
  ) async {}

  @override
  Future<void> confirmerDate({
    required String propositionId,
    required String dateCandidateId,
    required String fuseauHoraire,
  }) async {}

  @override
  Future<void> ajouterHeure(String propositionId, String heure) async {}

  @override
  Future<void> replanifier(String propositionId) async {}

  @override
  Future<void> annulerProposition(String propositionId) async {}

  @override
  Future<List<MessageOrganisation>> messagesOrganisation(
    String propositionId,
  ) async => const [];

  @override
  Future<void> envoyerMessageOrganisation(
    String propositionId,
    String contenu,
  ) async {}

  @override
  Future<void> supprimerMessageOrganisation(String messageId) async {}
}

/// Personne n'est connecté ; se connecter ou s'inscrire est à redéfinir.
class AuthServiceSimule implements AuthService {
  const AuthServiceSimule();

  @override
  Future<Utilisateur> connexion({
    required String email,
    required String motDePasse,
  }) async => _aRedefinir('connexion');

  @override
  Future<ResultatInscription> inscription({
    required String email,
    required String motDePasse,
    required String pseudo,
  }) async => _aRedefinir('inscription');

  @override
  Future<Utilisateur?> utilisateurConnecte() async => null;

  @override
  Future<ResultatConnexionOAuth?> connexionApple() async => null;

  @override
  Future<ResultatConnexionOAuth?> connexionGoogle() async => null;

  @override
  Future<Utilisateur> completerProfil({
    required String id,
    required String email,
    required String pseudo,
  }) async => _aRedefinir('completerProfil');

  @override
  Future<void> envoyerCodeMotDePasse(String email) async {}

  @override
  Future<Utilisateur> changerMotDePasseAvecCode({
    required String email,
    required String code,
    required String nouveauMotDePasse,
  }) async => _aRedefinir('changerMotDePasseAvecCode');

  @override
  Future<void> deconnexion() async {}

  @override
  Future<void> supprimerCompte() async {}

  @override
  Stream<void> get sessionPerdue => const Stream.empty();
}

/// Les notifications coupées, gardées en mémoire : aucune au départ.
class ChoixNotificationsSimule implements ChoixNotifications {
  ChoixNotificationsSimule([Set<FamilleNotification>? coupees])
    : _coupees = {...?coupees};

  Set<FamilleNotification> _coupees;

  @override
  Future<Set<FamilleNotification>> coupees() async => {..._coupees};

  @override
  Future<void> couper(Set<FamilleNotification> familles) async =>
      _coupees = {...familles};
}

/// La carte : aucun lieu, aucune photo, et l'envie ne fait rien.
class CarteServiceSimule implements CarteService {
  const CarteServiceSimule();

  @override
  Future<List<LieuCarte>> lieuxReseau(
    ZoneCarte zone,
    FiltresCarte filtres, {
    ModeExplorer mode = ModeExplorer.cercle,
    int limite = nombreMaxLieuxCarte,
  }) async => const [];

  @override
  Future<List<LieuCarte>> lieuxReseauEtendu(
    ZoneCarte zone, {
    List<String>? categories,
    int limite = nombreMaxLieuxReseauEtendu,
  }) async => const [];

  @override
  Future<Map<String, String>> photos(Iterable<String> chemins) async =>
      const {};

  @override
  Future<LieuCarte?> lieuDuRestaurant(String restaurantId) async => null;

  @override
  Future<String> idRestaurant(LieuCarte lieu) async =>
      _aRedefinir('idRestaurant');

  @override
  Future<void> basculerEnvie(
    String restaurantId, {
    required bool envie,
  }) async {}
}

/// La recherche de lieux : rien trouvé.
/// Rien n'a été partagé, rien n'est lu, aucun lien.
class PartageServiceSimule implements PartageService {
  const PartageServiceSimule();

  @override
  Future<List<String>> prendreRecus() async => const [];
  @override
  Future<PublicationPartagee> lire(PublicationPartagee publication) async =>
      publication;
  @override
  Future<RestaurantRepere> reperer(
    PublicationPartagee publication, {
    Coordonnees? ici,
  }) async => const RestaurantRepere();
  @override
  Future<EnregistrementPartage> enregistrer(
    LieuRestaurant lieu,
    PublicationPartagee publication,
  ) async => (restaurantId: lieu.restaurantId ?? 'r-nouveau', nouveau: true);
  @override
  Future<void> retirer(String restaurantId) async {}
  @override
  Future<PublicationPartagee?> source(String restaurantId) async => null;
}

class RechercheLieuServiceSimule implements RechercheLieuService {
  const RechercheLieuServiceSimule();

  @override
  Future<List<LieuRestaurant>> rechercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async => const [];

  @override
  Future<List<LieuRestaurant>> lieuxProches({
    required double latitude,
    required double longitude,
    double rayonM = 250,
    int limite = 8,
  }) async => const [];

  @override
  Future<LieuxDeZone> lieuxDansZone(
    ZoneCarte zone, {
    required int zoom,
  }) async => (lieux: const <LieuRestaurant>[], groupes: const <GroupeLieux>[]);

  @override
  Future<List<LieuRestaurant>> mesLieuxPersonnels() async => const [];
}

/// [RestaurantsTabl] simulé : la base ne connaît rien, ne retrouve rien ;
/// créer rend « nouveau ». Les annuaires se testent en redéfinissant ce
/// qui compte.
class RestaurantsTablSimule extends RechercheLieuServiceSimule
    implements RestaurantsTabl {
  const RestaurantsTablSimule();

  @override
  Future<String?> idSansAnnuaire(LieuRestaurant lieu) async =>
      lieu.restaurantId;

  @override
  Future<String?> idPar(LienAnnuaire lien) async => null;

  @override
  Future<String> creer(LieuRestaurant lieu, LienAnnuaire lien) async =>
      'nouveau';
}

/// [EnvoiPublications] simulé : rien n'attend d'être envoyé, rien n'est
/// à montrer. Envoyer, annuler ou relire un envoi : à redéfinir.
class EnvoiPublicationsSimule implements EnvoiPublications {
  EnvoiPublicationsSimule([this._brouillons]);

  final BrouillonsLocaux? _brouillons;

  @override
  BrouillonsLocaux get brouillons => _brouillons ?? _aRedefinir('brouillons');

  @override
  bool get connecte => true;

  @override
  final aMontrer = ValueNotifier<List<ResultatReprise>>(const []);

  @override
  void acquitter(ResultatReprise resultat) {}

  @override
  Future<void> programmerRappels() async {}

  @override
  Future<void> retirerRappels() async {}

  @override
  Future<List<EnvoiPublication>> enAttenteDEnvoi() async => const [];

  @override
  Future<List<ResultatReprise>> reprendre({bool auLancement = false}) async =>
      const [];

  @override
  Future<ResultatEnvoi> envoyer(
    String brouillonId, {
    void Function(int envoyees, int total)? surProgression,
  }) async => _aRedefinir('envoyer');

  @override
  Future<void> detacher(String brouillonId) async {}

  @override
  Future<EtatReel> etatReel(String brouillonId) async =>
      _aRedefinir('etatReel');

  @override
  Future<bool> mettreEnAttente(String brouillonId) async =>
      _aRedefinir('mettreEnAttente');

  @override
  Future<bool> garderEnBrouillon(String brouillonId) async =>
      _aRedefinir('garderEnBrouillon');
}

/// Les premiers pas vus, gardés en mémoire le temps d'un test.
class MemoirePremiersPasSimulee implements MemoirePremiersPas {
  MemoirePremiersPasSimulee([Map<String, Set<String>>? deja])
    : parCompte = {...?deja};

  final Map<String, Set<String>> parCompte;

  @override
  Future<Set<String>> vus(String compteId) async => {...?parCompte[compteId]};

  @override
  Future<void> retenir(String compteId, Set<String> vus) async =>
      parCompte[compteId] = {...vus};
}

/// Tous les services de l'app pour un test ([ServicesTabl]), à poser
/// avec `FournisseurServices`. Souvenirs, abonnements, Instants,
/// notifications, position et version sont simulés et vides ; les autres, un test
/// les donne s'il s'en sert — sinon, s'en servir dit lequel manque.
/// Le géocodage simulé : [endroits] pour toute recherche (aucun par
/// défaut).
class RechercheEndroitServiceSimule implements RechercheEndroitService {
  const RechercheEndroitServiceSimule([this.endroits = const []]);

  final List<EndroitTrouve> endroits;

  @override
  Future<List<EndroitTrouve>> chercher(
    String texte, {
    double? latitude,
    double? longitude,
  }) async => endroits;
}

class ServicesSimules implements ServicesTabl {
  ServicesSimules({
    AuthService? auth,
    this.souvenirs = const SouvenirServiceSimule(),
    this.abonnements = const AbonnementServiceSimule(),
    TableService? tables,
    CarteService? carte,
    AvisService? avis,
    this.instants = const InstantServiceSimule(),
    this.notifications = const NotificationServiceSimule(),
    ChoixNotifications? choixNotifications,
    DemandeDeNote? demandeDeNote,
    this.listes = const ListeServiceSimule(),
    this.ficheRestaurant = const FicheRestaurantServiceSimule(),
    this.partage = const PartageServiceSimule(),
    this.notificationsSysteme,
    RechercheLieuService? rechercheLieu,
    this.rechercheEndroit = const RechercheEndroitServiceSimule(),
    this.position = const PositionServiceSimule(),
    RetourService? retour,
    this.version = const VersionAppServiceSimule(),
    EnvoiPublications? envois,
    this._camera,
    PremiersPas? premiersPas,
    EtatReseau? reseau,
  }) : reseau = reseau ?? EtatReseau(),
       choixNotifications = choixNotifications ?? ChoixNotificationsSimule(),
       demandeDeNote = demandeDeNote ?? DemandeDeNote.eteinte(),
       auth = auth ?? _AuthNonFourni(),
       premiersPas = premiersPas ?? PremiersPas.eteint(),
       tables = tables ?? _TablesNonFournies(),
       carte = carte ?? _CarteNonFournie(),
       avis = avis ?? _AvisNonFourni(),
       rechercheLieu = rechercheLieu ?? _RechercheNonFournie(),
       retour = retour ?? _RetourNonFourni(),
       envois = envois ?? _EnvoisNonFournis();

  @override
  final EtatReseau reseau;

  @override
  final AuthService auth;
  @override
  final SouvenirService souvenirs;
  @override
  final AbonnementService abonnements;
  @override
  final TableService tables;
  @override
  final CarteService carte;
  @override
  final AvisService avis;
  @override
  final InstantService instants;
  @override
  final NotificationService notifications;
  @override
  final ChoixNotifications choixNotifications;
  @override
  final DemandeDeNote demandeDeNote;
  @override
  final ListeService listes;
  @override
  final FicheRestaurantService ficheRestaurant;
  @override
  final PartageService partage;
  @override
  final NotificationsSysteme? notificationsSysteme;
  @override
  final RechercheLieuService rechercheLieu;
  @override
  final RechercheEndroitService rechercheEndroit;
  @override
  final PositionService position;
  @override
  final RetourService retour;
  @override
  final VersionAppService version;
  @override
  final EnvoiPublications envois;

  /// Éteints par défaut : un test d'écran ne voit pas de bulles, sauf
  /// s'il en donne ([MemoirePremiersPasSimulee]).
  @override
  final PremiersPas premiersPas;

  final CameraService Function()? _camera;

  @override
  CameraService nouvelleCamera() => _camera?.call() ?? _CameraNonFournie();
}

/// Un service qu'un test n'a pas donné à [ServicesSimules] : s'en servir
/// dit lequel manque.
mixin _NonFourni {
  String get nom;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError(
    '$nom non fourni à ServicesSimules : passez-le au constructeur.',
  );
}

class _AuthNonFourni with _NonFourni implements AuthService {
  @override
  String get nom => 'auth';

  /// Écoutée par l'écran principal : silencieuse tant qu'on ne la fournit
  /// pas.
  @override
  Stream<void> get sessionPerdue => const Stream.empty();
}

class _TablesNonFournies with _NonFourni implements TableService {
  @override
  String get nom => 'tables';
}

class _CarteNonFournie with _NonFourni implements CarteService {
  @override
  String get nom => 'carte';
}

class _AvisNonFourni with _NonFourni implements AvisService {
  @override
  String get nom => 'avis';
}

class _RechercheNonFournie with _NonFourni implements RechercheLieuService {
  @override
  String get nom => 'rechercheLieu';
}

class _RetourNonFourni with _NonFourni implements RetourService {
  @override
  String get nom => 'retour';
}

class _EnvoisNonFournis with _NonFourni implements EnvoiPublications {
  @override
  String get nom => 'envois';
}

class _CameraNonFournie with _NonFourni implements CameraService {
  @override
  String get nom => 'camera';
}
