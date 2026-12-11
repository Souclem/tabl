import 'publication_partagee.dart';

/// Ce que l'IA lit dans une publication : les noms possibles de son
/// restaurant, du plus probable au moins probable, et sa ville (`null` :
/// elle ne la dit pas).
typedef LectureIA = ({List<String> noms, String? ville});

/// L'IA en dernier recours : quand les règles ne retrouvent pas le
/// restaurant d'une publication partagée, elle en lit le texte public
/// (légende, ce que dit la vidéo, compte, lieu tagué) et en tire le nom.
/// Elle vit dans une fonction Edge, qui garde sa clé et compte les appels
/// de chacun (chaque appel se paie) : voir `IdentificationIASupabase`.
abstract interface class IdentificationIA {
  /// `null` : indisponible (hors ligne, limite du jour atteinte, IA non
  /// configurée) ; l'app cherche alors sans elle. [dejaEssayes] : les noms
  /// que les règles ont cherchés sans rien trouver ; [aProximite] : les
  /// lieux à l'adresse de la publication, quand elle en donne une.
  Future<LectureIA?> identifier(
    PublicationPartagee publication, {
    List<String> dejaEssayes = const [],
    List<String> aProximite = const [],
  });
}

/// Ce qu'on envoie à la fonction Edge : la publication lue sur le
/// téléphone, chaque morceau à sa longueur maximale (la fonction les
/// recoupe aussi) ; jamais rien du compte de celui qui partage.
Map<String, Object> corpsIdentification(
  PublicationPartagee publication, {
  List<String> dejaEssayes = const [],
  List<String> aProximite = const [],
}) {
  String? court(String? v, int max) {
    final t = v?.trim();
    if (t == null || t.isEmpty) return null;
    return t.length <= max ? t : t.substring(0, max);
  }

  final lieu = publication.lieu;
  return {
    'plateforme': publication.plateforme.valeur,
    'compte': ?court(publication.compte ?? auteurTiktok(publication.url), 60),
    'nomCompte': ?court(publication.nomCompte, 120),
    if (lieu != null) 'lieu': court([lieu.nom, ?lieu.adresse].join(', '), 200)!,
    'texte': ?court(publication.texte, 4000),
    'parle': ?court(publication.texteParle, 6000),
    if (dejaEssayes.isNotEmpty) 'dejaEssayes': dejaEssayes.take(8).toList(),
    if (aProximite.isNotEmpty)
      'aProximite': [for (final n in aProximite.take(15)) ?court(n, 80)],
  };
}
