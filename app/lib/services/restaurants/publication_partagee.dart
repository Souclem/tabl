/// Une publication partagée vers Tabl depuis une autre app (TikTok,
/// Instagram, YouTube…) : le restaurant entre dans « Enregistrement » avec
/// le lien d'où il vient (2026-12-07). Ce que chaque app envoie, c'est un
/// lien, parfois avec un peu de texte ; jamais la vidéo.
library;

import 'package:url_launcher/url_launcher.dart';

import '../../l10n/textes.dart';

import '../recherche_texte.dart';

/// D'où vient la publication. [valeur] : en base
/// (`restaurants_sauvegardes.source_plateforme`).
enum PlateformePublication {
  tiktok('tiktok'),
  instagram('instagram'),
  facebook('facebook'),
  youtube('youtube'),
  snapchat('snapchat'),
  googleMaps('google_maps'),
  pinterest('pinterest'),
  x('x'),
  threads('threads'),
  autre('autre');

  const PlateformePublication(this.valeur);
  String get libelle => switch (this) {
    tiktok => 'TikTok',
    instagram => 'Instagram',
    facebook => 'Facebook',
    youtube => 'YouTube',
    snapchat => 'Snapchat',
    googleMaps => 'Google Maps',
    pinterest => 'Pinterest',
    x => 'X',
    threads => 'Threads',
    autre => tr.leWeb,
  };

  final String valeur;

  static PlateformePublication depuisBase(String? valeur) =>
      values.where((p) => p.valeur == valeur).firstOrNull ?? autre;

  /// D'après le lien : son domaine (`vm.tiktok.com`, `youtu.be`…), et son
  /// chemin pour Google (`google.com/maps/…`).
  static PlateformePublication depuisLien(Uri lien) {
    final h = lien.host.toLowerCase();
    bool de(String domaine) => h == domaine || h.endsWith('.$domaine');
    if (de('tiktok.com')) return tiktok;
    if (de('instagram.com') || de('instagr.am')) return instagram;
    if (de('facebook.com') || de('fb.watch') || de('fb.com')) return facebook;
    if (de('youtube.com') || de('youtu.be')) return youtube;
    if (de('snapchat.com')) return snapchat;
    final chemin = lien.path.toLowerCase();
    if (de('maps.app.goo.gl') ||
        h.startsWith('maps.google.') ||
        (de('goo.gl') && chemin.startsWith('/maps')) ||
        (RegExp(r'^(www\.)?google\.[a-z.]+$').hasMatch(h) &&
            chemin.startsWith('/maps'))) {
      return googleMaps;
    }
    if (h.contains('pinterest.') || de('pin.it')) return pinterest;
    if (de('x.com') || de('twitter.com')) return x;
    if (de('threads.net') || de('threads.com')) return threads;
    return autre;
  }
}

/// Un lien de publication : 2 000 caractères au plus (la base en
/// accepte 2 048).
const longueurMaxLienPublication = 2000;

/// Le lieu tagué d'une publication (TikTok) : le restaurant lui-même,
/// quand il désigne un endroit précis.
class LieuTague {
  const LieuTague({required this.nom, this.adresse, this.ville});

  final String nom;

  /// « Pl. de la Chapelle 5, 1000 Bruxelles, Belgique ».
  final String? adresse;

  /// « Bruxelles ».
  final String? ville;
}

class PublicationPartagee {
  const PublicationPartagee({
    required this.url,
    required this.plateforme,
    this.texte,
    this.texteParle,
    this.lieu,
    this.compte,
    this.nomCompte,
  });

  /// Toujours un lien web (`https://`), jamais plus long que
  /// [longueurMaxLienPublication].
  final String url;
  final PlateformePublication plateforme;

  /// Le texte venu avec le lien (TikTok en joint parfois), ou la légende
  /// lue ensuite ; `null` : rien.
  final String? texte;

  /// Ce qui est dit dans la vidéo, quand la plateforme l'a transcrit
  /// elle-même (TikTok) ; `null` : rien. Lu en dernier : une légende dit
  /// mieux le nom qu'une voix transcrite.
  final String? texteParle;

  /// Le lieu tagué, lu avec la légende ; `null` : aucun.
  final LieuTague? lieu;

  /// Le compte qui publie, quand sa page le dit (Instagram :
  /// « grande_piazza »), et son nom affiché (« Grande Piazza ») ; `null` :
  /// inconnu. Un TikTok le porte dans son lien.
  final String? compte;
  final String? nomCompte;

  PublicationPartagee avec({
    String? url,
    String? texte,
    String? texteParle,
    LieuTague? lieu,
    String? compte,
    String? nomCompte,
  }) => PublicationPartagee(
    url: url ?? this.url,
    plateforme: url == null
        ? plateforme
        : PlateformePublication.depuisLien(Uri.parse(url)),
    texte: texte ?? this.texte,
    texteParle: texteParle ?? this.texteParle,
    lieu: lieu ?? this.lieu,
    compte: compte ?? this.compte,
    nomCompte: nomCompte ?? this.nomCompte,
  );
}

final _lienWeb = RegExp(r'''https?://[^\s<>"'«»]+''', caseSensitive: false);

/// Un lien écrit sans « https:// » (« lilleaddict.fr/adresse/pocha »).
final _lienNu = RegExp(
  // Pas un compte cité (« @Ozashi.be »).
  r"(?<![@\w.\-])[\w\-]+\.(?:fr|be|com|nl|eu|lu|net|org|co|io|shop)\b(?:/[^\s]*)?",
  caseSensitive: false,
);

/// Ce qu'une app a partagé (un lien, souvent avec du texte) : la
/// publication, ou `null` s'il n'y a aucun lien web utilisable dedans.
PublicationPartagee? lirePartage(String recu) {
  final trouve = _lienWeb.firstMatch(recu);
  if (trouve == null) return null;
  var lien = trouve.group(0)!;
  // La ponctuation collée au lien n'en fait pas partie.
  lien = lien.replaceFirst(RegExp(r'[).,;:!?\]]+$'), '');
  // Un lien http est demandé en https : la base n'en garde pas d'autre.
  lien = lien.replaceFirst(
    RegExp(r'^http://', caseSensitive: false),
    'https://',
  );
  final uri = Uri.tryParse(lien);
  if (uri == null || uri.host.isEmpty) return null;
  if (lien.length > longueurMaxLienPublication) return null;
  // Sans les lignes qui ne disent rien (« Instagram », le titre que
  // Safari envoie d'une page fermée).
  final reste = recu
      .replaceFirst(trouve.group(0)!, ' ')
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .split('\n')
      .where((l) => l.trim().isNotEmpty && !estTexteGenerique(l))
      .join('\n')
      .trim();
  return PublicationPartagee(
    url: lien,
    plateforme: PlateformePublication.depuisLien(uri),
    texte: reste.isEmpty ? null : reste,
  );
}

