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
      jaiReagi: false,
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
}
