// Deux publications du Feed avec beaucoup de données : un moment simple,
// puis le pire cas (10 photos, 10 personnes, beaucoup de j'aime et de
// commentaires). Aucun service : le composant est pur. Sert au test de
// capture (publication_visuel_test.dart) et se lance seul, pour regarder et
// toucher à loisir :
//
//   (cd <dossier des photos> && python3 -m http.server 8799)
//   flutter run -t integration_test/demo_publications.dart -d <simulateur>
//
// Les photos viennent de http://127.0.0.1:8799/ (p01.jpg…, v01.jpg… pour les
// visages).
import 'package:app/widgets/widgets.dart';
import 'package:flutter/material.dart';

void main() => runApp(const DemoPublications());

const _serveur = 'http://127.0.0.1:8799';

/// Les émojis qu'on peut donner (ceux de l'app).
const _choix = ['😋', '😍', '🔥', '🤤', '👏', '😂'];

String _photo(int n) => '$_serveur/p${n.toString().padLeft(2, '0')}.jpg';
String _visage(int n) => '$_serveur/v${n.toString().padLeft(2, '0')}.jpg';

const _noms = [
  'Camille',
  'Sarah',
  'Arthur',
  'Hugo',
  'Inès',
  'Maxime',
  'Nathan',
  'Théo',
  'Emma',
  'Chloé',
];

void _rien() {}

final _navigateur = GlobalKey<NavigatorState>();
final _messages = GlobalKey<ScaffoldMessengerState>();

/// Dans l'app, ouvre le profil ; ici, le dit.
VoidCallback _profil(String pseudo) => () {
  _messages.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text('Dans l’app : le profil de $pseudo')),
    );
};

/// Les têtes en bas de la photo : la feuille « Qui était là ».
void _voirPresents() => TablFeuillePresents.ouvrir(
  _navigateur.currentContext!,
  personnes: [
    for (var i = 0; i < _noms.length; i++)
      (
        pseudo: _noms[i],
        photoUrl: _visage(i + 2),
        onPresse: () {
          Navigator.of(_navigateur.currentContext!).pop();
          _profil(_noms[i])();
        },
      ),
  ],
);

TablPublication _simple() => TablPublication(
  contexte: ContextePublication.feed,
  auteurPseudo: 'Inès',
  auteurPhotoUrl: _visage(6),
  onTapAuteur: _profil('Inès'),
  dateLisible: 'nov. 2026',
  photoUrl: _photo(7),
  restaurantNom: 'Kumo',
  ville: 'Châtelain',
  onVoirSurLaCarte: _rien,
  emojiEmotion: '😍',
  choixReactions: _choix,
  reactionParDefaut: '😍',
  emojisReactions: const ['😋', '😍', '🔥'],
  compteReactions: '12',
  compteCommentaires: '6',
  presents: [BullePersonne(pseudo: 'Tom', photoUrl: _visage(4))],
  libellePresents: 'avec Tom',
  onVoirPresents: _rien,
  legende: 'Omakase au comptoir, douze temps. Le toro aburi valait le détour.',
  visite: '1ʳᵉ fois',
  titreNotes: 'Notes de Inès',
  lignesNote: const [
    (libelle: 'La cuisine', etoiles: 5, note: '5'),
    (libelle: 'Service', etoiles: 4, note: '4'),
  ],
  commentaires: [
    (
      pseudo: 'Tom',
      texte: 'On cale une date en décembre ?',
      jaiAime: false,
      onAimer: _rien,
      onTapAuteur: null,
    ),
  ],
  onReagir: (_) {},
  onCommenter: _rien,
  onOuvrirLieu: _rien,
  onEnregistrer: _rien,
);

TablPublication _pireCas() => TablPublication(
  contexte: ContextePublication.feed,
  auteurPseudo: 'Léa',
  auteurPhotoUrl: _visage(1),
  onTapAuteur: _profil('Léa'),
  dateLisible: 'oct. 2026',
  photoUrl: _photo(1),
  autresPhotosUrls: [
    for (final n in [12, 11, 10, 9, 8, 2, 6, 5]) _photo(n),
  ],
  restaurantNom: 'Osteria Fratelli',
  ville: 'Liège',
  onVoirSurLaCarte: _rien,
  emojiEmotion: '🤩',
  choixReactions: _choix,
  reactionParDefaut: '😍',
  emojisReactions: const ['🔥', '🤤', '😍'],
  legende:
      'Les tagliatelle valaient le détour à elles seules. On a '
      'fini par la crostata, encore tiède, et on est restés jusqu’à la '
      'fermeture.',
  presents: [
    for (var i = 0; i < _noms.length; i++)
      BullePersonne(pseudo: _noms[i], photoUrl: _visage(i + 2)),
  ],
  libellePresents: 'avec Camille, Sarah et 8 autres',
  maReaction: '🔥',
  compteReactions: '48',
  compteCommentaires: '23',
  onVoirPresents: _voirPresents,
  commentaires: [
    (
      pseudo: 'Camille',
      texte: 'Leur crostata, la meilleure de Liège.',
      jaiAime: true,
      onAimer: _rien,
      onTapAuteur: null,
    ),
    (
      pseudo: 'Sarah',
      texte:
          'On cale une date en décembre ? Je réserve le comptoir, il paraît '
          'que la salle est bien moins drôle.',
      jaiAime: false,
      onAimer: _rien,
      onTapAuteur: null,
    ),
  ],
  visite: '10ᵉ fois',
  titreNotes: 'Notes de Léa',
  lignesNote: const [
    (libelle: 'La cuisine', etoiles: 5, note: '5'),
    (libelle: 'Ambiance', etoiles: 4, note: '4'),
    (libelle: 'Service', etoiles: 5, note: '5'),
    (libelle: 'Lieu', etoiles: 4, note: '4'),
    (libelle: 'Qualité-prix', etoiles: 3, note: '3'),
    (libelle: 'Tagliatelle al ragù', etoiles: 5, note: '5'),
  ],
  enregistre: true,
  onReagir: (_) {},
  onCommenter: _rien,
  onOuvrirLieu: _rien,
  onEnregistrer: _rien,
);

/// Les deux publications, l'une sous l'autre, comme dans le Feed.
class DemoPublications extends StatelessWidget {
  const DemoPublications({super.key, this.cleCapture, this.defilement});

  /// Ce que le test capture ; `null` : rien.
  final GlobalKey? cleCapture;
  final ScrollController? defilement;

  @override
  Widget build(BuildContext context) => MaterialApp(
    navigatorKey: _navigateur,
    scaffoldMessengerKey: _messages,
    theme: TablTheme.charte(),
    debugShowCheckedModeBanner: false,
    home: RepaintBoundary(
      key: cleCapture,
      child: Scaffold(
        body: ListView(
          controller: defilement,
          padding: const EdgeInsets.only(top: 70, bottom: 120),
          children: [_simple(), _pireCas()],
        ),
      ),
    ),
  );
}
