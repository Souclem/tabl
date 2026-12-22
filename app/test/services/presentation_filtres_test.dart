import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

ProfilPublic _proche(String pseudo) =>
    ProfilPublic(id: pseudo, pseudo: pseudo, statut: StatutAbonnement.abonne);

void main() {
  test('les pastilles des filtres actifs : le nom de chaque proche et de '
      'la Table, et chacune se retire seule', () {
    const filtres = FiltresCarte(
      personnesIds: {'emma', 'tom'},
      tableId: 't1',
      coupsDeCoeur: true,
    );
    final actifs = filtresActifs(
      filtres,
      personnes: [_proche('emma'), _proche('tom')],
      tables: const [
        ResumeTable(
          id: 't1',
          nom: 'Les mardis',
          nombreMembres: 4,
          etatTexte: '',
          actionRequise: false,
        ),
      ],
    );
    expect(actifs.map((a) => a.libelle), [
      'emma',
      'tom',
      'Les mardis',
      'Coups de cœur',
    ]);
    final sansEmma = actifs.first.sans;
    expect(sansEmma.personnesIds, {'tom'});
    expect(sansEmma.tableId, 't1');
    expect(sansEmma.coupsDeCoeur, isTrue);
    expect(filtresActifs(const FiltresCarte()), isEmpty);
  });

  test('le nombre d’adresses, en toutes lettres quand il n’y en a pas', () {
    expect(nombreAdresses(0), 'Aucune adresse');
    expect(nombreAdresses(1), '1 adresse');
    expect(nombreAdresses(12), '12 adresses');
  });

  test('la valeur d’une ligne : ce qui est choisi, ou ce que vaut rien', () {
    expect(valeurMoment(null), 'Tous');
    expect(valeurMoment('soir'), 'Dîner');
    expect(valeurProches([]), 'Tous');
    expect(valeurProches(['Léa']), 'Léa');
    expect(valeurProches(['Léa', 'Tom']), 'Léa, Tom');
    expect(valeurProches(['Léa', 'Tom', 'Zoé']), 'Léa +2');
  });

  test('les cuisines : deux nommées au plus, puis « +N »', () {
    final [a, b, c, ...] = famillesCuisine.keys.toList();
    expect(valeurCuisine({}), 'Toutes');
    expect(valeurCuisine({b, a}), '$a, $b');
    expect(valeurCuisine({c, a, b}), '$a +2');
  });

  group('prochesCorrespondants', () {
    final proches = [
      _proche('Noémie'),
      _proche('Emma'),
      _proche('Clément'),
      _proche('Léo'),
      _proche('Emeline'),
    ];

    test('ceux qui commencent par la saisie d’abord, sans accents', () {
      final r = prochesCorrespondants(proches, 'em');
      expect(
        [for (final p in r.proches) p.pseudo],
        ['Emeline', 'Emma', 'Clément', 'Noémie'],
      );
      expect(r.autres, 0);
    });

    test('au plus [max], et combien d’autres', () {
      final r = prochesCorrespondants(proches, '', max: 2);
      expect([for (final p in r.proches) p.pseudo], ['Clément', 'Emeline']);
      expect(r.autres, 3);
    });

    test('les lettres à souligner : le début seulement', () {
      expect(debutCorrespondant('Émeline', 'em'), 2);
      expect(debutCorrespondant('Clément', 'em'), 0);
      expect(debutCorrespondant('Emma', ''), 0);
    });
  });

  test('le réseau étendu, une pastille qui le retire', () {
    final actifs = filtresActifs(const FiltresCarte(reseauEtendu: true));
    expect(actifs.single.libelle, 'Réseau étendu');
    expect(actifs.single.sans.reseauEtendu, isFalse);
  });

  test('une liste sur la carte : sa pastille porte son nom, la retirer '
      'rend toute la carte ; elle ne laisse pas venir le réseau étendu', () {
    const filtres = FiltresCarte(
      liste: (nom: 'Dimanche en famille', restaurantsIds: ['a', 'b']),
      coupsDeCoeur: true,
    );
    final actifs = filtresActifs(filtres);
    expect(actifs.first.libelle, 'Dimanche en famille');
    expect(actifs.first.sans.liste, isNull);
    expect(actifs.first.sans.coupsDeCoeur, isTrue);
    expect(filtres.nombreActifs, 2);
    expect(filtres.permetReseauEtendu, isFalse);
    // Changer un autre filtre garde la liste.
    expect(
      filtres.copierAvec(coupsDeCoeur: false).liste?.nom,
      'Dimanche en famille',
    );
  });
}
