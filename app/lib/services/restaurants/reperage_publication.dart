import 'dart:async';

import '../carte/lieu_carte.dart';
import '../carte/recherche_endroit.dart';
import '../position/position_service.dart';
import 'distance.dart';
import 'identification_ia.dart';
import 'lieu_restaurant.dart';
import 'publication_partagee.dart';
import 'recherche_lieu_service.dart';

import '../recherche_texte.dart';

/// Ce qu'une publication dit de son restaurant, du plus sûr au moins sûr.
class IndicesPublication {
  const IndicesPublication({
    this.noms = const [],
    this.adresse,
    this.villes = const [],
    this.position,
  });

  /// Les noms possibles (le lieu tagué, puis [pistesRestaurant]).
  final List<String> noms;

  /// « Pl. de la Chapelle 5, 1000 Bruxelles » (lieu tagué, légende).
  final String? adresse;

  /// Les villes possibles ; [VilleIndice.sure] : venue du lieu tagué ou de
  /// l'adresse, pas devinée dans le texte.
  final List<VilleIndice> villes;

  /// Un lien Google Maps donne l'endroit lui-même.
  final Coordonnees? position;
}

typedef VilleIndice = ({String nom, bool sure});

/// Les [IndicesPublication] d'une publication lue.
IndicesPublication indicesPublication(PublicationPartagee p) {
  final lieu = p.lieu;
  final texte = p.texte ?? '';
  final noms = <String>[];
  final vus = <String>{};
  void nom(String? n) {
    final t = n?.trim();
    if (t == null || t.length < 2 || !vus.add(normaliserNom(t))) return;
    noms.add(t);
  }

  // Un lieu tagué qui n'est pas un restaurant (une gare, un quartier, un
  // pont) : on n'en garde que la commune.
  final lieuPrecis =
      lieu != null && lieuTagueRestaurant(lieu.nom, lieu.adresse);
  if (lieuPrecis) nom(lieu.nom);
  // Le compte qui publie (Instagram) : un restaurant parle souvent de
  // lui-même sans se nommer (« La dolce vita is in the air ») — son nom
  // d'abord ; s'il cite un autre compte (« Chez @sun.brussels »), après
  // la légende.
  final compte = p.compte;
  final duCompte = compte == null
      ? const <String>[]
      : pistesDuCompte(compte, p.nomCompte);
  final citeUnAutre =
      compte != null &&
      RegExp(r'@([\w.]*\w)')
          .allMatches(texte)
          .any((m) => m.group(1)!.toLowerCase() != compte.toLowerCase());
  if (!citeUnAutre) duCompte.forEach(nom);
  for (final piste in pistesRestaurant(
    texte: p.texte,
    url: p.url,
    parle: p.texteParle,
  )) {
    nom(piste);
  }
  if (citeUnAutre) duCompte.forEach(nom);

  final parle = p.texteParle ?? '';
  final adresse = lieuPrecis
      ? lieu.adresse
      : adresseDansTexte(texte) ?? adresseDansTexte(parle);

  final villes = <VilleIndice>[];
  final villesVues = <String>{};
  void ville(String? v, {required bool sure}) {
    final t = v?.trim();
    if (t == null || t.length < 2 || !villesVues.add(normaliserNom(t))) return;
    villes.add((nom: t, sure: sure));
  }

  ville(lieu?.ville, sure: true);
  if (adresse != null) ville(villeDeLAdresse(adresse), sure: true);
  if (compte != null) {
    for (final v in villesDuCompte(compte, p.nomCompte)) {
      ville(v, sure: false);
    }
  }
  for (final v in [...villesDansTexte(texte), ...villesDansTexte(parle)]) {
    ville(v, sure: false);
  }

  // « Situé à … 91200 Athis Mons » : la commune de l'adresse n'est pas
  // un nom.
  final communes = {
    for (final v in villes)
      if (v.sure) normaliserNom(v.nom),
  };
  noms.removeWhere((n) => communes.contains(normaliserNom(n)));

  // Le compte qui publie un TikTok, quand l'adresse est précise : seul un
  // restaurant qui s'y trouve peut alors être retenu (« Petit Veau »,
  // dans un centre commercial).
  final publieur = adresse != null && aUnNumeroDeRue(adresse)
      ? compteDuPublieur(p.url)
      : null;
  if (publieur != null && vus.add(normaliserNom(publieur))) noms.add(publieur);
  // Ceux-là et les noms du compte (Instagram), même après une longue
  // légende, restent, à leur place.
  final gardes = {
    for (final n in duCompte)
      if (noms.contains(n)) n,
    if (publieur != null && noms.contains(publieur)) publieur,
  };
  var places = nombreMaxPistes - gardes.length;
  final retenus = <String>[];
  for (final n in noms) {
    if (gardes.contains(n)) {
      retenus.add(n);
    } else if (places > 0) {
      retenus.add(n);
      places--;
    }
  }

  return IndicesPublication(
    noms: retenus,
    adresse: adresse,
    villes: villes.take(6).toList(),
    position: positionDansLien(p.url),
  );
}

/// Le lieu tagué d'une publication peut-il être un restaurant ? Il lui
/// faut un numéro de rue (« Carr de l'Europe, 1000 Bruxelles » est une
/// gare, « 1080 Molenbeek » un quartier), et pas un nom d'endroit public
/// (« Pont Gray-Couronne », « Gare du Midi », « Parc Josaphat »).
bool lieuTagueRestaurant(String nom, String? adresse) =>
    adresse != null &&
    aUnNumeroDeRue(adresse) &&
    !_endroitPublic.hasMatch(normaliserNom(nom)) &&
    !_quartier.hasMatch(normaliserNom(nom));

/// Un quartier, où qu'il soit dans le nom : « Gent City Center ».
final _quartier = RegExp(
  r'\b(?:city cent(?:er|re)|centre ville|centrum|downtown|old town|'
  r'centre commercial|shopping cent(?:er|re))\b',
);

final _endroitPublic = RegExp(
  r'^(?:pont|gare|station|metro|parc|place|square|eglise|cathedrale|'
  r'basilique|musee|quartier|porte|rond point|carrefour|plage|'
  r'centre commercial|shopping|universite|hopital|aeroport|bois|foret|'
  r'jardin|chateau|abbaye|marche|galerie|passage|boulevard|avenue|rue|'
  r'chaussee|quai|canal|lac|port|stade|cimetiere|campus)\b',
);