/// Ce qu'une plateforme montre à qui n'a pas de compte (« Connectez-vous
/// pour voir le contenu », « Instagram ») : rien sur le restaurant.
bool estTexteGenerique(String texte) {
  final t = texte.trim().toLowerCase();
  if (const {
    'instagram',
    'facebook',
    'tiktok',
    'youtube',
    'snapchat',
    'threads',
    'pinterest',
    'x',
  }.contains(t)) {
    return true;
  }
  return RegExp(
    r'connectez-vous|inscrivez-vous|accédez aux publications|'
    r'contenu introuvable|log in|log into|sign up|see posts, photos|'
    r'page isn.t available|cette page n.est pas disponible',
  ).hasMatch(t);
}

/// Le titre de la feuille : « Depuis TikTok ».
String titrePublicationPartagee(PlateformePublication p) =>
    p == PlateformePublication.autre
    ? tr.depuisUnePublication
    : tr.depuisLibelle(p.libelle);

/// Sur la fiche du restaurant : « Voir sur TikTok ».
String libelleVoirPublication(PlateformePublication p) =>
    p == PlateformePublication.autre
    ? tr.voirLaPublication
    : tr.voirSurLibelle(p.libelle);

/// Rouvre la publication dans son app (TikTok, Instagram… s'ouvrent
/// d'eux-mêmes sur leurs liens), sinon dans le navigateur. `false` : le
/// téléphone n'a rien pu ouvrir.
Future<bool> ouvrirPublication(PublicationPartagee publication) =>
    launchUrl(Uri.parse(publication.url), mode: LaunchMode.externalApplication);

/// Après l'enregistrement : la phrase de la capsule.
String messagePublicationEnregistree({required bool nouveau}) =>
    nouveau ? tr.ajouteAVosEnregistrements : tr.dejaDansVosEnregistrements;

/// Une recherche plus longue ne trouve rien de mieux.
const _longueurMaxPiste = 60;

/// Au plus autant de noms cherchés (ensemble) pour une publication.
const nombreMaxPistes = 8;

final _epingle = RegExp('(?:📍|📌)\uFE0F?\\s*([^\\n]+)');

/// Le nom collé devant une épingle : « Smala📍 », « daily bingsu📍 ».
final _avantEpingle = RegExp(
  r"([\wÀ-ÿ'’&](?:[\wÀ-ÿ'’&\- ]{0,40}?[\wÀ-ÿ'’&])?) ?(?::\s?)?(?:📍|📌)",
);

/// « chez Yamato », « chez l'Adresse », « check out Nightshop ».
/// La suite d'un nom à majuscules : « Casa da Pino », « Bistrot du
/// Port » ; un mot de liaison seulement devant un autre mot du nom
/// (« Casa dans le 8e » → « Casa », pas « Casa da »).
const _suiteDuNom =
    r"(?:\s+(?:(?:de|du|des|la|le|les|di|da|del)\s+)?[A-ZÀ-Ý0-9&][\wÀ-ÿ'’&\-]*)*";

final _chez = RegExp(
  r"\b([Cc]hez|[Cc]heck out)\s+@?((?:l['’]|[Ll]e |[Ll]a |[Ll]es )?[A-ZÀ-Ý0-9][\wÀ-ÿ'’&\-]*"
  '$_suiteDuNom)',
);

/// « … à Bruxelles », « … in Brussels », en fin de ligne.
final _villeEnFin = RegExp(
  // En minuscules ou en capitales (« SUSHI BAR HALAL SUR BRUXELLES »).
  r"\s+(?:[àÀ]|[aA]|[iI][nN]|[dD][eE]|[dD][uU]|[sS][uU][rR])\s+"
  r"[A-ZÀ-Ý][\wÀ-ÿ'’\-]+(?:[ \-][A-ZÀ-Ý][\wÀ-ÿ'’\-]+)?\W*$",
);

/// « le nouveau restaurant Zeyya », « Restaurant Kabuki dans… ».
final _restaurantNomme = RegExp(
  r"\b[Rr]estaurant\s+@?([A-ZÀ-Ý][\wÀ-ÿ'’&\-]*(?:\s+[A-ZÀ-Ý0-9&][\wÀ-ÿ'’&\-]*)*)",
);

/// « Restaurant: City barbecue, 3 rue… » : jusqu'à la virgule.
final _restaurantDeuxPoints = RegExp(
  r"\b(?:[Rr]estaurant|[Rr]esto|[Aa]dresse|[Ss]pot)\s*:\s*([A-ZÀ-Ý0-9][^,\n.!?:#@]{1,39})",
);

/// « On a testé Umami », « Viens découvrir PâtesTime », « tried Nightshop ».
final _visite = RegExp(
  r"\b(?:test[ée]e?s?|tester|d[ée]couv(?:ert|erte|rir|rez|re)|essay[ée]|"
  r"go[uû]t[ée]|visit[ée]|tried|visited|discovered|parle de|parlons de|"
  r"pr[ée]sent(?:e|ez|ons))\s+"
  r"(?:le |la |les |l['’]|chez )?"
  r"([A-ZÀ-Ý][\wÀ-ÿ'’&\-]*"
  '$_suiteDuNom)',
);

/// Ce qui annonce un nom, à voix haute : « on t'emmène chez », « ça
/// s'appelle », « direction », « on a testé ».
final _annonceDuNom = RegExp(
  r"\b(?:chez|s['’]appel(?:le|lent)|appel[ée]e?s?|direction|bienvenue(?:\s+chez)?|"
  r"test[ée]e?s?|d[ée]couv(?:ert|rir)|go[uû]t[ée]|"
  r"s['’]agit\s+d(?:e|u|es|['’])|visit|try|tried)\s+",
  caseSensitive: false,
);

/// Après « chez » : quelqu'un, pas un restaurant (« chez tes potes »).
const _chezQuelquUn = {
  'moi', 'toi', 'lui', 'elle', 'elles', 'nous', 'vous', 'eux', 'soi', //
  'mes', 'tes', 'ses', 'nos', 'vos', 'leurs', 'ma', 'ta', 'sa', 'mon', //
  'ton', 'son', 'leur', 'des', 'quelquun', 'notre', 'votre', //
  // « découvrir l’un des plus beaux bars », « goûté plein de choses ».
  'lun', 'lune', 'ce', 'cette', 'plein', 'tout', 'tous', 'toute', //
  'toutes', 'quelques', 'plusieurs', 'beaucoup', 'ca',
};

