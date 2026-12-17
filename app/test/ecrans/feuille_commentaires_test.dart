import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'package:app/ecrans/feuille_commentaires.dart';
import 'package:app/navigation/fournisseur_services.dart';
import '../services/services_simules.dart';

/// Faux [SouvenirService] à état contrôlable : écrire, supprimer ou
/// aimer un commentaire change vraiment ce que [commentaires] renvoie,
/// comme le ferait le vrai service.
class _FauxSouvenirService extends SouvenirServiceSimule {
  _FauxSouvenirService({
    List<Commentaire> commentaires = const [],
    this.erreurChargement = false,
    this.erreurEnvoi = false,
    this.erreurJaime = false,
    this.erreurModification = false,
  }) : _commentaires = List.of(commentaires);

  List<Commentaire> _commentaires;
  final bool erreurChargement;
  final bool erreurEnvoi;
  final bool erreurJaime;
  final bool erreurModification;
  final List<({String id, String texte})> modifications = [];

  final List<({String texte, String? parentId})> envois = [];
  final List<({String id, bool aimer})> jaimes = [];
  final List<String> suppressions = [];

  @override
  Future<List<Commentaire>> commentaires(String souvenirId) async {
    if (erreurChargement) throw Exception('erreur réseau');
    return List.of(_commentaires);
  }

  @override
  Future<void> commenter(
    String souvenirId,
    String texte, {
    String? parentId,
  }) async {
    if (erreurEnvoi) throw Exception('erreur réseau');
    envois.add((texte: texte, parentId: parentId));
    _commentaires = [
      ..._commentaires,
      Commentaire(
        id: 'nouveau-${_commentaires.length}',
        texte: texte,
        creeLe: DateTime(2026, 8, 21),
        auteurPseudo: 'moi',
        estLeMien: true,
        parentId: parentId,
      ),
    ];
  }

  @override
  Future<void> basculerJaimeCommentaire(
    String commentaireId, {
    required bool aimer,
  }) async {
    if (erreurJaime) throw Exception('erreur réseau');
    jaimes.add((id: commentaireId, aimer: aimer));
  }

  @override
  Future<void> modifierCommentaire(String commentaireId, String texte) async {
    if (erreurModification) throw Exception('erreur réseau');
    modifications.add((id: commentaireId, texte: texte));
  }

  @override
  Future<void> supprimerCommentaire(String commentaireId) async {
    suppressions.add(commentaireId);
    _commentaires = [
      for (final c in _commentaires)
        if (c.id != commentaireId && c.parentId != commentaireId) c,
    ];
  }
}

Commentaire _commentaire(
  String id, {
  String pseudo = 'camille',
  String? texte,
  String? parentId,
  bool estLeMien = false,
  int jour = 20,
}) => Commentaire(
  id: id,
  texte: texte ?? 'Texte de $id',
  creeLe: DateTime(2026, 8, jour),
  auteurPseudo: pseudo,
  auteurId: '$pseudo-id',
  estLeMien: estLeMien,
  parentId: parentId,
);

final _souvenir = SouvenirFeed(
  id: 's1',
  photoUrl: null,
  legende: null,
  restaurantNom: 'Le Comptoir',
  ville: 'Paris',
  moment: 'soir',
  dateVisite: DateTime(2026, 8, 20),
  auteurPseudo: 'martin',
  nombreReactions: 0,
  nombreCommentaires: 0,
);