/// Un numéro de rue dans une adresse (« Pl. de la Chapelle 5, 1000… »),
/// pas seulement un code postal (« Carr de l'Europe, 1000 Bruxelles »).
bool aUnNumeroDeRue(String adresse) {
  final sansCodePostal = adresse.replaceAll(
    RegExp(r"\b\d{4,5}(?=\s+[A-Za-zÀ-ÿ])"),
    ' ',
  );
  return RegExp(r'(?<!\d)\d{1,4}[a-zA-Z]?(?!\d)').hasMatch(sansCodePostal);
}

/// Une adresse écrite dans une légende, avec son code postal
/// (« Ch.D’Haecht 45, 1210 », « 12 rue de la Paix, 75002 Paris ») ;
/// `null` : aucune. Sans code postal, trop de faux amis.
String? adresseDansTexte(String texte) {
  const ville = r"(?:\s+([A-ZÀ-Ý][\wÀ-ÿ'’\-]+(?:[ \-][A-ZÀ-Ý][\wÀ-ÿ'’\-]+)*))?";
  // Rue puis numéro (Belgique, Pays-Bas, Allemagne…).
  final rueNumero = RegExp(
    // « Rue de la montagne, 73 6000 Charleroi » : parfois une virgule
    // avant le numéro.
    r"([\wÀ-ÿ][\wÀ-ÿ'’.\- ]{1,40}?,?\s\d{1,4}[a-zA-Z]?)(?!\d)\s*,?\s*(?:-\s*)?"
    r'(\d{4,5})\b'
    '$ville',
  );
  // Numéro puis rue (France, Royaume-Uni…).
  final numeroRue = RegExp(
    r"\b(\d{1,4}(?:[a-zA-Z]\b|\s?(?:bis|ter))?,?\s+[\wÀ-ÿ][\wÀ-ÿ'’.\- ]{2,40}?)\s*,?\s*"
    r'(\d{5})\b'
    '$ville',
  );
  final lignes = texte.split('\n');
  for (final ligne in lignes) {
    for (final motif in [numeroRue, rueNumero]) {
      for (final m in motif.allMatches(ligne)) {
        var rue = m.group(1)!.trim();
        // Seulement si la rue en est une : « Ch.D’Haecht 45 », pas
        // « Nouveau restaurant 45 ».
        final mot = motDeRue.firstMatch(rue);
        if (mot == null) continue;
        // La rue commence à son mot (« … allé rue Neuve 12 » → « rue
        // Neuve 12 »), sauf numéro devant.
        if (!RegExp(r'^\d').hasMatch(rue)) {
          final debut = rue.lastIndexOf(RegExp(r'\s'), mot.start) + 1;
          rue = rue.substring(debut);
        }
        final cp = m.group(2)!;
        final v = m.group(3);
        return v == null ? '$rue, $cp' : '$rue, $cp $v';
      }
    }
  }
  // Sans code postal : après une épingle (« 📍 Place de la Duchesse de
  // Brabant 17 », « 📍47 Rue de Gand à Lille »), ou suivie de « à Liège »
  // (« Rue St-Remy 4-6 à Liège »).
  const numero = r"\d{1,4}(?:[a-zA-Z]|\s?(?:bis|ter|Bis|Ter))?(?:-\d{1,4})?";
  // Après le numéro : jusqu'à « à » (« 78 Bis rue de l’hôpital militaire
  // à Lille ») ; avant le numéro : le moins de mots possible.
  const rueApres =
      r"(?!(?:à|a|in)\s)[\wÀ-ÿ'’.\-]+(?:\s+(?!(?:à|a|in)\s)[\wÀ-ÿ'’.\-]+){0,6}";
  const rue = r"[\wÀ-ÿ'’.\-]+(?:\s+[\wÀ-ÿ'’.\-]+){0,6}?";
  final apresEpingle = RegExp(
    '(?:📍|📌)\uFE0F?\\s*((?:$numero,?\\s+$rueApres)|(?:$rue\\s+$numero))'
    r"(?:\s*(?:,|à|a)\s*([A-ZÀ-Ý][\wÀ-ÿ'’\-]+(?:[ \-][A-ZÀ-Ý][\wÀ-ÿ'’\-]+)?))?",
  );
  final suivieDUneVille = RegExp(
    '((?:$numero,?\\s+$rueApres)|(?:$rue\\s+$numero))'
    r"\s+(?:à|a|in)\s+([A-ZÀ-Ý][\wÀ-ÿ'’\-]+(?:[ \-][A-ZÀ-Ý][\wÀ-ÿ'’\-]+)?)",
  );
  for (final motif in [apresEpingle, suivieDUneVille]) {
    for (final ligne in lignes) {
      for (final m in motif.allMatches(ligne)) {
        var rue = m.group(1)!.trim();
        final mot = motDeRue.firstMatch(rue);
        if (mot == null) continue;
        if (!RegExp(r'^\d').hasMatch(rue)) {
          final debut = rue.lastIndexOf(RegExp(r'\s'), mot.start) + 1;
          rue = rue.substring(debut);
        }
        final v = m.group(2);
        return v == null ? rue : '$rue, $v';
      }
    }
  }
  return null;
}