/// Là où la phrase reprend après un nom dit (en plus de [_motsQuiSuivent]) ;
/// en tête, ce n'est pas un nom (« testé ces gnocchis », « goûté qu'un
/// échantillon », « découvert non… »).
const _finDuNomDit = {
  'ces', 'cet', 'celle', 'celles', 'celui', 'ceux', 'cela', 'quun', 'quune',
  'non', 'oui',
  'rue', 'avenue', 'boulevard', 'place', 'chaussee', 'quai', 'depuis', //
  'ouvert', 'ouverte', 'juste', 'tout', 'toute', 'maintenant', 'aujourdhui',
  'ici', 'comme', 'parce', 'pas', 'ne', 'je', 'j', 'tu', 'te', 't', 'me', //
  'ont', 'etait', 'cetait', 'va', 'vont', 'fait', 'font', 'ca', 'mais', //
  'donc', 'car', 'puis', 'alors', 'mon', 'ton', 'son', 'ma', 'ta', 'sa', //
  'mes', 'tes', 'ses', 'nos', 'vos', 'which', 'that', 'where', 'it', 'was',
};

/// Ce qu'est l'endroit, avant son nom : « le restaurant le thème ».
const _genreDuLieu = {
  'restaurant', 'resto', 'bar', 'cafe', 'brasserie', 'bistrot', 'buffet', //
  'snack', 'friterie', 'restaurants',
};

/// Un article : au milieu d'un nom dit, la phrase reprend (« on a testé
/// Kumo le nouveau resto » → « Kumo ») ; en tête, il en fait partie (« la
/// table rustique »).
const _articles = {'le', 'la', 'les', 'l', 'un', 'une', 'des'};

/// Les noms qu'une vidéo dit après ce qui les annonce ([_annonceDuNom]) :
/// « on t'emmène chez umami », « ça s'appelle brut », « direction la
/// table rustique à XL » → Umami, Brut, La Table Rustique. Une voix
/// transcrite n'a pas de majuscules sûres : on prend les mots qui
/// suivent, jusqu'à ce que la phrase reprenne (« à », « dans », une
/// virgule), quatre au plus.
List<String> nomsDitsAVoixHaute(String parle) {
  final noms = <String>[];
  for (final m in _annonceDuNom.allMatches(parle)) {
    final suite = parle
        .substring(m.end)
        .split(RegExp(r'[,.!?;:…\n«»"()]'))
        .first;
    final mots = <String>[];
    for (final mot in suite.trim().split(RegExp(r'\s+'))) {
      final cle = _cle(mot);
      if (cle.isEmpty ||
          RegExp(r'^\d').hasMatch(mot) ||
          _finDuNomDit.contains(cle) ||
          (_motsQuiSuivent.contains(cle) && mots.isNotEmpty) ||
          (_articles.contains(cle) && mots.isNotEmpty)) {
        break;
      }
      // « chez au Chicago brunch » : le « au » de trop tombe ;
      // « découvrir le restaurant le thème » : le genre aussi.
      if (mots.isEmpty && const {'a', 'au', 'aux'}.contains(cle)) continue;
      if (_genreDuLieu.contains(cle) &&
          (mots.isEmpty ||
              (mots.length == 1 && _articles.contains(_cle(mots.single))))) {
        mots.clear();
        continue;
      }
      mots.add(mot);
      if (mots.length == 4) break;
    }
    if (mots.isEmpty || _chezQuelquUn.contains(_cle(mots.first))) continue;
    noms.add(
      [
        for (var i = 0; i < mots.length; i++)
          i > 0 &&
                  const {
                    'de',
                    'du',
                    'des',
                    'di',
                    'da',
                    'del',
                  }.contains(_cle(mots[i]))
              ? mots[i]
              : mots[i][0].toUpperCase() + mots[i].substring(1),
      ].join(' '),
    );
  }
  return noms;
}

/// « Bonne adresse brunch à Liège : Delissif 🥞 » : le nom après « : ».
final _apresDeuxPoints = RegExp(
  r"\s:\s*([A-ZÀ-Ý][\wÀ-ÿ'’&\-]*(?:\s+[\wÀ-ÿ'’&\-]+){0,3})\s*(?=$|[\n,.!?#]|[^\wÀ-ÿ'’&\-\s])",
);

/// Un nom en capitales (« L’ILLUSION ») : souvent l'enseigne.
final _capitales = RegExp(
  r"(?<![#\wÀ-ÿ])(?:[A-Z]['’])?[A-ZÀ-Ý]{4,}(?:\s+(?:&\s+)?[A-ZÀ-Ý]{2,})*(?![\wÀ-ÿ])",
);

/// Un nom à majuscule intérieure (« PâtesTime », « MyKoffee »).
final _majusculeInterieure = RegExp(
  r"(?<![#@\wÀ-ÿ])[A-ZÀ-Ý]?[a-zà-ÿ]+[A-ZÀ-Ý][a-zà-ÿ]+[\wÀ-ÿ]*",
);

/// Plusieurs mots à majuscule (« Le Bistrot Mentin »).
final _motsMajuscules = RegExp(
  r"(?<![#@\wÀ-ÿ])[A-ZÀ-Ý][\wÀ-ÿ'’\-]+(?:\s+(?:de|du|des|la|le|les|di|da|del|et|&)?\s*[A-ZÀ-Ý][\wÀ-ÿ'’\-]+)+",
);

final _mention = RegExp(r'(?:^|[^\w@])@([A-Za-z0-9._]{3,30})');

/// Un nom affiché après « @ », avec ses espaces (« @Au palais du grill »,
/// « @Mr Naan liège qu’on… ») : jusqu'à deux espaces, une ponctuation, un
/// émoji ou un mot qui ouvre la suite de la phrase.
final _mentionLongue = RegExp(
  r"(?:^|[^\w@])@([\wÀ-ÿ][\wÀ-ÿ'’&.\-]*(?: [\wÀ-ÿ'’&\-]+){1,4})",
);
const _motsQuiSuivent = {
  'qu',
  'quon',
  'qui',
  'que',
  'est',
  'sont',
  'a',
  'au',
  'aux',
  'dans',
  'pour',
  'avec',
  'et',
  'ou',
  'sur',
  'en',
  'c',
  'cest',
  'ce',
  'cette',
  'il',
  'elle',
  'on',
  'nous',
  'vous',
  'the',
  'is',
  'are',
  'at',
  'in',
  'with',
  'for',
  'and',
  'to',
  'situe',
  'situes',
  'vient',
  'propose',
};
final _diese = RegExp(r'#[\wÀ-ÿ]+');
final _emoji = RegExp(
  r'[\u{1F000}-\u{1FAFF}\u{2600}-\u{27BF}\u{2B00}-\u{2BFF}\u{FE0F}\u{200D}\u{203C}\u{2049}\u{25A0}-\u{25FF}]',
  unicode: true,
);

