import 'dart:async';
import 'dart:ui';

import 'package:app/l10n/textes.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// `--dart-define=LANGUE_TESTS=en` : une autre langue, pour compter ce qui
/// déborde (« overflowed ») quand les mots sont plus longs ; les tests qui
/// cherchent un texte français échouent alors, c'est normal.
const _langue = String.fromEnvironment('LANGUE_TESTS', defaultValue: 'fr');

/// Les tests parlent français, comme un téléphone réglé en français : la
/// langue des fichiers de référence (`lib/l10n/textes_fr.arb`). Un test
/// qui en veut une autre appelle `choisirLangue`, ou change
/// `platformDispatcher.localesTestValue` pour `TablApp` ; le suivant
/// repart en français.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() {
    choisirLangue(const [Locale(_langue)]);
    // Seulement là où Flutter tourne déjà (testWidgets) : le lancer pour
    // un test sans widgets couperait ses vraies requêtes HTTP (un faux
    // serveur local).
    try {
      TestWidgetsFlutterBinding.instance.platformDispatcher.localesTestValue =
          const [Locale(_langue, 'BE')];
    } on FlutterError {
      // Un test sans widgets : rien à régler.
    }
  });
  await testMain();
}