/// Une adresse écrite en entier pour le géocodage : « Ch.D’Haecht 45,
/// 1210 » → « Chaussée d’Haecht 45, 1210 Bruxelles » (Mapbox ne lit pas
/// les abréviations et, sans commune, cherchait au Canada). [ville] : la
/// commune, si l'adresse n'en a pas.
String adresseEnEntier(String adresse, {String? ville}) {
  var a = adresse
      .replaceAllMapped(
        RegExp(r'\b(Ch|Chée|Chs)\.?\s*([dD])([’\x27])', caseSensitive: false),
        (m) => 'Chaussée d${m[3]}',
      )
      .replaceAllMapped(RegExp(r'\b(Ch|Chée|Chs)\.\s*'), (_) => 'Chaussée ')
      .replaceAllMapped(RegExp(r'\bAv\.\s*|\bAv\s+'), (_) => 'Avenue ')
      .replaceAllMapped(RegExp(r'\bBd\.?\s+|\bBd\.'), (_) => 'Boulevard ')
      .replaceAllMapped(RegExp(r'\bPl\.\s*'), (_) => 'Place ')
      .replaceAllMapped(RegExp(r'\bR\.\s*'), (_) => 'Rue ')
      .replaceAllMapped(RegExp(r'\bCrs?\.?\s+(?=[A-ZÀ-Ý])'), (_) => 'Cours ')
      .replaceAllMapped(
        RegExp(r'\bBxl\b', caseSensitive: false),
        (_) => 'Bruxelles',
      )
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (ville != null &&
      villeDeLAdresse(a) == null &&
      !normaliserNom(a).contains(normaliserNom(ville))) {
    a = a.contains(RegExp(r',\s*\d{4,5}\s*$')) ? '$a $ville' : '$a, $ville';
  }
  return a;
}

/// Le mot qui distingue une rue (« Chaussée d’Haecht 45 » → « haecht »,
/// « Place de la Chapelle 5 » → « chapelle ») : un endroit trouvé qui ne
/// le porte pas n'est pas cette adresse.
String? motDeLaRue(String adresse) {
  final mots = motsDeLaRue(adresse);
  if (mots.isEmpty) return null;
  mots.sort((a, b) => b.length.compareTo(a.length));
  return mots.first;
}

/// Les mots propres d'une rue (« 3 rue des Ramparts d’Ainay » →
/// « ramparts », « ainay ») : un endroit trouvé qui en porte un est la
/// bonne rue, même quand la légende en écorche un (« Remparts »).
List<String> motsDeLaRue(String adresse) =>
    normaliserNom(adresse.split(',').first)
        .split(RegExp(r'[^a-z]+'))
        .where((m) => m.length >= 3 && !_motsCourantsRue.contains(m))
        .toList();

const _motsCourantsRue = {
  'rue',
  'avenue',
  'chaussee',
  'boulevard',
  'place',
  'quai',
  'chemin',
  'allee',
  'impasse',
  'route',
  'cours',
  'passage',
  'galerie',
  'square',
  'des',
  'les',
  'aux',
  'del',
  'della',
  'the',
  'street',
  'road',
  'lane',
  'straat',
  'laan',
  'steenweg',
  'plein',
  'strasse',
  'platz',
  'bis',
  'ter',
};

/// La commune d'une adresse : ce qui suit son code postal
/// (« …, 1000 Bruxelles, Belgique » → « Bruxelles ») ; `null` : aucune.
String? villeDeLAdresse(String adresse) {
  final m = RegExp(r'\b\d{4,5}\s+([^,\d]+)').firstMatch(adresse);
  final v = m?.group(1)?.trim();
  return v == null || v.isEmpty ? null : v;
}

/// Des mots qu'une légende met après « in », « à », « de »… sans être
/// une ville.
const _jamaisUneVille = {
  'bio', 'menu', 'story', 'stories', 'dm', 'link', 'lien', 'description', //
  'commentaire', 'commentaires', 'comments', 'profil', 'profile', 'insta',
};