/// Le début d'une rue, en tête d'une piste.
final _debutDeRue = RegExp(
  r"^(?:rue|avenue|av\.?|chauss[ée]e|boulevard|bd|place|quai|route|chemin|"
  r"all[ée]e|impasse|square|rempart|parvis)\b",
  caseSensitive: false,
);

/// Les mots d'une adresse qui disent une rue, dans les langues qu'on
/// croise le plus (« Ch.D’Haecht », « rue », « straat »…).
final motDeRue = RegExp(
  // Les abréviations (« Pl. », « Ch. ») : leur point n'est pas une fin de
  // mot pour \b.
  r"\b(?:r|av|ch|chée|pl|bd|st|rd|rte|cr|crs)\.|"
  r"\b(?:rue|avenue|av|chauss[ée]e|boulevard|bd|blvd|place|"
  r"quai|chemin|all[ée]e|impasse|route|rte|cours|passage|galerie|square|"
  r"rempart|parvis|march[ée]|via|viale|piazza|calle|plaza|rua|"
  r"street|road|rd|lane|cr|crs)\b|"
  r"(?:straat|laan|plein|plaats|steenweg|weg|markt|kaai|dreef|lei|gracht|vest|"
  r"stra(?:ss|ß)e|platz|gasse|ring|baan)\b",
  caseSensitive: false,
);

/// Une adresse plutôt qu'un nom : « 78 Bis rue de… », « Rue des
/// colonies 8 », « Place de la Duchesse de Brabant 17 ».
bool estAdresse(String texte) {
  final t = texte.trim();
  if (!motDeRue.hasMatch(t)) return false;
  return RegExp(r'^\d{1,4}\b').hasMatch(t) ||
      RegExp(
        r'\s\d{1,4}(?:[a-zA-Z]|\s?(?:bis|ter))?(?:-\d{1,4})?\b',
      ).hasMatch(t);
}

/// Des mots qui ouvrent une phrase, pas une enseigne (« 📍 À sa tête, la
/// cheffe… »).
const _debutsDePhrase = {
  'a',
  'et',
  'il',
  'elle',
  'on',
  'c',
  'cest',
  'ici',
  'pour',
  'avec',
  'dans',
  'ce',
  'cette',
  'nous',
  'vous',
  'je',
  'j',
  'tu',
  'proche',
  'situe',
  'ouvert',
  'horaires',
  'adresse',
  'we',
  'i',
  'you',
  'they',
  'it',
  'my',
  'our',
  'so',
  'un',
  'une',
  'votre',
  'vos',
  'notre',
  'nos',
};

/// Des mots qui ne finissent jamais une enseigne (« … Trop bon »).
const _motsDeRemplissage = {
  'trop',
  'ultra',
  'vraiment',
  'tres',
  'hier',
  'merci',
  'super',
  'top',
  'enfin',
  'aujourdhui',
  'today',
  'bon',
  'bonne',
  'good',
  'nice',
};

/// Des mots qui ne font pas une enseigne à eux seuls.
const _motsGeneriques = {
  'food',
  'foodie',
  'good',
  'new',
  'nouveau',
  'nouvelle',
  'adresse',
  'adresses',
  'halal',
  'brunch',
  'burger',
  'burgers',
  'sushi',
  'restaurant',
  'resto',
  'bar',
  'cafe',
  'coffee',
  'menu',
  'top',
  'best',
  'vous',
  'nous',
  'fyp',
  'tiktok',
  'instagram',
  'ovni',
  'super',
  'nice',
  'spot',
  'hotspot',
  'bonne',
  'bon',
  'plan',
  'ouverture',
  'officiel',
  'officielle',
  'pizza',
  'tacos',
  'kebab',
  'snack',
  'dessert',
  'desserts',
  'lunch',
  'diner',
  'dinner',
  'pause',
  'gourmande',
  'gourmand',
  'et',
  'de',
  'du',
  'des',
  'la',
  'le',
  'les',
  'a',
  'au',
  'in',
  'the',
  'on',
  'pour',
  'tu',
  'viens',
  'enfin',
  'aujourdhui',
  'horaires',
  'prix',
  'avis',
  'ici',
  'voici',
  'today',
  'sur',
  'metro',
  'merci',
  'hier',
  'ultra',
  'vraiment',
  'tres',
  'trop',
  'meilleur',
  'meilleure',
  'meilleurs',
  'coreen',
  'coreenne',
  'japonais',
  'japonaise',
  'chinois',
  'chinoise',
  'italien',
  'italienne',
  'libanais',
  'libanaise',
  'marocain',
  'marocaine',
  'thai',
  'vietnamien',
  'vietnamienne',
  'indien',
  'indienne',
  'mexicain',
  'mexicaine',
  'grec',
  'grecque',
  'turc',
  'turque',
  'africain',
  'africaine',
  'asiatique',
  'korean',
  'japanese',
  'chinese',
  'italian',
  'vegan',
  'vegetarien',
  'vegetarienne',
  'buffet',
  'volonte',
  'bonneadresse',
  'bonnesadresses',
  'bonplan',
  'bonsplans',
  'restoparis',
  'foodtok',
  'instagramable',
  'beau',
  'belle',
  'magnifique',
  'incroyable',
  'un',
  'une',
  'lundi',
  'mardi',
  'mercredi',
  'jeudi',
  'vendredi',
  'samedi',
  'dimanche',
  'janvier',
  'fevrier',
  'avril',
  'mai',
  'juin',
  'juillet',
  'aout',
  'septembre',
  'octobre',
  'novembre',
  'decembre',
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday',
  'every',
  'from',
  'booking',
  'gluten',
  'free',
  'options',
  'mesdames',
  'messieurs',
  'reservation',
  'reservations',
  'ouvert',
  'ouverte',
  'open',
  'aperitivo',
  'apero',
};

