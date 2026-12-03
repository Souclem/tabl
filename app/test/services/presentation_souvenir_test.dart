import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

void main() {
  test('date : sans l\'année si c\'est cette année, avec sinon', () {
    final maintenant = DateTime(2026, 10, 16);
    expect(
      dateLisibleSouvenir(DateTime(2026, 3, 12), maintenant: maintenant),
      '12 mars',
    );
    expect(
      dateLisibleSouvenir(DateTime(2025, 11, 3), maintenant: maintenant),
      '3 novembre 2025',
    );
  });

  test('commentaire : depuis quand, puis la date', () {
    final maintenant = DateTime(2026, 10, 20, 18);
    String depuis(Duration ecart) => dateLisibleCommentaire(
      maintenant.subtract(ecart),
      maintenant: maintenant,
    );
    expect(depuis(const Duration(seconds: 20)), 'à l’instant');
    expect(depuis(const Duration(minutes: 5)), '5 min');
    expect(depuis(const Duration(hours: 3)), '3 h');
    expect(depuis(const Duration(hours: 30)), 'hier');
    expect(depuis(const Duration(days: 4)), '4 j');
    expect(depuis(const Duration(days: 20)), '30 septembre');
    expect(titreCommentaires(0), 'Commentaires');
    expect(titreCommentaires(3), '3 commentaires');
  });

  test('légende : toujours entre guillemets, sans les doubler', () {
    expect(
      legendeAffichee('Onze petites assiettes.'),
      '«\u00A0Onze petites assiettes.\u00A0»',
    );
    expect(legendeAffichee('  « Déjà citée »  '), '«\u00A0Déjà citée\u00A0»');
    expect(
      legendeAffichee('"Tapée avec des guillemets"'),
      '«\u00A0Tapée avec des guillemets\u00A0»',
    );
    expect(legendeAffichee('   '), isNull);
    expect(legendeAffichee(null), isNull);
  });

  test('bulle des débuts : seulement à l\'heure d\'un repas', () {
    String? a(int h, int m) => invitationRepas(DateTime(2026, 11, 24, h, m));
    expect(a(6, 59), isNull);
    expect(a(8, 0), contains('petit-déjeuner'));
    expect(a(10, 30), isNull);
    expect(a(12, 15), contains('déjeuner'));
    expect(a(16, 0), isNull);
    expect(a(20, 0), contains('dîner'));
    expect(a(22, 30), isNull);
    // Sur son profil vide, la bulle est toujours là.
    expect(
      invitationPremierMoment(DateTime(2026, 11, 24, 16)),
      contains('premier moment'),
    );
    expect(
      invitationPremierMoment(DateTime(2026, 11, 24, 20)),
      contains('dîner'),
    );
  });

  test('sous une publication : le lien des commentaires, et qui était là', () {
    expect(libelleVoirCommentaires(0), isNull);
    expect(libelleVoirCommentaires(1), 'Voir le commentaire');
    expect(libelleVoirCommentaires(23), 'Voir les 23 commentaires');

    SouvenirFeed avec(List<PersonnePresente> presents) => SouvenirFeed(
      id: 's',
      photoUrl: null,
      legende: null,
      restaurantNom: 'Bibo',
      ville: 'Liège',
      moment: 'soir',
      dateVisite: DateTime(2026, 11, 20),
      auteurPseudo: 'lea',
      nombreReactions: 0,
      nombreCommentaires: 0,
      presents: presents,
    );
    PersonnePresente p(String pseudo, {bool moi = false}) =>
        PersonnePresente(id: pseudo, pseudo: pseudo, estMoi: moi);

    expect(libellePresents(avec(const [])), isNull);
    expect(libellePresents(avec([p('Arthur')])), 'avec Arthur');
    expect(
      libellePresents(avec([p('clem', moi: true), p('Hugo')])),
      'avec vous et Hugo',
    );
    expect(
      libellePresents(avec([for (final n in 'ABCDEFGHIJ'.split('')) p(n)])),
      'avec A, B et 8 autres',
    );
  });

  group('le commentaire montré sous une publication', () {
    Commentaire c(String id, {int minute = 0}) => Commentaire(
      id: id,
      texte: id,
      creeLe: DateTime(2026, 11, 20, 12, minute),
      auteurPseudo: 'tom',
      estLeMien: false,
    );
    final sans = SouvenirFeed(
      id: 's',
      photoUrl: null,
      legende: null,
      restaurantNom: 'Bibo',
      ville: 'Liège',
      moment: 'soir',
      dateVisite: DateTime(2026, 11, 20),
      auteurPseudo: 'lea',
      nombreReactions: 0,
      nombreCommentaires: 0,
    );

    test('aucun : ni aperçu ni lien', () {
      expect(sans.dernierCommentaire, isNull);
      expect(libelleVoirTousLesCommentaires(sans), isNull);
    });

    test('un seul : montré, sans lien pour les voir tous', () {
      final un = sans.avecCommentaires([c('seul')]);
      expect(un.nombreCommentaires, 1);
      expect(un.dernierCommentaire?.id, 'seul');
      expect(libelleVoirTousLesCommentaires(un), isNull);
    });

    test('plusieurs : le dernier, et le lien vers tous', () {
      final trois = sans.avecCommentaires([
        c('a', minute: 1),
        c('c', minute: 3),
        c('b', minute: 2),
      ]);
      expect(trois.dernierCommentaire?.id, 'c');
      expect(libelleVoirTousLesCommentaires(trois), 'Voir les 3 commentaires');
      // Une autre mise à jour (une réaction) garde l'aperçu.
      expect(trois.avecReaction('🔥').dernierCommentaire?.id, 'c');
    });
  });

  test("moisLisibleSouvenir : le mois en court et l'année, jamais le jour", () {
    expect(moisLisibleSouvenir(DateTime(2026, 11, 12)), 'nov. 2026');
    expect(moisLisibleSouvenir(DateTime(2025, 3, 2)), 'mars 2025');
  });

  test('sousTitreLieu : la ville puis la cuisine, ce qu\'on en sait', () {
    SouvenirFeed lieu({
      String ville = 'Châtelain',
      List<String> categories = const ['Japanese Restaurant'],
      bool personnel = false,
    }) => SouvenirFeed(
      id: 's',
      photoUrl: null,
      legende: null,
      restaurantNom: 'Kumo',
      ville: ville,
      moment: 'soir',
      dateVisite: DateTime(2026, 11, 20),
      auteurPseudo: 'julie',
      nombreReactions: 0,
      nombreCommentaires: 0,
      categories: categories,
      lieuPersonnel: personnel,
    );
    expect(sousTitreLieu(lieu()), 'Châtelain · Japonais');
    expect(sousTitreLieu(lieu(categories: const [])), 'Châtelain');
    expect(sousTitreLieu(lieu(ville: '')), 'Japonais');
    expect(sousTitreLieu(lieu(personnel: true)), '');
  });

  test('texteLegende : sans les guillemets tapés par l\'auteur', () {
    expect(texteLegende('  « Trop bon »  '), 'Trop bon');
    expect(texteLegende('"Top"'), 'Top');
    expect(texteLegende('   '), isNull);
    expect(texteLegende(null), isNull);
  });

  test("visagesQuiOntAime : ma tête d'abord quand j'aime, 3 au plus", () {
    SouvenirFeed aime({required bool moi}) => SouvenirFeed(
      id: 's',
      photoUrl: null,
      legende: null,
      restaurantNom: 'Bibo',
      ville: 'Liège',
      moment: 'soir',
      dateVisite: DateTime(2026, 11, 20),
      auteurPseudo: 'lea',
      nombreReactions: moi ? 4 : 3,
      maReaction: moi ? '😍' : null,
      nombreCommentaires: 0,
      premieresReactions: const [
        PersonneQuiAime(pseudo: 'Louise'),
        PersonneQuiAime(pseudo: 'Arthur'),
        PersonneQuiAime(pseudo: 'Hugo'),
      ],
      monVisage: const PersonneQuiAime(pseudo: 'moi'),
    );
    List<String> tetes(SouvenirFeed s) => [
      for (final p in visagesQuiOntAime(s)) p.pseudo,
    ];
    expect(tetes(aime(moi: false)), ['Louise', 'Arthur', 'Hugo']);
    expect(tetes(aime(moi: true)), ['moi', 'Louise', 'Arthur']);
  });

  test('compteLisible : rien à zéro, « 1,2 k » au-delà de mille', () {
    expect(compteLisible(0), isNull);
    expect(compteLisible(1), '1');
    expect(compteLisible(999), '999');
    expect(compteLisible(1000), '1 k');
    expect(compteLisible(1240), '1,2 k');
    expect(compteLisible(12500), '12,5 k');
  });

  test('la ligne des réactions, comme Facebook : « Vous et 2 autres », '
      'sinon combien', () {
    SouvenirFeed reactions(int nombre, {String? mien}) => SouvenirFeed(
      id: 's',
      photoUrl: null,
      legende: null,
      restaurantNom: 'Bibo',
      ville: 'Liège',
      moment: 'soir',
      dateVisite: DateTime(2026, 11, 2),
      auteurPseudo: 'emma',
      nombreReactions: nombre,
      maReaction: mien,
      nombreCommentaires: 0,
    );
    expect(resumeReactions(reactions(0)), isNull);
    expect(resumeReactions(reactions(12)), '12');
    expect(resumeReactions(reactions(1, mien: '🔥')), 'Vous');
    expect(resumeReactions(reactions(2, mien: '🔥')), 'Vous et 1 autre');
    expect(resumeReactions(reactions(3, mien: '🔥')), 'Vous et 2 autres');
    expect(
      resumeReactions(reactions(1241, mien: '🔥')),
      'Vous et 1,2 k autres',
    );
    // Mon geste arrivé avant le nombre : moi, au moins.
    expect(resumeReactions(reactions(0, mien: '🔥')), 'Vous');
  });
}