/// Les villes qu'une légende nomme : « à Bruxelles », « in Brussels »,
/// « centre de Bruxelles », « au cœur de Liège », « Brussels' oldest »,
/// « … | Brussels » (un titre de page), puis les mots-dièse (#bruxelles). À vérifier : ce ne sont que des
/// candidates.
List<String> villesDansTexte(String texte) {
  const nom = r"([A-ZÀ-Ý][\wÀ-ÿ'’\-]+(?:[ \-][A-ZÀ-Ý][\wÀ-ÿ'’\-]+)?)";
  final apres = RegExp(
    // « à » n'est pas une lettre pour \b : on regarde ce qui précède.
    // En minuscules ou en capitales (« SUR BRUXELLES », « IN ANTWERP »).
    r"(?:(?<![\wÀ-ÿ])[àÀ]|\b[Ii][Nn]|\b[Ss][Uu][Rr]|\bnear|\bcentre de|"
    r"\bcentre-ville de|\bau c(?:œ|oe)ur de|\bcentrum van|\bhartje|"
    // « d’Anvers », pas « D’Hooge » (un nom de famille, et un hameau
    // près d’Ypres).
    r"\b[Dd][Ee]|\bd['’]|"
    r"\bdowntown|📍[^,\n]*,)\s*"
    '$nom',
  );
  // « Wagon, Lille », « Le Bouillon Belge, restaurant, Waterloo » : un mot
  // à majuscule seul entre virgules (ou au bout de la ligne).
  final entreVirgules = RegExp(
    r"(?:^|,)\s*([A-ZÀ-Ý][\wÀ-ÿ'’\-]+(?:[ \-][A-ZÀ-Ý][\wÀ-ÿ'’\-]+)?)\s*(?=,|$|\s{2})",
    multiLine: true,
  );
  // « Brussels' Oldest Restaurant », « Paris's best ».
  final possessif = RegExp(r"\b([A-ZÀ-Ý][a-zà-ÿ]{3,})['’]s?\s");
  final villes = <String>[];
  void ajouter(String v) {
    final propre = v.replaceFirst(RegExp(r"['’]s?$"), '');
    // « BOOKING IN BIO », « lien en description » : jamais une ville.
    if (_jamaisUneVille.contains(normaliserNom(propre))) return;
    // « BRUXELLES » → « Bruxelles ».
    if (propre == propre.toUpperCase() && propre.length > 3) {
      final lisible = propre[0] + propre.substring(1).toLowerCase();
      if (!villes.contains(lisible)) villes.add(lisible);
      return;
    }
    // « … | TikTok » : la plateforme, pas une ville.
    if (PlateformePublication.values.any(
      (p) => normaliserNom(p.libelle) == normaliserNom(propre),
    )) {
      return;
    }
    if (!villes.contains(propre)) villes.add(propre);
  }

  // D'abord les plus sûres : un code postal et sa commune (« Route des
  // Goudes, 13008 Marseille »), un titre en capitales (« LYON | Un
  // nouveau restaurant… »).
  for (final m in RegExp(
    // Sur la même ligne : « 2024 ⏎ Cocina Flagey » n'en est pas un.
    r"\b\d{4,5}[ \t]+([A-ZÀ-Ý][\wÀ-ÿ'’\-]+"
    // « 7000 Mons Un jardin caché… » : la phrase suivante n'en est pas.
    r"(?:[ \-](?!(?:Un|Une|Le|La|Les|Des|Du|De|Et|Il|Elle|On|Je|Tu|Nous|"
    r"Vous|Ce|Cette|Avec|Pour|Dans|Sur|Au|Aux|En|Ici|Menu|Ouvert|"
    r"Horaires|Réservation)\b)[A-ZÀ-Ý][\wÀ-ÿ'’\-]+)?)",
  ).allMatches(texte)) {
    ajouter(m.group(1)!);
  }
  for (final m in RegExp(
    r"^\s*([A-ZÀ-Ý]{3,}(?:[ \-][A-ZÀ-Ý]{3,})?)\s*[|:–—]",
    multiLine: true,
  ).allMatches(texte)) {
    ajouter(m.group(1)!);
  }
  for (final m in apres.allMatches(texte)) {
    // « Rue de Gand », « Chaussée d’Anvers » : une rue, pas une ville.
    final avant = texte.substring(0, m.start).split(RegExp(r'\s+'));
    final proche = avant.sublist(avant.length > 4 ? avant.length - 4 : 0);
    final dansUneRue =
        RegExp(r"^[\s]*[Dd]").hasMatch(texte.substring(m.start)) &&
        motDeRue.hasMatch(proche.join(' '));
    if (dansUneRue) continue;
    // « la vraie Carbonara, comme à Rome » : une comparaison.
    if (RegExp(
      r'\b(?:comme|like|as)\s*$',
      caseSensitive: false,
    ).hasMatch(texte.substring(0, m.start))) {
      continue;
    }
    ajouter(m.group(1)!);
  }
  for (final m in entreVirgules.allMatches(texte)) {
    if (m.start > 0 || texte.contains(',', m.end)) ajouter(m.group(1)!);
  }
  for (final m in possessif.allMatches(texte)) {
    ajouter(m.group(1)!);
  }
  // Un titre de page : « Chez Léon 1893 | Brussels ».
  for (final m in RegExp(
    r"\s\|\s*([A-ZÀ-Ý][\wÀ-ÿ'’\-]+(?:[ \-][A-ZÀ-Ý][\wÀ-ÿ'’\-]+)?)\s*(?=$|\n|\|)",
    multiLine: true,
  ).allMatches(texte)) {
    ajouter(m.group(1)!);
  }
  // « chez @gratin.bxl », « @domenicabrussels » : la ville au bout du
  // compte cité.
  for (final m in RegExp(r'@([\w.]*\w)').allMatches(texte)) {
    villesDuCompte(m.group(1)!, null).forEach(ajouter);
  }
  for (final m in RegExp(r'#([A-Za-zÀ-ÿ]{4,})').allMatches(texte)) {
    final d = normaliserNom(m.group(1)!);
    // #foodtok, #brusselsfood, #fyp… : jamais une ville.
    if (_dieseGenerique.hasMatch(d)) continue;
    ajouter(m.group(1)!);
  }
  return villes;
}

final _dieseGenerique = RegExp(
  r'food|fyp|foryou|pourtoi|ptoi|tiktok|viral|resto|restaurant|brunch|'
  r'halal|burger|foodie|eat|spot|bonplan|bonneadresse|adresse|recette|'
  r'dessert|coffee|cafe|pizza|sushi|new|nouveau|inspo|tips|trend|guide|'
  r'visit|lover|review|menu|chef|cuisine|faitmaison|homemade|lunch|diner|'
  r'dinner|apero|cocktail|vegan|healthy|gifted|publicite|advertentie|'
  r'lekker|hotspot|explore|travel|^fy$|^pt$|^prt$|grill|tacos|kebab|'
  r'noodle|ramen|pates|pasta|asian|coreen|korean|italien|italian|'
  r'chinese|chinois|libanais|japonais|bonnesadresses|dump|belguim',
);

/// L'endroit d'un lien Google Maps : le lieu (`!3d…!4d…`), sinon le
/// centre de la carte (`@lat,lng`) ; `null` : aucun.
Coordonnees? positionDansLien(String url) {
  final lieu = RegExp(r'!3d(-?\d+\.\d+)!4d(-?\d+\.\d+)').firstMatch(url);
  final centre = RegExp(r'@(-?\d+\.\d+),(-?\d+\.\d+)').firstMatch(url);
  final m = lieu ?? centre;
  if (m == null) return null;
  final lat = double.parse(m.group(1)!);
  final lng = double.parse(m.group(2)!);
  if (lat.abs() > 90 || lng.abs() > 180) return null;
  return (latitude: lat, longitude: lng);
}

/// Un nom comparable : minuscules, sans accents ni ponctuation
/// (« L’ILLUSION » et « L'Illusion » → « l illusion »).
String normaliserNom(String nom) =>
    normaliserPourRecherche(nom).replaceAll(RegExp(r'[^a-z0-9]+'), ' ').trim();

enum Correspondance { aucune, partielle, forte }