/// Des villes et pays qu'on croise souvent dans les publications : jamais
/// le nom d'un restaurant à eux seuls, et retirés au bout d'un compte
/// (« pozbrussels » → « poz »).
const _villesCourantes = {
  'bruxelles',
  'brussels',
  'brussel',
  'bxl',
  'liege',
  'luik',
  'lille',
  'paris',
  'anvers',
  'antwerpen',
  'antwerp',
  'gand',
  'gent',
  'ghent',
  'namur',
  'charleroi',
  'mons',
  'louvain',
  'leuven',
  'bruges',
  'brugge',
  'ostende',
  'oostende',
  'wavre',
  'waterloo',
  'ixelles',
  'uccle',
  'schaerbeek',
  'etterbeek',
  'lyon',
  'marseille',
  'bordeaux',
  'toulouse',
  'nantes',
  'strasbourg',
  'amsterdam',
  'rotterdam',
  'london',
  'londres',
  'maastricht',
  'luxembourg',
  'belgique',
  'belgium',
  'belgie',
  'france',
  'mechelen',
  'malines',
  'hasselt',
  'kortrijk',
  'courtrai',
  'aalst',
  'alost',
  'tournai',
  'verviers',
  'arlon',
  'genk',
  'nivelles',
  'seraing',
  'valenciennes',
  'roubaix',
  'tourcoing',
  'montpellier',
  'rennes',
  'reims',
  'grenoble',
  'dijon',
  'metz',
  'nancy',
  'rouen',
  'arras',
  'amiens',
  'douai',
  'dunkerque',
};

String _cle(String texte) =>
    normaliserPourRecherche(texte).replaceAll(RegExp(r'[^a-z0-9]'), '');

bool _generique(String texte) {
  final mots = normaliserPourRecherche(
    texte.replaceAll(RegExp("['’]"), ''),
  ).split(RegExp(r'[^a-z0-9]+')).where((m) => m.isNotEmpty).toList();
  return mots.isEmpty ||
      mots.every(
        (m) =>
            _motsGeneriques.contains(m) ||
            _villesCourantes.contains(m) ||
            RegExp(r'^\d+$').hasMatch(m),
      );
}

/// Le compte d'un créateur qui parle des restaurants des autres
/// (« onlyfoodlyon », « yum.liege », « brusselshalalfood »), pas celui
/// d'un restaurant : jamais une piste, jamais un lieu.
bool estCompteCreateur(String compte) => RegExp(
  r'food|eat|guide|addict|adresse|yum|miam|spot|table|travel|cuisine|'
  r'gourmet|gourmand|discover|bonne|blog|^by|vlog|review|critique|'
  r'tasty|resto|bxl|tiktok|insta|sudinfo|news|media|info',
).hasMatch(_cle(compte));

/// Les noms d'un compte qui publie (Instagram), sauf celui d'un créateur :
/// son nom affiché, sans ce qui suit (« HUGGYS - Burgers cuisinés » →
/// « HUGGYS ») ni la ville au bout (« Ciao.Brussels » → « Ciao »), puis
/// son pseudo lisible (« bleubrussels » → « bleu »).
List<String> pistesDuCompte(String compte, String? nomAffiche) {
  if (estCompteCreateur(compte)) return const [];
  final pistes = <String>[];
  void ajouter(String n) {
    final t = n.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (t.length < 2 ||
        !RegExp(r'[A-Za-zÀ-ÿ]').hasMatch(t) ||
        _generique(t) ||
        pistes.any((p) => _cle(p) == _cle(t))) {
      return;
    }
    pistes.add(t);
  }

  if (nomAffiche != null) {
    var premier = nomAffiche
        .split(RegExp(r'\s+[-–—|•·:]\s+|\s*[|•·]\s*'))
        .first
        // Les émojis, ®…
        .replaceAll(RegExp(r"[^\wÀ-ÿ&'’.\- ]"), ' ')
        .trim();
    // « TheMerode » → « The Merode ».
    if (RegExp(r'^[A-Z][a-z]{2,}(?:[A-Z][a-z]{2,})+$').hasMatch(premier)) {
      premier = premier.replaceAllMapped(
        RegExp(r'(?<=[a-z])(?=[A-Z])'),
        (_) => ' ',
      );
    }
    ajouter(_sansVilleAuBout(premier));
  }
  ajouter(_lisible(_sansVilleAuBout(compte)));
  return pistes;
}

/// Les villes que dit un compte (Instagram, TikTok) : au bout de son
/// pseudo (« danieli.liege », « perbaccogent ») ou dans son nom affiché
/// (« ARNO ristorante Ghent ») ; « bxl » → « Bruxelles ». Jamais un pays.
List<String> villesDuCompte(String compte, String? nomAffiche) {
  const pays = {'belgique', 'belgium', 'belgie', 'france'};
  String lisible(String v) =>
      v == 'bxl' ? 'Bruxelles' : v[0].toUpperCase() + v.substring(1);
  final villes = <String>[];
  void ajouter(String v) {
    if (!pays.contains(v) && !villes.contains(lisible(v))) {
      villes.add(lisible(v));
    }
  }

  if (villeAuBoutDuCompte(compte) case final v?) ajouter(_cle(v));
  // Collée au bout, après un nom d'au moins quatre lettres : « otiumgent »,
  // pas « sergent ».
  final cle = _cle(compte);
  for (final v in _villesCourantes) {
    if (cle.length >= v.length + 4 && cle.endsWith(v)) ajouter(v);
  }
  for (final mot in (nomAffiche ?? '').split(RegExp(r"[^\wÀ-ÿ]+"))) {
    if (_villesCourantes.contains(_cle(mot))) ajouter(_cle(mot));
  }
  return villes;
}

/// La ville au bout d'un compte, après un point ou un tiret bas :
/// « gratin.bxl » → « Bruxelles », « chez_leon_paris » → « Paris » ;
/// `null` sinon (un pays n'est pas une ville).
String? villeAuBoutDuCompte(String compte) {
  final morceaux = compte
      .split(RegExp(r'[._]+'))
      .where((m) => m.isNotEmpty)
      .toList();
  if (morceaux.length < 2) return null;
  final v = _cle(morceaux.last);
  if (!_villesCourantes.contains(v) ||
      const {'belgique', 'belgium', 'belgie', 'france'}.contains(v)) {
    return null;
  }
  return v == 'bxl' ? 'Bruxelles' : v[0].toUpperCase() + v.substring(1);
}

/// « pozbrussels » → « poz », « Mr Naan liège » → « Mr Naan »,
/// « Ozashi.be » → « Ozashi » : sans la ville ni le domaine au bout.
String _sansVilleAuBout(String nom) {
  var n = nom
      .trim()
      // « restaurant.elpuerto », « restaurantcosmos » : le genre devant
      // n'est pas le nom.
      .replaceFirst(
        RegExp(
          r'^(?:restaurant|resto)(?:[._]+|(?=[a-z]{4}))',
          caseSensitive: false,
        ),
        '',
      )
      .replaceFirst(
        RegExp(
          r'(?:[._ ](?:be|fr|nl|lu|com|eu|officiel|official|resto|restau|'
          r'restaurant|food)|(?<=[a-z]{4})(?:restaurant|resto))$',
          caseSensitive: false,
        ),
        '',
      );
  final mots = n.split(RegExp(r'\s+'));
  if (mots.length > 1 && _villesCourantes.contains(_cle(mots.last))) {
    return mots.sublist(0, mots.length - 1).join(' ');
  }
  final cle = _cle(n);
  for (final v in _villesCourantes) {
    if (cle.length > v.length + 2 && cle.endsWith(v)) {
      // Autant de lettres qu'il en reste, dans l'écriture d'origine.
      var lettres = 0;
      for (var i = 0; i < n.length; i++) {
        if (RegExp(r'[A-Za-zÀ-ÿ0-9]').hasMatch(n[i])) lettres++;
        if (lettres == cle.length - v.length) {
          return n.substring(0, i + 1).replaceFirst(RegExp(r'[._\- ]+$'), '');
        }
      }
    }
  }
  return n;
}

