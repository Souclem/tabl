import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const exige11 = ExigenceVersion(buildMinimal: 11);

  bool bloquee({
    bool avant = false,
    int? installe,
    ExigenceVersion? exigence,
  }) => appBloquee(
    bloqueeAvant: avant,
    buildInstalle: installe,
    exigence: exigence,
  );

  test('un build plus ancien que l’exigence est bloqué', () {
    expect(bloquee(installe: 10, exigence: exige11), isTrue);
  });

  test('le build exigé, ou plus récent, passe', () {
    expect(bloquee(installe: 11, exigence: exige11), isFalse);
    expect(bloquee(installe: 12, exigence: exige11), isFalse);
  });

  test('sans réponse de la base, rien ne change', () {
    expect(bloquee(installe: 10), isFalse);
    expect(bloquee(avant: true, installe: 10), isTrue);
  });

  test('un numéro de build illisible ne bloque jamais', () {
    expect(bloquee(exigence: exige11), isFalse);
  });

  test('une exigence abaissée débloque', () {
    expect(
      bloquee(
        avant: true,
        installe: 10,
        exigence: const ExigenceVersion(buildMinimal: 0),
      ),
      isFalse,
    );
  });
}