/// Le nom d'un restaurant trouvé est-il celui de la publication ?
/// Forte : le même, ou l'un commence par l'autre (« Kabuki » et
/// « Kabuki Japanese Kitchen »), sans compter l'article (« L’ILLUSION »
/// et « Illusion ») ; partielle : l'un contient l'autre.
Correspondance correspondanceNom(String piste, String nom) {
  // « FRANY | Brunch & Coffee », « CHOUKRAN - Restaurant Marocain, Paris
  // 9 » : un annuaire écrit souvent le nom, puis ce qu'on y sert ; ou le
  // quartier, puis le nom (« Cocina Flagey - Squadra Cocina »).
  // L'ancien nom entre parenthèses aussi (« CHARLY'S (POPOTES) »).
  List<String> parties(String n) => [
    for (final p in n.split(RegExp(r'\s+[-–—|·]\s+|\s*[()]\s*')))
      if (p.trim().length >= 2) p.trim(),
  ];
  final (pp, np) = (parties(piste), parties(nom));
  if ((pp.length > 1 || np.length > 1) &&
      pp.any(
        (a) => np.any((b) => correspondanceNom(a, b) == Correspondance.forte),
      )) {
    return Correspondance.forte;
  }
  final a = _nomSansArticle(piste);
  final b = _nomSansArticle(nom);
  if (a.isEmpty || b.isEmpty) return Correspondance.aucune;
  if (a == b ||
      (a.length >= 3 && b.startsWith('$a ')) ||
      (b.length >= 3 && a.startsWith('$b '))) {
    return Correspondance.forte;
  }
  // Un compte et son nom, les mêmes lettres sans les espaces
  // (« lebistrotans » et « Le Bistrot Ans », « chezleon » et « Chez Léon »).
  String colle(String n) => n.replaceAll(' ', '');
  final ca = colle(normaliserNom(piste));
  final cb = colle(normaliserNom(nom));
  if (ca.length >= 5 && (ca == cb || ca == colle(b) || colle(a) == cb)) {
    return Correspondance.forte;
  }
  // « afole » et « A folé Saint Ouen », « petitveau athis » et « Petit
  // Veau » : les mêmes lettres sans les espaces, l'un au début de l'autre,
  // jusqu'à la fin d'un mot.
  bool debutColle(String court, String long) {
    final x = colle(normaliserNom(court));
    final mots = normaliserNom(long).split(' ');
    if (x.length < 5) return false;
    var colles = '';
    for (final mot in mots.take(mots.length - 1)) {
      colles += mot;
      if (colles == x) return true;
      if (colles.length >= x.length) return false;
    }
    return false;
  }

  if (debutColle(piste, nom) || debutColle(nom, piste)) {
    return Correspondance.forte;
  }
  if ((a.length >= 4 && ' $b '.contains(' $a ')) ||
      (b.length >= 4 && ' $a '.contains(' $b '))) {
    return Correspondance.partielle;
  }
  return Correspondance.aucune;
}

/// « L’ILLUSION » et « Illusion », « Le Comptoir » et « Comptoir » : un
/// nom comparé sans son article.
/// Sans article, ni « Restaurant » devant (« Restaurant UMAMI Lille »,
/// comme Google l'écrit souvent : le nom est « UMAMI »).
String _nomSansArticle(String nom) => normaliserNom(nom)
    .replaceFirst(RegExp(r'^(?:restaurant|resto)\s+(?=\S)'), '')
    .replaceFirst(
      RegExp(r'^(?:le|la|les|l|the|de|het|el|il|lo|los|las)\s+(?=\S)'),
      '',
    );

/// À quel point deux noms se ressemblent, de 0 à 1 (paires de lettres
/// en commun) : « Bouillon Brussel » ressemble plus à « Bouillon
/// Bruxelles » (0,75) qu'à « Bouillon » (0,64).
double ressemblanceNom(String a, String b) {
  List<String> paires(String n) => [
    for (var i = 0; i + 1 < n.length; i++) n.substring(i, i + 2),
  ];
  final pa = paires(_nomSansArticle(a));
  final pb = paires(_nomSansArticle(b));
  if (pa.isEmpty || pb.isEmpty) return a == b ? 1 : 0;
  final restantes = [...pb];
  var communes = 0;
  for (final p in pa) {
    if (restantes.remove(p)) communes++;
  }
  return 2 * communes / (pa.length + pb.length);
}

/// Assez ressemblant pour tomber dessus, même écrit autrement.
const ressemblanceSuffisante = 0.75;

double? _distance(LieuRestaurant lieu, Coordonnees? centre) {
  if (centre == null) return null;
  final (lat, lng) = (lieu.latitude, lieu.longitude);
  if (lat == null || lng == null) return null;
  return distanceEnMetres(centre.latitude, centre.longitude, lat, lng);
}

/// Les restaurants trouvés pour [piste], du plus probable au moins
/// probable : le nom d'abord, puis la distance à [centre].
List<LieuRestaurant> classerCandidats(
  String piste,
  List<LieuRestaurant> lieux,
  Coordonnees? centre,
) {
  final rangs = {
    for (final (i, l) in lieux.indexed)
      l.cle: (
        correspondance: correspondanceNom(piste, l.nom).index,
        distance: _distance(l, centre),
        i: i,
      ),
  };
  return [...lieux]..sort((x, y) {
    final rx = rangs[x.cle]!;
    final ry = rangs[y.cle]!;
    final parNom = ry.correspondance.compareTo(rx.correspondance);
    if (parNom != 0) return parNom;
    final (dx, dy) = (rx.distance, ry.distance);
    if (dx != null && dy != null) {
      final parDistance = dx.compareTo(dy);
      if (parDistance != 0) return parDistance;
    } else if (dx != null || dy != null) {
      return dx != null ? -1 : 1;
    }
    return rx.i.compareTo(ry.i);
  });
}

/// À moins de ça d'une adresse : c'est lui.
const rayonAdresse = 300.0;

/// Une ville : le seul de ce nom à moins de ça de son centre, c'est lui.
const rayonVille = 20000.0;

/// Une ville devinée dans le texte, sous un autre nom que le sien
/// (« Brussels »), n'est crue qu'à cette distance de soi.
const rayonRegion = 300000.0;

/// Le restaurant de la publication, quand il n'y a pas de doute : son nom
/// et [centre] concordent. Une adresse ([precis]) : de ce nom à moins de
/// [rayonAdresse]. Une ville : le seul de ce nom à moins de [rayonVille].
/// Un nom seul ne suffit jamais (il y a un Kabuki dans chaque ville).
LieuRestaurant? restaurantCertain(
  String piste,
  List<LieuRestaurant> candidats, {
  required Coordonnees? centre,
  required bool precis,
}) {
  if (centre == null) return null;
  final forts = [
    for (final l in candidats)
      if (correspondanceNom(piste, l.nom) == Correspondance.forte)
        if (_distance(l, centre) case final d?)
          if (d <= (precis ? rayonAdresse : rayonVille)) (lieu: l, d: d),
  ]..sort((a, b) => a.d.compareTo(b.d));
  if (forts.isEmpty) return null;
  if (precis) return forts.first.lieu;
  return forts.length == 1 ? forts.single.lieu : null;
}

