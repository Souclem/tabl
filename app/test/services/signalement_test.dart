import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';

void main() {
  test('le texte dit le motif, l\'objet, son id, son auteur et un extrait', () {
    expect(
      texteSignalement(
        objet: ObjetSignale.commentaire,
        id: 'c1',
        pseudo: 'bibo',
        motif: MotifSignalement.spam,
        extrait: '  Gagnez un iPhone  ',
      ),
      'Signalement : Spam ou arnaque\n'
      'Commentaire de bibo (c1)\n'
      '« Gagnez un iPhone »',
    );
  });

  test('un compte, sans extrait', () {
    expect(
      texteSignalement(
        objet: ObjetSignale.compte,
        id: 'u1',
        pseudo: 'bibo',
        motif: MotifSignalement.usurpation,
      ),
      'Signalement : Faux compte ou usurpation\nCompte bibo (u1)',
    );
  });

  test('un long texte est coupé, le message reste sous la limite', () {
    final texte = texteSignalement(
      objet: ObjetSignale.moment,
      id: 's1',
      pseudo: 'bibo',
      motif: MotifSignalement.autre,
      extrait: 'a' * 5000,
    );
    expect(texte, contains('${'a' * longueurExtraitSignale}…'));
    expect(texte.length, lessThan(longueurMaxRetour));
  });

  test('un profil bloqué ne montre pas ses moments, même public', () {
    const profil = ProfilVisite(
      id: 'u1',
      pseudo: 'bibo',
      estPrive: false,
      statut: StatutAbonnement.abonne,
      bloque: true,
    );
    expect(profil.publicationsVisibles, isFalse);
    expect(profil.copierAvec().bloque, isTrue);
  });
}
