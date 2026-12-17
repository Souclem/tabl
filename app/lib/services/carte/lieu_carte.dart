import '../restaurants/categories_lieu.dart';

import '../../l10n/textes.dart';
import 'noms_villes.dart';

/// Un proche mis en avant sur un lieu : sa tête et son pseudo.
typedef VisageCarte = ({String pseudo, String? photoUrl});

/// Un lieu de l'Explorer, déjà résumé par la base. En mode « Le
/// cercle », un restaurant où au moins un de mes proches est allé — ou,
/// en plus, un restaurant du réseau étendu ([etendus]) ; en « Envies »,
/// une adresse gardée ; en « Ma carte », un lieu où je suis allé. Les
/// chiffres tiennent déjà compte des filtres de la recherche qui l'a
/// renvoyé.
class LieuCarte {
  const LieuCarte({
    required this.nom,
    required this.ville,
    required this.latitude,
    required this.longitude,
    this.restaurantId,
    this.fsqPlaceId,
    this.quartier,
    this.adresse,
    this.categories = const [],
    this.amis = 0,
    this.visites = 0,
    this.coupsDeCoeur = 0,
    this.visiteParMoi = false,
    this.estEnvie = false,
    this.amiPseudo,
    this.amisQuiReviennent = 0,
    this.derniereVisite,
    this.arriveeLe,
    this.ressentis = const [],
    this.datesRessentis = const [],
    this.cheminPhoto,
    this.visages = const [],
    this.idsVisages = const [],
    this.mesVisites = 0,
    this.maPremiereVisite,
    this.maDerniereVisite,
    this.etendus = 0,
  });

  final String nom;
  final String ville;
  final double latitude;
  final double longitude;

  /// `null` pour un lieu qui n'est encore que dans l'annuaire.
  final String? restaurantId;
  final String? fsqPlaceId;
  final String? quartier;
  final String? adresse;
  final List<String> categories;

  /// Proches différents qui y sont allés (moi exclu).
  final int amis;

  /// Visites de mon réseau, les miennes comprises.
  final int visites;

  /// Visites notées 😍.
  final int coupsDeCoeur;
  final bool visiteParMoi;

  /// Dans mes envies.
  final bool estEnvie;

  /// Le proche mis en avant (celui qui y est allé le plus souvent).
  final String? amiPseudo;

  /// Proches qui y sont allés au moins deux fois.
  final int amisQuiReviennent;

  /// La dernière visite d'un proche.
  final DateTime? derniereVisite;

  /// Le jour où ce lieu est arrivé sur ma carte, par le repas d'un proche
  /// que je suivais déjà ; `null` : il y était déjà (un proche y était allé
  /// avant que je le suive), ou la base ne le dit pas.
  final DateTime? arriveeLe;

  /// Les ressentis de mes proches (emoji), du plus récent au plus ancien.
  final List<String> ressentis;

  /// Quand chacun de ces ressentis a été donné, dans le même ordre ; vide :
  /// la base ne le dit pas.
  final List<DateTime?> datesRessentis;

  /// La photo la plus récente qu'on a le droit de voir : chemin dans le
  /// bucket `souvenirs`, à signer avant de l'afficher.
  final String? cheminPhoto;

  /// Quelques proches (quatre au plus), les plus fidèles d'abord.
  final List<VisageCarte> visages;

  /// Leur compte, dans le même ordre : une tête touchée ouvre son profil.
  final List<String> idsVisages;

  final int mesVisites;
  final DateTime? maPremiereVisite;
  final DateTime? maDerniereVisite;

  /// Les personnes du réseau étendu (les abonnements de mes abonnements)
  /// qui y sont allées, comptées sans être nommées : seuls les comptes
  /// qui me laissent voir leur moment donnent leur tête ([visages]),
  /// leur note ([ressentis]) et leur photo. 0 : un lieu de mon réseau.
  final int etendus;

  /// Identifiant stable sur la carte, quelle que soit l'origine du lieu.
  String get cle => restaurantId ?? 'fsq:$fsqPlaceId';

  /// Visité par mon réseau ou mis en envie — par opposition aux simples
  /// points de l'annuaire.
  bool get duReseau => visites > 0 || estEnvie;