/// Le plus probable, pour tomber directement dessus (on peut toujours se
/// reprendre) : celui sans doute possible ; sinon, parmi ceux de ce nom
/// (ou qui lui ressemblent beaucoup), le plus ressemblant, puis le plus
/// près de la ville, puis le premier de la recherche. Jamais un autre nom,
/// ni, quand l'adresse est connue, un restaurant qui n'y est pas : il
/// n'est pas encore dans Tabl.
LieuRestaurant? restaurantProbable(
  String piste,
  List<LieuRestaurant> candidats, {
  required Coordonnees? centre,
  required bool precis,
  Coordonnees? ici,
}) {
  final certain = restaurantCertain(
    piste,
    candidats,
    centre: centre,
    precis: precis,
  );
  if (certain != null || (precis && centre != null)) return certain;
  // Le nom de la publication, puis autre chose (« HUGGYS » et « HUGGYS
  // Liège », « HUGGYS Bruxelles 1 ») : une chaîne.
  final debut = _nomSansArticle(piste);
  bool chaine(String nom) {
    final n = _nomSansArticle(nom);
    return n == debut || n.startsWith('$debut ');
  }

  final possibles = [
    for (final (i, l) in candidats.indexed)
      if (ressemblanceNom(piste, l.nom) case final r
          when correspondanceNom(piste, l.nom) == Correspondance.forte ||
              r >= ressemblanceSuffisante)
        (
          lieu: l,
          i: i,
          r: r,
          chaine: chaine(l.nom),
          d: _distance(l, centre ?? ici),
        ),
  ];
  // Dans la ville, quand on la connaît.
  if (centre != null) {
    possibles.removeWhere((p) => p.d == null || p.d! > rayonVille);
  }
  if (possibles.isEmpty) return null;
  possibles.sort((a, b) {
    // Une chaîne : le plus près de la ville, sinon d'ici.
    if (a.chaine != b.chaine) return a.chaine ? -1 : 1;
    if (a.chaine && a.d != null && b.d != null) return a.d!.compareTo(b.d!);
    // Au centième près, deux noms se valent (deux « Kabuki »).
    final r = (b.r * 100).round().compareTo((a.r * 100).round());
    if (r != 0) return r;
    if (a.d != null && b.d != null) return a.d!.compareTo(b.d!);
    return a.i.compareTo(b.i);
  });
  return possibles.first.lieu;
}

/// Un nom que l'IA donne vient-il de la publication ? Un de ses mots
/// (hors « restaurant », la ville…) se lit dans la légende, ce qui est
/// dit, le compte ou le lieu tagué : « Panda Wok » quand la vidéo dit
/// « panda walk ». Sinon, elle l'a pris à côté de l'adresse (« Chicken
/// Spot » au 233 pour « La Braza » au 222, que Google n'a plus) : laissé.
/// Un nom sans mot à vérifier (« W ») passe.
bool nomTireDeLaPublication(
  String nom,
  PublicationPartagee publication, {
  String? ville,
}) {
  final texte = normaliserNom(
    [
      publication.texte,
      publication.texteParle,
      publication.compte,
      publication.nomCompte,
      publication.lieu?.nom,
      auteurTiktok(publication.url),
    ].whereType<String>().join(' '),
  );
  final colle = texte.replaceAll(' ', '');
  final mots = {...texte.split(' ')};
  final aIgnorer = {
    ..._motsCommunsDesNoms,
    ...normaliserNom(ville ?? '').split(' '),
  };
  final aVerifier = [
    for (final m in normaliserNom(nom).split(' '))
      if (m.length >= 3 && !aIgnorer.contains(m)) m,
  ];
  if (aVerifier.isEmpty) return true;
  return aVerifier.any(
    (m) => mots.contains(m) || (m.length >= 5 && colle.contains(m)),
  );
}

const _motsCommunsDesNoms = {
  'restaurant', 'resto', 'bar', 'cafe', 'brasserie', 'bistrot', 'snack', //
  'food', 'the', 'chez', 'les', 'des', 'and', 'grill', 'house',
};

/// Combien de noms le repérage cherche à la fois : le premier seul, puis
/// trois, puis le reste (au plus [nombreMaxPistes] en tout).
const taillesDesVagues = [1, 3, nombreMaxPistes];

/// Ce que le repérage a trouvé.
class RestaurantRepere {
  const RestaurantRepere({
    this.trouve,
    this.candidats = const [],
    this.recherche,
    this.centre,
    this.precis = false,
  });

  /// Le plus probable, enregistré d'office (on peut se reprendre) ;
  /// `null` : à choisir parmi [candidats].
  final LieuRestaurant? trouve;

  /// Du plus probable au moins probable.
  final List<LieuRestaurant> candidats;

  /// Le nom cherché (il reste dans le champ) ; `null` : rien à chercher.
  final String? recherche;

  /// Là où la publication situe le restaurant (son adresse, sa ville) :
  /// la recherche et la carte s'y placent ; `null` : on ne sait pas.
  final Coordonnees? centre;

  /// [centre] est une adresse, pas une ville.
  final bool precis;
}

Coordonnees _centreDe(ZoneCarte z) =>
    (latitude: (z.sud + z.nord) / 2, longitude: (z.ouest + z.est) / 2);

/// Une adresse ou une rue, pas une commune (moins de ~2 km de haut).
bool _estPrecise(ZoneCarte z) => z.nord - z.sud <= 0.02;

/// Une ville ou une commune : ni une rue (plus de ~3 km de haut), ni un
/// pays ou une province (moins de ~100 km).
bool _estUneVille(ZoneCarte z) =>
    z.nord - z.sud >= 0.03 && z.nord - z.sud <= 0.9;

/// Trouve le restaurant d'une publication partagée : on situe d'abord
/// (le lien Google Maps, l'adresse, sinon la ville), puis on cherche ses
/// noms possibles l'un après l'autre autour de là ; le premier qui donne
/// des restaurants décide. Quand rien n'est retenu, l'IA lit la
/// publication en dernier recours ([ia]). Rien n'est enregistré ici.
class ReperageRestaurant {
  ReperageRestaurant({required this.lieux, this.endroits, this.ia});

  final RechercheLieuService lieux;