/// Ce qu'on cherche pour retrouver le restaurant d'une publication, du
/// plus sûr au moins sûr : le lieu d'un lien Google Maps ; ce qui suit
/// (ou précède) une épingle 📍, sauf une adresse ; « chez Yamato » ; « le
/// restaurant Zeyya », « Restaurant: City barbecue » ; « on a testé
/// Umami » ; « … : Delissif » ; des mots que reprend un mot-dièse
/// (« MyKoffee » et #MyKoffee) ; le compte TikTok du restaurant lui-même
/// (#jefeburger, ou « notre restaurant ») ; les comptes mentionnés
/// (« @Mr Naan liège » → « Mr Naan ») ; un nom à majuscule intérieure ;
/// en capitales ; plusieurs mots à majuscule ; les morceaux de la
/// première ligne. Ce que dit la vidéo ([parle], transcrit par la
/// plateforme) vient après toute la légende : seulement les noms qu'elle
/// annonce ([nomsDitsAVoixHaute]). Sans IA :
/// quand le nom n'est que montré, rien ne le trouve, et la feuille laisse
/// chercher à la main.
List<String> pistesRestaurant({String? texte, String? url, String? parle}) {
  final t = texte ?? '';
  final uri = url == null ? null : Uri.tryParse(url);
  final plateforme = uri == null ? null : PlateformePublication.depuisLien(uri);
  final dieses = {
    for (final m in _diese.allMatches(t))
      if (_cle(m.group(0)!) case final c
          when c.length >= 4 && !_generique(c) && !_villesCourantes.contains(c))
        c,
  };
  // L'auteur d'un TikTok : un créateur (« onlyfoodlyon », « yum.liege »)
  // n'est jamais une piste (« Instagram : OnlyFoodLyon ») ; le compte du
  // restaurant lui-même en est une quand il se cite en mot-dièse
  // (#jefeburger) et parle de « notre » restaurant.
  final auteur = _auteurTiktok(uri);
  final auteurCourt = auteur == null ? null : _sansVilleAuBout(auteur);
  // « … notre nouveau resto à Paris » : le restaurant parle de lui-même,
  // même sous un nom de créateur (« afole_food »).
  final notreRestaurant = RegExp(
    r"\b(?:notre|nos)\s+(?:(?:nouveau|nouvelle|nouveaux|petit|petite)\s+)?"
    r"(?:resto|restaurant|établissement|etablissement|enseigne)s?\b",
    caseSensitive: false,
  ).hasMatch(t);
  final createur =
      auteur != null && estCompteCreateur(auteur) && !notreRestaurant;
  final compteDuRestaurant =
      auteur != null &&
      !createur &&
      (notreRestaurant ||
          ((dieses.contains(_cle(auteur)) ||
                  dieses.contains(_cle(auteurCourt!))) &&
              RegExp(
                r"\b(?:notre|nos)\b|\bchez nous\b",
                caseSensitive: false,
              ).hasMatch(t)));

  final pistes = <String>[];
  void ajouter(String? brut) {
    if (brut == null) return;
    var p = brut
        .replaceAll(_diese, ' ')
        .replaceAll(_emoji, ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    p = p.replaceFirst(RegExp(r'^[\s:\-–—|•,.]+'), '');
    p = p.replaceFirst(RegExp(r'[\s:\-–—|•,.!?]+$'), '');
    if (p.length < 2 || estAdresse(p) || _generique(p)) return;
    // « Rue des Compagnons », « Route des Goudes » : une rue sans numéro.
    if (_debutDeRue.hasMatch(p)) return;
    // « 6001 Marcinelle » : un code postal et sa commune.
    if (RegExp(r"^\d{4,5}\s+[A-ZÀ-Ý][\wÀ-ÿ'’\-]+$").hasMatch(p)) return;
    // « Pizza Bella Napoli Trop » : les mots de remplissage du bout
    // tombent (pas une ville : « Bouillon Bruxelles » est un nom).
    final mots = p.split(' ');
    while (mots.length > 1 && _motsDeRemplissage.contains(_cle(mots.last))) {
      mots.removeLast();
    }
    p = mots.join(' ');
    if (p.length > _longueurMaxPiste) {
      p = p.substring(0, _longueurMaxPiste).trim();
    }
    final cle = p.toLowerCase();
    if (pistes.any((d) => d.toLowerCase() == cle)) return;
    if (createur &&
        (_cle(p) == _cle(auteur) || _cle(p) == _cle(auteurCourt!))) {
      return;
    }
    pistes.add(p);
  }

  // Google Maps : le nom est dans le lien (/maps/place/Le+Comptoir/…,
  // ou ?q=Le+Comptoir).
  if (uri != null && plateforme == PlateformePublication.googleMaps) {
    final segments = uri.pathSegments;
    final i = segments.indexOf('place');
    if (i >= 0 && i + 1 < segments.length) {
      // Déjà décodé par `pathSegments`.
      ajouter(segments[i + 1].replaceAll('+', ' '));
    }
    ajouter(uri.queryParameters['q']);
  }

  final sansLiens = t.replaceAll(_lienWeb, ' ').replaceAll(_lienNu, ' ');
  for (final m in _epingle.allMatches(sansLiens)) {
    // « Le Comptoir, Liège » ou « Le Comptoir - Liège » : le nom d'abord,
    // puis le nom et la ville ; « 📍 Rue des colonies 8 » : une adresse.
    final ligne = m
        .group(1)!
        .split(RegExp(r'\s[|•]\s|#|\s!|!\s|\s{2}'))
        .first
        .split(_emoji)
        .first;
    final morceaux = ligne.split(RegExp(r',|\s[-–—]\s'));
    // « Secret Garden📍, enfin un resto… » : le nom est devant l'épingle
    // (plus bas), pas la phrase qui suit.
    if (morceaux.first.trim().isEmpty) continue;
    // « 📍 Rue des colonies 8 » : une adresse ; « Smala📍est l’une… » :
    // la suite de la phrase.
    final premierMot = _cle(
      morceaux.first.trim().split(RegExp(r"[\s'’]")).first,
    );
    if (estAdresse(morceaux.first) ||
        RegExp(r"^[a-zà-ÿ]").hasMatch(morceaux.first.trim()) ||
        _debutsDePhrase.contains(premierMot)) {
      continue;
    }
    final mention = _mention.firstMatch(' ${morceaux.first}');
    ajouter(mention != null ? _lisible(mention.group(1)!) : morceaux.first);
    if (morceaux.length > 1) ajouter('${morceaux[0]} ${morceaux[1]}');
  }
  for (final m in _avantEpingle.allMatches(
    sansLiens.replaceAllMapped(
      _emoji,
      (m) => m[0] == '📍' || m[0] == '📌' ? m[0]! : '\n',
    ),
  )) {
    final avant = m.group(1)!.trim();
    final source = m.input;
    if (m.start > 0 && source[m.start - 1] == '@') {
      // « @pozbrussels 📍 » → « poz ».
      ajouter(_lisible(_sansVilleAuBout(avant)));
    }
    // « Votre nouvelle adresse préférée 📍 » : une phrase, pas un nom.
    final premier = _cle(avant.split(RegExp(r"[\s'’]")).first);
    if (avant.split(RegExp(r'\s+')).length <= 4 &&
        !_debutsDePhrase.contains(premier)) {
      ajouter(avant);
    }
  }
  for (final m in _chez.allMatches(sansLiens)) {
    final nom = m.group(2)!;
    // « Chez Leon » (avec sa majuscule) : c'est l'enseigne ; « chez
    // Léon » : le nom, puis au cas où l'enseigne (un seul mot : « chez
    // Mamma Roma » n'est pas « Chez Mamma Roma »).
    final enseigne = m.group(1) == 'Chez';
    final unMot = !nom.contains(' ');
    if (enseigne) ajouter('Chez $nom');
    ajouter(nom);
    if (!enseigne && unMot && m.group(1) == 'chez') ajouter('Chez $nom');
  }
  for (final m in _restaurantNomme.allMatches(sansLiens)) {
    ajouter(m.group(1));
  }
  for (final m in _restaurantDeuxPoints.allMatches(sansLiens)) {
    ajouter(m.group(1));
  }
  for (final m in _visite.allMatches(sansLiens)) {
    ajouter(m.group(1));
  }
  for (final m in _apresDeuxPoints.allMatches(sansLiens)) {
    // En bout de ligne ou suivi d'un émoji seulement (« Métro :
    // République Beaux-Arts (ligne 1) » n'en est pas un ; « … : ICHIBAN
    // SUSHI & GRILL 🍣 vous propose… » en est un).
    final fin = sansLiens.indexOf('\n', m.end);
    final reste = sansLiens
        .substring(m.end, fin < 0 ? sansLiens.length : fin)
        .split(_emoji)
        .first
        .replaceAll(_diese, ' ');
    if (!RegExp(r'[A-Za-zÀ-ÿ]').hasMatch(reste)) ajouter(m.group(1));
  }

  // Des mots que reprend un mot-dièse : « MyKoffee … #MyKoffee »,
  // « LA MAISON DU GRILL #lamaisondugrill ».
  final mots = sansLiens
      .replaceAll(_diese, '\n')
      .replaceAll(_mention, '\n')
      .split(RegExp(r"[^\wÀ-ÿ'’&\-]+"))
      .where((m) => m.isNotEmpty)
      .toList();
  // Écrits comme une enseigne (« LA MAISON DU GRILL ») : « des naan
  // burgers #naan » n'en est pas une. Plusieurs mots d'abord ; un seul
  // (« Naan », « Italie ») après les comptes cités.
  final echos = <String>[];
  for (var i = 0; i < mots.length; i++) {
    for (var n = 1; n <= 5 && i + n <= mots.length; n++) {
      final suite = mots.sublist(i, i + n);
      if (RegExp(r'^[A-ZÀ-Ý0-9]').hasMatch(suite.first) &&
          dieses.contains(_cle(suite.join()))) {
        // « à Marcinelle #Marcinelle » : un endroit, pas une enseigne.
        final endroit =
            i > 0 &&
            RegExp(
              r'^(?:à|a|in|sur|de|near)$',
              caseSensitive: false,
            ).hasMatch(mots[i - 1]);
        if (n > 1) {
          ajouter(suite.join(' '));
        } else if (!endroit) {
          echos.add(suite.single);
        }
      }
    }
  }

  // « #mistinguett #mistinguettparis » : le même mot-dièse, seul et suivi
  // de la ville, c'est l'enseigne.
  for (final d in dieses) {
    // « #halalfood #halalfoodlille » : un genre, pas une enseigne.
    if (estCompteCreateur(d) || _generique(d)) continue;
    if (dieses.any(
      (e) =>
          e.length > d.length + 2 &&
          e.startsWith(d) &&
          _villesCourantes.contains(e.substring(d.length)),
    )) {
      ajouter(d[0].toUpperCase() + d.substring(1));
    }
  }

  // Le compte TikTok du restaurant lui-même (voir `compteDuRestaurant`).
  if (compteDuRestaurant) ajouter(_lisible(auteurCourt!));

  for (final m in _mentionLongue.allMatches(sansLiens)) {
    // Jusqu'à deux espaces ou un mot qui ouvre la suite de la phrase.
    final brut = m.group(1)!.split('  ').first;
    // « @bloomy.restaurant Instagram » : un compte, pas un nom affiché.
    if (RegExp(r'[._]').hasMatch(brut.split(' ').first)) continue;
    final retenus = <String>[];
    for (final mot in brut.split(' ')) {
      if (retenus.isNotEmpty && _motsQuiSuivent.contains(_cle(mot))) break;
      retenus.add(mot);
    }
    if (retenus.length > 1) {
      final nom = retenus.join(' ');
      ajouter(_sansVilleAuBout(nom));
      ajouter(nom);
    }
  }
  for (final m in _mention.allMatches(sansLiens)) {
    final compte = m.group(1)!;
    ajouter(_lisible(_sansVilleAuBout(compte)));
    ajouter(_lisible(compte));
  }
  echos.forEach(ajouter);
  final sansDieses = sansLiens
      .replaceAll(_diese, ' ')
      .replaceAll(_mention, ' ');
  for (final m in _majusculeInterieure.allMatches(sansDieses)) {
    ajouter(m.group(0));
  }
  for (final m in _capitales.allMatches(sansDieses)) {
    ajouter(m.group(0));
  }
  // Les morceaux de la première ligne : « ‼️NEW NEW‼️ Avenida
  // turnhoutsebaan‼️ », « Le Bouillon Belge, restaurant, Waterloo ».
  final premiere = sansLiens
      .split('\n')
      .map((l) => l.replaceAll(_mention, ' ').replaceAll(_diese, ' '))
      .firstWhere((l) => l.trim().length >= 3, orElse: () => '');
  // « Kabuki dans le centre » → « Kabuki » : coupé où la phrase reprend.
  String avantLaSuite(String m) {
    final mots = m.split(RegExp(r'\s+'));
    final i = mots.indexWhere((x) => _motsQuiSuivent.contains(_cle(x)), 1);
    return i < 0 ? m : mots.sublist(0, i).join(' ');
  }

  final morceaux = premiere
      .replaceAll(_emoji, '|')
      .split(RegExp(r'[|!?:·•…,]|\s[-–—]\s|\.\s|\s{2}'))
      .map((m) => avantLaSuite(m.trim().replaceFirst(_villeEnFin, '')))
      .where((m) => m.isNotEmpty)
      // Les premiers seulement : une légende d'une seule ligne a ses
      // morceaux lointains (« ZO juicy »).
      .take(4)
      .where((m) => m.split(RegExp(r'\s+')).length <= 5);
  // Courts et à majuscule (« Wagon », « Avenida turnhoutsebaan ») d'abord,
  // puis plusieurs mots à majuscule ailleurs, puis le reste.
  // « Dîner chez Léon hier » : « chez » a déjà donné le nom ; « We paid »
  // est une phrase.
  bool phrase(String m) =>
      _debutsDePhrase.contains(_cle(m.split(RegExp(r"[\s'’]")).first));
  bool court(String m) =>
      m.split(RegExp(r'\s+')).length <= 4 &&
      RegExp(r'^[A-ZÀ-Ý0-9]').hasMatch(m) &&
      !_chez.hasMatch(m) &&
      !phrase(m);
  // Sans majuscule (« au cœur de… »), seulement faute de mieux : un
  // morceau au hasard (« Merci ») tomberait sur un restaurant du même nom.
  final faute = pistes.isEmpty;
  for (final m in morceaux.where(court)) {
    ajouter(m);
  }
  for (final m in _motsMajuscules.allMatches(sansDieses)) {
    // « rue Alexandre Dumas » : une rue, pas un restaurant.
    final avant = sansDieses.substring(0, m.start).trimRight().split(' ');
    final rue = avant.length >= 2
        ? '${avant[avant.length - 2]} ${avant.last}'
        : avant.last;
    if (!motDeRue.hasMatch(m.group(0)!) && !motDeRue.hasMatch(rue)) {
      ajouter(m.group(0));
    }
  }

  for (final m in morceaux) {
    // « Brunch Cliff » : aussi sans le genre devant.
    final sansGenre = m.replaceFirst(
      RegExp(
        r'^(?:brunch|restaurant|resto|bar|café|cafe|coffee|bistrot|brasserie)\s+',
        caseSensitive: false,
      ),
      '',
    );
    if ((faute && !phrase(m)) || court(m)) ajouter(m);
    if (sansGenre != m && !_chez.hasMatch(m)) ajouter(sansGenre);
  }
  if (pistes.isEmpty) {
    // « Brunch Cliff à Bruxelles » : la ville n'est pas le nom.
    ajouter(premiere.replaceFirst(_villeEnFin, ''));
  }
  // La page d'un restaurant (instagram.com/bouillonbruxelles,
  // facebook.com/ChezLeon1893) : son nom est dans le lien, même quand la
  // plateforme cache tout le reste à qui n'a pas de compte.
  if (pistes.isEmpty && uri != null) ajouter(nomDeLaPage(uri));
  // Ce que dit la vidéo, après toute la légende : une voix transcrite
  // écorche les noms (« le bistromantin » pour Le Bistrot Mentin). Deux
  // places lui restent, même après une longue légende.
  final ecrites = pistes.length;
  if (parle != null) nomsDitsAVoixHaute(parle).forEach(ajouter);
  final dites = pistes.skip(ecrites).take(2).toList();
  return [
    ...pistes.take(ecrites).take(nombreMaxPistes - dites.length),
    ...dites,
  ];
}

/// L'auteur d'un TikTok, d'après son lien (`/@petitveau.athismons/…`) ;
/// `null` : une autre plateforme.
String? auteurTiktok(String? url) =>
    _auteurTiktok(url == null ? null : Uri.tryParse(url));

String? _auteurTiktok(Uri? lien) =>
    lien != null &&
        PlateformePublication.depuisLien(lien) == PlateformePublication.tiktok
    ? RegExp(r'/@([\w.]+)').firstMatch(lien.path)?.group(1)
    : null;

/// Le compte TikTok qui publie, lisible (« petitveau.athismons » →
/// « petitveau athismons »), sauf celui d'un créateur ; `null` sinon.
/// Une piste de plus quand l'adresse est précise : seul un restaurant qui
/// s'y trouve peut alors être retenu.
String? compteDuPublieur(String? url) {
  final auteur = _auteurTiktok(url == null ? null : Uri.tryParse(url));
  if (auteur == null || estCompteCreateur(auteur)) return null;
  final lisible = _lisible(_sansVilleAuBout(auteur));
  return lisible.length < 2 ? null : lisible;
}

/// Le nom d'une page Instagram ou Facebook, d'après son lien :
/// « facebook.com/ChezLeon1893 » → « Chez Leon » ; `null` pour une
/// publication (/p/…, /reel/…, /watch…) ou une autre plateforme.
String? nomDeLaPage(Uri lien) {
  final plateforme = PlateformePublication.depuisLien(lien);
  if (plateforme != PlateformePublication.instagram &&
      plateforme != PlateformePublication.facebook) {
    return null;
  }
  final segments = lien.pathSegments.where((s) => s.isNotEmpty).toList();
  if (segments.length != 1) return null;
  final compte = segments.single;
  const reserves = {
    'p',
    'reel',
    'reels',
    'tv',
    'stories',
    'explore',
    'watch',
    'share',
    'groups',
    'events',
    'photo',
    'photo.php',
    'story.php',
    'permalink.php',
    'profile.php',
    'login',
    'accounts',
    'marketplace',
    'pages',
  };
  if (reserves.contains(compte.toLowerCase())) return null;
  final nom = compte
      .replaceAllMapped(
        RegExp(r'([a-zà-ÿ])([A-ZÀ-Ý])'),
        (m) => '${m[1]} ${m[2]}',
      )
      .replaceAll(RegExp(r'[._\-]+'), ' ')
      .replaceAll(RegExp(r'\d+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  return nom.length < 2 ? null : nom;
}

/// « le_comptoir.liege » → « le comptoir liege ».
String _lisible(String compte) =>
    compte.replaceAll(RegExp(r'[._]+'), ' ').trim();
