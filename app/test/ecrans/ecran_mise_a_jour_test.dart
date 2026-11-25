import 'package:app/ecrans/ecran_mise_a_jour.dart';
import 'package:app/navigation/fournisseur_services.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../services/services_simules.dart';

class _Version extends VersionAppServiceSimule {
  _Version(this.exigenceRendue);

  ExigenceVersion? exigenceRendue;
  final ouverts = <Uri>[];

  @override
  Future<ExigenceVersion?> exigence() async => exigenceRendue;
  @override
  Future<int?> buildInstalle() async => 10;
  @override
  Future<void> ouvrir(Uri lien) async => ouverts.add(lien);
}

Future<void> _poser(WidgetTester tester, _Version version) async {
  await tester.pumpWidget(
    FournisseurServices(
      services: ServicesSimules(version: version),
      child: MaterialApp(
        theme: TablTheme.charte(),
        builder: (context, ecran) => GardeVersion(child: ecran!),
        home: const Scaffold(body: Text('Le Feed')),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

final _testflight = Uri.parse('itms-beta://');

void main() {
  testWidgets('à jour : l’app, rien par-dessus', (tester) async {
    await _poser(tester, _Version(const ExigenceVersion(buildMinimal: 10)));
    expect(find.text('Le Feed'), findsOneWidget);
    expect(find.text('Mettez Tabl à jour'), findsNothing);
  });

  testWidgets('trop ancienne : bloquée, le bouton ouvre la mise à jour', (
    tester,
  ) async {
    final version = _Version(
      ExigenceVersion(buildMinimal: 11, lien: _testflight),
    );
    await _poser(tester, version);
    expect(find.text('Mettez Tabl à jour'), findsOneWidget);

    await tester.tap(find.text('Mettre à jour'));
    expect(version.ouverts, [_testflight]);
  });

  testWidgets('sans lien connu, pas de bouton', (tester) async {
    await _poser(tester, _Version(const ExigenceVersion(buildMinimal: 11)));
    expect(find.text('Mettez Tabl à jour'), findsOneWidget);
    expect(find.text('Mettre à jour'), findsNothing);
  });

  testWidgets('sans réseau, l’app reste utilisable', (tester) async {
    await _poser(tester, _Version(null));
    expect(find.text('Mettez Tabl à jour'), findsNothing);
  });

  testWidgets('relevée pendant que l’app dort : bloquée au retour', (
    tester,
  ) async {
    final version = _Version(const ExigenceVersion(buildMinimal: 0));
    await _poser(tester, version);
    expect(find.text('Mettez Tabl à jour'), findsNothing);

    version.exigenceRendue = const ExigenceVersion(buildMinimal: 11);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Mettez Tabl à jour'), findsOneWidget);

    // Couper le réseau ne débloque pas.
    version.exigenceRendue = null;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Mettez Tabl à jour'), findsOneWidget);
  });
}
