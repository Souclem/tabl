import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _SourceSimulee implements SourceVisites {
  _SourceSimulee(this.nombres);

  final Map<String, int> nombres;
  Object? panne;

  @override
  Future<int> nombreMomentsPublies(String restaurantId) async {
    if (panne != null) throw panne!;
    return nombres[restaurantId] ?? 0;
  }
}

void main() {
  group('libelleNiemeFois', () {
    test('le premier moment', () {
      expect(libelleNiemeFois(1), '1re fois ici');
    });

    test('les suivants', () {
      expect(libelleNiemeFois(2), '2e fois ici');
      expect(libelleNiemeFois(3), '3e fois ici');
      expect(libelleNiemeFois(11), '11e fois ici');
    });
  });

  group('CompteurVisites', () {
    test('un premier moment sur un lieu', () async {
      final compteur = CompteurVisites(_SourceSimulee({'resto-1': 1}));
      expect(await compteur.libelle('resto-1'), '1re fois ici');
    });

    test('compte seulement le restaurant demandé', () async {
      final compteur = CompteurVisites(
        _SourceSimulee({'resto-1': 4, 'resto-2': 1}),
      );
      expect(await compteur.libelle('resto-1'), '4e fois ici');
      expect(await compteur.libelle('resto-2'), '1re fois ici');
    });

    test('aucun moment publié : pas de puce', () async {
      final compteur = CompteurVisites(_SourceSimulee({}));
      expect(await compteur.libelle('resto-1'), isNull);
    });

    test("un compte impossible n'empêche rien : pas de puce", () async {
      final source = _SourceSimulee({'resto-1': 3})
        ..panne = StateError('réseau');
      expect(await CompteurVisites(source).libelle('resto-1'), isNull);
    });
  });

  test('libelleCouronne : la découverte, puis la combientième fois', () {
    expect(libelleCouronne(1), 'Découverte');
    expect(libelleCouronne(2), '2ᵉ fois');
    expect(libelleCouronne(10), '10ᵉ fois');
  });

  group('rangsDeVisite', () {
    VisiteComptee v(
      String id, {
      String auteur = 'lea',
      String resto = 'r1',
      int jour = 1,
      int heure = 12,
    }) => (
      id: id,
      auteurId: auteur,
      restaurantId: resto,
      dateVisite: DateTime(2026, 11, jour),
      creeLe: DateTime(2026, 11, 20, heure),
    );

    test('du plus ancien repas au plus récent, quel que soit l\'ordre', () {
      expect(
        rangsDeVisite([v('c', jour: 9), v('a', jour: 2), v('b', jour: 5)]),
        {'a': 1, 'b': 2, 'c': 3},
      );
    });

    test('à date égale, le premier publié d\'abord', () {
      expect(rangsDeVisite([v('tard', heure: 20), v('tot', heure: 8)]), {
        'tot': 1,
        'tard': 2,
      });
    });

    test('compté par auteur et par restaurant', () {
      expect(
        rangsDeVisite([
          v('lea1', jour: 1),
          v('lea2', jour: 3),
          v('hugo1', auteur: 'hugo', jour: 2),
          v('ailleurs', resto: 'r2', jour: 4),
        ]),
        {'lea1': 1, 'lea2': 2, 'hugo1': 1, 'ailleurs': 1},
      );
    });
  });
}
