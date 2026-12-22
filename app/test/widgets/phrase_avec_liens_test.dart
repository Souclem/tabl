import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/widgets/widgets.dart';

void main() {
  const phrase =
      "En continuant, vous acceptez nos Conditions d'utilisation et notre "
      'Politique de confidentialité.';

  List<TextSpan> liensDe(WidgetTester tester) {
    final racine = tester.widget<Text>(find.byType(Text)).textSpan!;
    final liens = <TextSpan>[];
    racine.visitChildren((span) {
      if (span is TextSpan && span.recognizer != null) liens.add(span);
      return true;
    });
    return liens;
  }

  testWidgets('un lien avec son action se touche, dans la phrase', (
    tester,
  ) async {
    var ouvert = '';
    await tester.pumpWidget(
      MaterialApp(
        home: TablPhraseAvecLiens(
          texte: phrase,
          style: const TextStyle(),
          liens: [
            (
              libelle: "Conditions d'utilisation",
              onTap: () => ouvert = 'conditions',
            ),
            (libelle: 'Politique de confidentialité', onTap: null),
          ],
        ),
      ),
    );

    final liens = liensDe(tester);
    expect(liens.map((l) => l.text), ["Conditions d'utilisation"]);
    (liens.single.recognizer! as TapGestureRecognizer).onTap!();
    expect(ouvert, 'conditions');
    expect(find.text(phrase, findRichText: true), findsOneWidget);
  });

  testWidgets('sans action, la phrase reste du texte', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: TablPhraseAvecLiens(
          texte: phrase,
          style: const TextStyle(),
          liens: [(libelle: 'Introuvable', onTap: () {})],
        ),
      ),
    );
    expect(liensDe(tester), isEmpty);
    expect(find.text(phrase, findRichText: true), findsOneWidget);
  });
}