  /// `null` : on ne situe que par un lien Google Maps.
  final RechercheEndroitService? endroits;

  /// `null` : sans IA, les règles seules.
  final IdentificationIA? ia;

  Future<RestaurantRepere> reperer(
    PublicationPartagee publication, {
    Coordonnees? ici,
  }) async {
    final indices = indicesPublication(publication);
    final (centre, precis, ville) = await _situer(indices, ici);
    if (indices.noms.isEmpty) {
      // Sans nom, mais une adresse précise (« 📍 Rue d’Ans 103 ») : ce qui
      // s'y trouve, au plus près d'abord, à choisir — rien d'office.
      final proches = precis && centre != null
          ? await lieux.lieuxProches(
              latitude: centre.latitude,
              longitude: centre.longitude,
              rayonM: rayonAdresse,
              limite: 20,
            )
          : const <LieuRestaurant>[];
      // Aucun nom pour les règles : l'IA lit peut-être mieux.
      final parIA = await _parIA(
        publication,
        indices,
        centre,
        precis,
        ici,
        proches,
      );
      if (parIA?.trouve != null) return parIA!;
      if (!precis || centre == null) {
        return parIA ?? RestaurantRepere(centre: centre, precis: precis);
      }
      return RestaurantRepere(
        candidats: classerCandidats('', proches, centre),
        centre: centre,
        precis: precis,
      );
    }
    final autour = centre ?? ici;
    // Les noms par vagues, le plus probable seul d'abord : chaque
    // recherche se paie (Google), et le premier nom est le bon neuf fois
    // sur dix. Ce qui est à l'adresse, seulement s'il n'a rien donné. Dans
    // une vague, tout ensemble : chaque aller-retour coûte du temps.
    final noms = indices.noms;
    final resultats = <List<LieuRestaurant>>[];
    var proches = const <LieuRestaurant>[];
    var prochesCharges = !precis || centre == null;
    Future<List<LieuRestaurant>> chargerProches() => lieux.lieuxProches(
      latitude: centre!.latitude,
      longitude: centre.longitude,
      rayonM: rayonAdresse,
      limite: 20,
    );
    // Le premier nom cherché qui tombe sur un restaurant, avec ce qu'on
    // sait déjà.
    RestaurantRepere? premierRetenu() {
      for (final (i, nom) in noms.take(resultats.length).indexed) {
        final r = _reperer(nom, resultats[i], proches, centre, precis, ici);
        if (r.trouve != null) return r;
      }
      return null;
    }

    for (final taille in taillesDesVagues) {
      if (resultats.length >= noms.length) break;
      final vague = noms.skip(resultats.length).take(taille).toList();
      final avecProches = !prochesCharges && resultats.isNotEmpty;
      final (autourDeLAdresse, trouves) = await (
        avecProches ? chargerProches() : Future.value(proches),
        [
          for (final nom in vague)
            lieux.rechercher(
              nom,
              latitude: autour?.latitude,
              longitude: autour?.longitude,
            ),
        ].wait,
      ).wait;
      proches = autourDeLAdresse;
      prochesCharges = prochesCharges || avecProches;
      resultats.addAll(trouves);
      if (premierRetenu() case final retenu?) return retenu;
    }
    if (!prochesCharges) {
      proches = await chargerProches();
      if (premierRetenu() case final retenu?) return retenu;
    }
    var reperes = [
      for (final (i, nom) in noms.indexed)
        _reperer(nom, resultats[i], proches, centre, precis, ici),
    ];
    // Rien de retenu : les deux premiers noms une seconde fois, avec la
    // ville. Google répond « Gangnam-gu, Séoul » à « Gangnam », même
    // autour de Mons, et le restaurant à « Gangnam Mons ».
    if (ville != null && reperes.every((r) => r.trouve == null)) {
      final avecVille = [
        for (final (i, nom) in indices.noms.take(2).indexed)
          if (!normaliserNom(nom).contains(normaliserNom(ville))) i,
      ];
      final encore = await [
        for (final i in avecVille)
          lieux.rechercher(
            '${indices.noms[i]} $ville',
            latitude: autour?.latitude,
            longitude: autour?.longitude,
          ),
      ].wait;
      for (final (k, i) in avecVille.indexed) {
        resultats[i] = [...resultats[i], ...encore[k]];
      }
      reperes = [
        for (final (i, nom) in indices.noms.indexed)
          _reperer(nom, resultats[i], proches, centre, precis, ici),
      ];
    }
    // Un nom retrouvé avec la ville : le premier.
    if (reperes.where((r) => r.trouve != null).firstOrNull case final r?) {
      return r;
    }
    // Toujours rien : l'IA en dernier recours.
    final parIA = await _parIA(
      publication,
      indices,
      centre,
      precis,
      ici,
      proches,
    );
    if (parIA?.trouve != null) return parIA!;
    // Rien de retenu à une adresse précise, et aucun nom qui tombe juste
    // (le compte qui publie ne compte pas : « empereur zi » n'est pas
    // « L'Empereur ») : ce qui s'y trouve, au plus près d'abord (« Panda
    // Wok », que la vidéo ne nomme pas).
    final compte = normaliserNom(compteDuPublieur(publication.url) ?? '');
    if (precis &&
        centre != null &&
        proches.isNotEmpty &&
        reperes.every(
          (r) =>
              r.trouve == null &&
              (normaliserNom(r.recherche!) == compte ||
                  !r.candidats.any(
                    (l) =>
                        correspondanceNom(r.recherche!, l.nom) ==
                        Correspondance.forte,
                  )),
        )) {
      return RestaurantRepere(
        candidats: classerCandidats('', proches, centre),
        recherche: indices.noms.first,
        centre: centre,
        precis: precis,
      );
    }
    // Le premier nom qui propose des restaurants, sinon ceux de l'IA.
    return reperes.firstWhere(
      (r) => r.candidats.isNotEmpty,
      orElse: () => parIA ?? reperes.last,
    );
  }