  /// Seul le réseau étendu y est allé.
  bool get duReseauEtendu => etendus > 0 && amis == 0;

  /// Mon cercle y revient : au moins un proche y est allé deux fois.
  bool get leCercleRevient => amisQuiReviennent > 0;

  /// L'ami mis en avant, et le nombre d'autres amis qui y sont allés.
  /// `null` si aucun ami n'y est allé.
  ({String pseudo, int autres})? get amiEnAvant {
    final pseudo = amiPseudo ?? visages.firstOrNull?.pseudo;
    if (pseudo == null || amis == 0) return null;
    return (pseudo: pseudo, autres: amis - 1);
  }

  /// "Italien · Rue du Pont 16, Liège".
  String get description {
    final morceaux = [
      if (categories.isNotEmpty) libelleCategorie(categories.first),
      [?adresse, if (ville.isNotEmpty) nomVilleLisible(ville)].join(', '),
    ];
    return morceaux.where((m) => m.isNotEmpty).join(' · ');
  }

  /// "Emma et 2 autres y sont allés" / "Vous y êtes allé" — jamais un
  /// chiffre seul, comme sur le Feed.
  String get resumeVisites {
    final ami = amiEnAvant;
    if (ami == null) {
      if (visiteParMoi) return tr.vousYEtesAlle;
      return estEnvie ? tr.dansVosEnvies : tr.personneDeVotreReseauN;
    }
    final qui = ami.autres == 0
        ? ami.pseudo
        : tr.pseudoEtNbAutres(ami.pseudo, ami.autres);
    if (visiteParMoi) return tr.quiEtVousYEtes(qui);
    return tr.pseudoYEstAlle(qui, ami.autres + 1);
  }

  /// Le même lieu, entré dans Tabl et/ou avec une envie changée.
  LieuCarte copierAvec({String? restaurantId, bool? estEnvie}) {
    return LieuCarte(
      nom: nom,
      ville: ville,
      latitude: latitude,
      longitude: longitude,
      restaurantId: restaurantId ?? this.restaurantId,
      fsqPlaceId: fsqPlaceId,
      quartier: quartier,
      adresse: adresse,
      categories: categories,
      amis: amis,
      visites: visites,
      coupsDeCoeur: coupsDeCoeur,
      visiteParMoi: visiteParMoi,
      estEnvie: estEnvie ?? this.estEnvie,
      amiPseudo: amiPseudo,
      amisQuiReviennent: amisQuiReviennent,
      derniereVisite: derniereVisite,
      ressentis: ressentis,
      datesRessentis: datesRessentis,
      cheminPhoto: cheminPhoto,
      visages: visages,
      idsVisages: idsVisages,
      mesVisites: mesVisites,
      maPremiereVisite: maPremiereVisite,
      maDerniereVisite: maDerniereVisite,
      etendus: etendus,
    );
  }
}

/// Une zone rectangulaire de la carte (ce qui est visible à l'écran).
class ZoneCarte {
  const ZoneCarte({
    required this.sud,
    required this.ouest,
    required this.nord,
    required this.est,
  });

  /// Toute la Terre.
  static const monde = ZoneCarte(sud: -90, ouest: -180, nord: 90, est: 180);

  final double sud;
  final double ouest;
  final double nord;
  final double est;

  bool contient(double latitude, double longitude) =>
      latitude >= sud &&
      latitude <= nord &&
      longitude >= ouest &&
      longitude <= est;

  /// [autre] tient tout entière dedans.
  bool contientZone(ZoneCarte autre) =>
      autre.sud >= sud &&
      autre.nord <= nord &&
      autre.ouest >= ouest &&
      autre.est <= est;

  /// La même, agrandie de [part] de sa taille de chaque côté, sans
  /// sortir de la Terre.
  ZoneCarte elargie(double part) {
    final hauteur = (nord - sud) * part;
    final largeur = (est - ouest) * part;
    return ZoneCarte(
      sud: (sud - hauteur).clamp(-90, 90),
      ouest: (ouest - largeur).clamp(-180, 180),
      nord: (nord + hauteur).clamp(-90, 90),
      est: (est + largeur).clamp(-180, 180),
    );
  }
}