/// Ouvre la feuille par-dessus un écran, comme le Feed.
Future<List<int>> _ouvrir(
  WidgetTester tester,
  _FauxSouvenirService service, {
  RetourService? retour,
  void Function(String profilId, String pseudo)? onOuvrirProfil,
}) async {
  tester.view.physicalSize = const Size(800, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final nombres = <int>[];
  await tester.pumpWidget(
    FournisseurServices(
      services: ServicesSimules(retour: retour),
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ouvrirFeuilleCommentaires(
                context,
                souvenirService: service,
                souvenir: _souvenir,
                onCommentaires: (c) => nombres.add(c.length),
                onOuvrirProfil: onOuvrirProfil,
              ),
              child: const Text('Ouvrir'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Ouvrir'));
  await tester.pumpAndSettle();
  return nombres;
}

Future<void> _envoyer(WidgetTester tester) async {
  // La flèche s'allume une fois le texte affiché.
  await tester.pump();
  await tester.tap(find.byTooltip('Publier le commentaire'));
  await tester.pumpAndSettle();
}

String _champ(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;

void main() {
  testWidgets('une tête, un pseudo ou « @louise » en tête d’une réponse : '
      'leur profil', (tester) async {
    final ouverts = <String>[];
    final service = _FauxSouvenirService(
      commentaires: [
        _commentaire('c1', pseudo: 'louise'),
        _commentaire(
          'r1',
          pseudo: 'tom',
          texte: '@louise On y retourne ?',
          parentId: 'c1',
          jour: 21,
        ),
      ],
    );
    await _ouvrir(
      tester,
      service,
      onOuvrirProfil: (id, pseudo) => ouverts.add(id),
    );
    await tester.tap(find.text('Voir la réponse'));
    await tester.pumpAndSettle();

    await tester.tapOnText(find.textRange.ofSubstring('@louise'));
    await tester.tapOnText(find.textRange.ofSubstring('tom'));
    await tester.tap(find.byType(TablAvatar).first);
    expect(ouverts, ['louise-id', 'tom-id', 'louise-id']);
  });

  testWidgets('aucun commentaire : on invite à commencer', (tester) async {
    await _ouvrir(tester, _FauxSouvenirService());

    expect(find.byType(TablFeuilleCommentaires), findsOneWidget);
    expect(find.text('Aucun commentaire pour l\'instant.'), findsOneWidget);
  });

  testWidgets('affiche les commentaires ; « Supprimer » sur les siens seuls', (
    tester,
  ) async {
    await _ouvrir(
      tester,
      _FauxSouvenirService(
        commentaires: [
          _commentaire('c1', texte: 'Superbe endroit !'),
          _commentaire('c2', pseudo: 'moi', estLeMien: true, jour: 21),
        ],
      ),
    );

    expect(find.text('2 commentaires'), findsOneWidget);
    expect(find.textContaining('camille'), findsOneWidget);
    expect(find.text('Superbe endroit !'), findsOneWidget);
    expect(find.text('Supprimer'), findsOneWidget);
    expect(find.text('Modifier'), findsOneWidget);
    // Signaler : ceux des autres seulement.
    expect(find.text('Signaler'), findsOneWidget);
  });

  testWidgets('signaler le commentaire d\'un autre : le motif part à '
      'l\'équipe', (tester) async {
    final retour = RetourServiceSimule();
    await _ouvrir(
      tester,
      _FauxSouvenirService(
        commentaires: [_commentaire('c1', texte: 'Gagnez un iPhone')],
      ),
      retour: retour,
    );

    await tester.tap(find.text('Signaler'));
    await tester.pumpAndSettle();
    expect(find.text('Signaler ce commentaire'), findsOneWidget);
    await tester.tap(find.text('Spam ou arnaque'));
    await tester.pumpAndSettle();

    final envoi = retour.envoyes.single;
    expect(envoi.type, TypeRetour.signalement);
    expect(envoi.texte, contains('Commentaire de camille (c1)'));
    expect(envoi.texte, contains('« Gagnez un iPhone »'));
  });

  testWidgets("écrire un commentaire l'ajoute et vide le champ", (
    tester,
  ) async {
    final service = _FauxSouvenirService();
    final nombres = await _ouvrir(tester, service);

    await tester.enterText(find.byType(TextField), 'Envie d\'y retourner');
    await _envoyer(tester);

    expect(service.envois, [(texte: 'Envie d\'y retourner', parentId: null)]);
    expect(find.text('Envie d\'y retourner'), findsOneWidget);
    expect(_champ(tester), '');
    expect(nombres.last, 1);
  });

  testWidgets('répondre : la réponse va dans le fil, qui se déplie', (
    tester,
  ) async {
    final service = _FauxSouvenirService(commentaires: [_commentaire('c1')]);
    await _ouvrir(tester, service);

    await tester.tap(find.text('Répondre'));
    await tester.pumpAndSettle();
    expect(find.text('En réponse à camille'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Je confirme');
    await _envoyer(tester);

    expect(service.envois, [(texte: 'Je confirme', parentId: 'c1')]);
    expect(find.text('Je confirme'), findsOneWidget);
    expect(find.text('En réponse à camille'), findsNothing);
    expect(find.text('Masquer les réponses'), findsOneWidget);
  });

  testWidgets('répondre à une réponse : même fil, en la nommant', (
    tester,
  ) async {
    final service = _FauxSouvenirService(
      commentaires: [
        _commentaire('c1'),
        _commentaire('r1', pseudo: 'louise', parentId: 'c1', jour: 21),
      ],
    );
    await _ouvrir(tester, service);

    await tester.tap(find.text('Voir la réponse'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Répondre').last);
    await tester.pumpAndSettle();

    expect(find.text('En réponse à louise'), findsOneWidget);
    expect(_champ(tester), '@louise ');

    await tester.enterText(find.byType(TextField), '@louise Oui !');
    await _envoyer(tester);

    // Un seul niveau : rattachée au commentaire d'origine.
    expect(service.envois.single.parentId, 'c1');
  });

  testWidgets('les réponses sont repliées, puis se déplient', (tester) async {
    await _ouvrir(
      tester,
      _FauxSouvenirService(
        commentaires: [
          _commentaire('c1'),
          _commentaire('r1', texte: 'Première', parentId: 'c1', jour: 21),
          _commentaire('r2', texte: 'Deuxième', parentId: 'c1', jour: 22),
        ],
      ),
    );

    expect(find.text('Première'), findsNothing);
    await tester.tap(find.text('Voir les 2 réponses'));
    await tester.pumpAndSettle();
    expect(find.text('Première'), findsOneWidget);
    expect(find.text('Deuxième'), findsOneWidget);

    await tester.tap(find.text('Masquer les réponses'));
    await tester.pumpAndSettle();
    expect(find.text('Première'), findsNothing);
  });

  testWidgets("aimer un commentaire se voit tout de suite, et s'annule", (
    tester,
  ) async {
    final service = _FauxSouvenirService(commentaires: [_commentaire('c1')]);
    await _ouvrir(tester, service);

    await tester.tap(find.byType(TablBoutonReaction));
    await tester.pumpAndSettle();
    expect(find.text('1 j\'aime'), findsOneWidget);

    await tester.tap(find.byType(TablBoutonReaction));
    await tester.pumpAndSettle();
    expect(find.text('1 j\'aime'), findsNothing);
    expect(service.jaimes, [(id: 'c1', aimer: true), (id: 'c1', aimer: false)]);
  });

  testWidgets("un j'aime qui échoue revient en arrière", (tester) async {
    await _ouvrir(
      tester,
      _FauxSouvenirService(
        commentaires: [_commentaire('c1')],
        erreurJaime: true,
      ),
    );

    await tester.tap(find.byType(TablBoutonReaction));
    await tester.pumpAndSettle();

    expect(find.text('1 j\'aime'), findsNothing);
    expect(find.text(messageErreurGenerique), findsOneWidget);
  });

  testWidgets('modifier le sien : son texte revient dans le champ, le '
      'nouveau se voit tout de suite et part', (tester) async {
    final service = _FauxSouvenirService(
      commentaires: [
        _commentaire('c1', pseudo: 'moi', texte: 'Trop bon', estLeMien: true),
      ],
    );
    await _ouvrir(tester, service);

    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    expect(_champ(tester), 'Trop bon');
    expect(find.text('Modifier votre commentaire'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Trop bon, le tiramisu');
    await _envoyer(tester);

    expect(find.text('Trop bon, le tiramisu'), findsOneWidget);
    expect(find.text('Modifier votre commentaire'), findsNothing);
    expect(_champ(tester), isEmpty);
    expect(service.modifications, [(id: 'c1', texte: 'Trop bon, le tiramisu')]);
    expect(service.envois, isEmpty);
  });

  testWidgets('une modification qui échoue revient en arrière, le texte '
      'gardé ; la croix y renonce', (tester) async {
    final service = _FauxSouvenirService(
      commentaires: [
        _commentaire('c1', pseudo: 'moi', texte: 'Trop bon', estLeMien: true),
      ],
      erreurModification: true,
    );
    await _ouvrir(tester, service);

    await tester.tap(find.text('Modifier'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Bof');
    await _envoyer(tester);

    expect(find.text('Trop bon'), findsOneWidget);
    expect(_champ(tester), 'Bof');
    expect(find.text('Modifier votre commentaire'), findsOneWidget);

    await tester.tap(find.byTooltip('Ne plus modifier'));
    await tester.pumpAndSettle();
    expect(_champ(tester), isEmpty);
    expect(find.text('Modifier votre commentaire'), findsNothing);
  });

  testWidgets('supprimer le sien, sans réponses : tout de suite', (
    tester,
  ) async {
    final service = _FauxSouvenirService(
      commentaires: [
        _commentaire('c1', pseudo: 'moi', texte: 'À moi', estLeMien: true),
      ],
    );
    await _ouvrir(tester, service);

    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();

    expect(find.text('À moi'), findsNothing);
    expect(service.suppressions, ['c1']);
  });

  testWidgets('supprimer le sien, avec réponses : après confirmation', (
    tester,
  ) async {
    final service = _FauxSouvenirService(
      commentaires: [
        _commentaire('c1', pseudo: 'moi', texte: 'À moi', estLeMien: true),
        _commentaire('r1', parentId: 'c1', jour: 21),
      ],
    );
    await _ouvrir(tester, service);

    await tester.tap(find.text('Supprimer'));
    await tester.pumpAndSettle();
    expect(find.text('Ses réponses partiront avec lui.'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(TablDialogue),
        matching: find.text('Supprimer'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('À moi'), findsNothing);
    expect(find.text('Voir la réponse'), findsNothing);
    expect(service.suppressions, ['c1']);
  });

  testWidgets('erreur de chargement → message générique', (tester) async {
    await _ouvrir(tester, _FauxSouvenirService(erreurChargement: true));

    expect(find.text(messageErreurGenerique), findsOneWidget);
  });

  testWidgets("erreur d'envoi → message générique, texte gardé", (
    tester,
  ) async {
    final service = _FauxSouvenirService(erreurEnvoi: true);
    await _ouvrir(tester, service);

    await tester.enterText(find.byType(TextField), 'Ça va planter');
    await _envoyer(tester);

    expect(find.text(messageErreurGenerique), findsOneWidget);
    expect(_champ(tester), 'Ça va planter');
    expect(service.envois, isEmpty);
  });
}