  /// L'IA en dernier recours : les noms qu'elle lit dans la publication
  /// (sauf ceux déjà cherchés), cherchés comme les autres, autour de là où
  /// la publication se passe, sinon de la ville qu'elle donne, sinon
  /// d'[ici]. Elle reçoit aussi [proches], ce qui est à l'adresse de la
  /// publication : elle y reconnaît un nom mal transcrit (« panda Walk »
  /// pour Panda Wok). `null` : pas d'IA, rien à lui faire lire, ou rien
  /// trouvé.
  Future<RestaurantRepere?> _parIA(
    PublicationPartagee publication,
    IndicesPublication indices,
    Coordonnees? centre,
    bool precis,
    Coordonnees? ici,
    List<LieuRestaurant> proches,
  ) async {
    final ia = this.ia;
    final aLire = [publication.texte, publication.texteParle];
    if (ia == null || aLire.every((t) => (t ?? '').trim().isEmpty)) {
      return null;
    }
    final lecture = await ia.identifier(
      publication,
      dejaEssayes: indices.noms,
      aProximite: [for (final l in proches.take(15)) l.nom],
    );
    if (lecture == null) return null;
    final ville = lecture.ville;
    final essayes = {for (final n in indices.noms) normaliserNom(n)};
    final noms = [
      for (final n in lecture.noms)
        if (!essayes.contains(normaliserNom(n)) &&
            nomTireDeLaPublication(n, publication, ville: ville))
          n,
    ];
    if (noms.isEmpty) return null;
    var (ou, ouPrecis) = (centre, precis);
    if (ou == null && ville != null) {
      (ou, _, _) = await _situer(
        IndicesPublication(villes: [(nom: ville, sure: true)]),
        ici,
      );
      ouPrecis = false;
    }
    final autour = ou ?? ici;
    Future<List<LieuRestaurant>> chercher(String texte) => lieux.rechercher(
      texte,
      latitude: autour?.latitude,
      longitude: autour?.longitude,
    );
    final reperes = <RestaurantRepere>[];
    // Le plus probable seul d'abord, comme les autres noms.
    for (final vague in [noms.take(1), noms.skip(1)]) {
      final liste = vague.toList();
      if (liste.isEmpty) break;
      final trouves = await [for (final n in liste) chercher(n)].wait;
      for (final (i, n) in liste.indexed) {
        final r = _reperer(n, trouves[i], proches, ou, ouPrecis, ici);
        if (r.trouve != null) return r;
        reperes.add(r);
      }
    }
    // Avec la ville (« Gangnam Mons »), pour le plus probable.
    if (ville != null &&
        !normaliserNom(noms.first).contains(normaliserNom(ville))) {
      final r = _reperer(
        noms.first,
        await chercher('${noms.first} $ville'),
        const [],
        ou,
        ouPrecis,
        ici,
      );
      if (r.trouve != null) return r;
      reperes.add(r);
    }
    return reperes.where((r) => r.candidats.isNotEmpty).firstOrNull;
  }

  /// Où chercher, si c'est une adresse précise, et la ville qui l'a
  /// donné (pour une seconde recherche, voir [reperer]).
  Future<(Coordonnees?, bool, String?)> _situer(
    IndicesPublication indices,
    Coordonnees? ici,
  ) async {
    if (indices.position case final position?) {
      return (position, true, null);
    }
    final service = endroits;
    if (service == null) return (null, false, null);
    Future<List<EndroitTrouve>> chercher(String texte) => service
        .chercher(texte, latitude: ici?.latitude, longitude: ici?.longitude)
        .catchError((Object _) => const <EndroitTrouve>[]);

    if (indices.adresse case final adresse?) {
      final premiere = indices.villes.firstOrNull;
      final essais = {
        adresseEnEntier(adresse, ville: premiere?.nom),
        // Une ville devinée (#matcha…) peut égarer : l'adresse seule aussi,
        // en même temps.
        if (premiere != null && !premiere.sure) adresseEnEntier(adresse),
      }.toList();
      final reponses = await [for (final e in essais) chercher(e)].wait;
      for (final (i, essai) in essais.indexed) {
        final mots = motsDeLaRue(essai);
        // Le premier qui porte un mot de la rue, et assez petit.
        for (final e in reponses[i].take(3)) {
          final trouve = normaliserNom(e.nom);
          final bonneRue = mots.isEmpty || mots.any(trouve.contains);
          if (bonneRue && _estPrecise(e.zone)) {
            return (_centreDe(e.zone), true, premiere?.nom);
          }
        }
      }
    }
    if (indices.villes.isEmpty) return (null, false, null);
    // Toutes ensemble : chaque aller-retour coûte.
    final reponses = await [
      for (final v in indices.villes) chercher(v.nom),
    ].wait;
    for (final (i, v) in indices.villes.indexed) {
      final endroit = reponses[i].firstOrNull;
      if (endroit == null || !_estUneVille(endroit.zone)) continue;
      // Devinée dans le texte (#food…) : seulement si c'est bien son nom,
      // ou si elle est près d'ici (« Brussels » répond « Bruxelles » ;
      // « Leon », de Chez Leon, répondrait León, en Espagne).
      final centre = _centreDe(endroit.zone);
      final memeNom =
          correspondanceNom(v.nom, endroit.nom) != Correspondance.aucune;
      final pres =
          ici != null &&
          distanceEnMetres(
                ici.latitude,
                ici.longitude,
                centre.latitude,
                centre.longitude,
              ) <=
              rayonRegion;
      if (v.sure || memeNom || pres) return (centre, false, v.nom);
    }
    return (null, false, null);
  }

  RestaurantRepere _reperer(
    String nom,
    List<LieuRestaurant> trouves,
    List<LieuRestaurant> proches,
    Coordonnees? centre,
    bool precis,
    Coordonnees? ici,
  ) {
    // Autour d'une adresse : ceux qui y sont, même écrits autrement.
    final cles = <String>{};
    final tous = [
      for (final l in [
        ...proches.where(
          (l) => correspondanceNom(nom, l.nom) != Correspondance.aucune,
        ),
        ...trouves,
      ])
        if (cles.add(l.cle)) l,
    ];
    final candidats = classerCandidats(nom, tous, centre ?? ici);
    return RestaurantRepere(
      trouve: restaurantProbable(
        nom,
        candidats,
        centre: centre,
        precis: precis,
        ici: ici,
      ),
      candidats: candidats,
      recherche: nom,
      centre: centre,
      precis: precis,
    );
  }
}
