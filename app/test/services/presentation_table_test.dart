import 'dart:ui';

import 'package:app/l10n/textes.dart';
import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Ce qu'on lit d'une Table (`services/tables/presentation_table.dart`).
void main() {
  group('où en est une Table', () {
    ({String texte, bool actionRequise}) etat({
      bool attendMaReponse = false,
      int propositions = 0,
      int membres = 3,
    }) => etatDeTable(
      attendMaReponse: attendMaReponse,
      propositions: propositions,
      membres: membres,
    );

    test('ma réponse attendue passe avant tout', () {
      expect(etat(attendMaReponse: true, propositions: 2), (
        texte: 'À vous de voter',
        actionRequise: true,
      ));
    });

    test('sinon ses propositions, ses membres, ou rien', () {
      expect(etat(propositions: 1).texte, '1 proposition');
      expect(etat(propositions: 3).texte, '3 propositions');
      expect(etat(membres: 1).texte, 'En attente de votre premier membre.');
      expect(etat().texte, 'Rien de nouveau');
      expect(etat(propositions: 3).actionRequise, isFalse);
    });
  });

  test('où en est une proposition', () {
    expect(etatDeProposition('active'), 'À vous de voter');
    expect(etatDeProposition('active', monInteret: true), 'Vous êtes partant');
    expect(etatDeProposition('active', monInteret: false), 'Vous avez dit non');
    expect(etatDeProposition('cancelled'), 'Annulée');
    expect(etatDeProposition('polling'), 'Choisissez vos dates');
    expect(propositionEnJeu('polling'), isTrue);
    expect(propositionEnJeu('expired'), isFalse);
  });

  test('qui connaît l\'adresse', () {
    expect(connaisseursDeLAdresse(['lea']), 'lea connaît cette adresse');
    expect(
      connaisseursDeLAdresse(['lea', 'tom', 'zoe']),
      'lea, tom et 1 autre connaissent cette adresse',
    );
    expect(
      connaisseursDeLAdresse(['lea', 'tom', 'zoe', 'max']),
      'lea, tom et 2 autres connaissent cette adresse',
    );
  });

  test('les dates et l\'heure, dans chaque langue', () {
    final date = DateTime(2026, 3, 12);
    expect(dateDeSortie(date), 'jeu. 12 mars');
    expect(jourDeSortie(date), 'jeudi 12');
    expect(dateDeRepasDeTable(date), '12 mars 2026');
    expect(heureDeSortie('20:05'), '20h05');

    choisirLangue(const [Locale('en')]);
    expect(dateDeSortie(date), 'Thu, Mar. 12');
    expect(jourDeSortie(date), 'Thursday 12');
    expect(dateDeRepasDeTable(date), 'Mar. 12, 2026');
    expect(heureDeSortie('20:05'), '20:05');
  });

  test('chercher une personne : ni % ni _ ne remplacent une lettre', () {
    expect(echapperJokers('%'), r'\%');
    expect(echapperJokers('jean_d'), r'jean\_d');
    expect(echapperJokers(r'a\b'), r'a\\b');
  });
}
