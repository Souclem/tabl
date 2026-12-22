/// Chercher un nom comme l'écrit un humain : partagé par les
/// restaurants, les villes, les personnes et le repérage d'une
/// publication.
library;

/// Version simplifiée d'un nom pour la recherche : minuscules, sans
/// accents — même résultat que `lower(unaccent(...))` côté base pour
/// les caractères courants, afin que les restaurants créés depuis l'app
/// soient retrouvables comme ceux de l'annuaire.
String normaliserPourRecherche(String texte) {
  const accents = {
    'à': 'a',
    'á': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'å': 'a',
    'ç': 'c',
    'è': 'e',
    'é': 'e',
    'ê': 'e',
    'ë': 'e',
    'ì': 'i',
    'í': 'i',
    'î': 'i',
    'ï': 'i',
    'ñ': 'n',
    'ò': 'o',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ù': 'u',
    'ú': 'u',
    'û': 'u',
    'ü': 'u',
    'ý': 'y',
    'ÿ': 'y',
    'œ': 'oe',
    'æ': 'ae',
    // « SŪN », « Łódź », « Smørrebrød » : les autres langues aussi.
    'ā': 'a', 'ą': 'a', 'ć': 'c', 'č': 'c', 'ē': 'e', 'ę': 'e', 'ě': 'e', //
    'ğ': 'g', 'ī': 'i', 'ı': 'i', 'ł': 'l', 'ń': 'n', 'ō': 'o', 'ő': 'o', //
    'ø': 'o', 'ř': 'r', 'ś': 's', 'š': 's', 'ş': 's', 'ß': 'ss', 'ū': 'u', //
    'ů': 'u', 'ű': 'u', 'ź': 'z', 'ż': 'z', 'ž': 'z',
    '¡': '!',
    '¿': '?',
  };
  final minuscules = texte.trim().toLowerCase();
  final resultat = StringBuffer();
  for (final caractere in minuscules.split('')) {
    resultat.write(accents[caractere] ?? caractere);
  }
  return resultat.toString();
}

/// `ilike` traite `%` et `_` comme des jokers : sans échappement, « 50%
/// Chef » élargirait la comparaison, chercher « % » ramènerait tout le
/// monde, et « jean_d » trouverait aussi « jeanxd ».
String echapperJokers(String valeur) => valeur
    .replaceAll(r'\', r'\\')
    .replaceAll('%', r'\%')
    .replaceAll('_', r'\_');
