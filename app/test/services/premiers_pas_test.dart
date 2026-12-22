import 'package:app/services/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'services_simules.dart';

List<String> _ids(VisiteGuide? v) => [...?v?.etapes.map((e) => e.id)];

/// Déroule la visite ouverte : « Suivant » partout, la cible touchée sur
/// une bulle « Touchez ».
SuiteGuide _derouler(PremiersPas p) {
  var suite = SuiteGuide.bulleSuivante;
  while (suite == SuiteGuide.bulleSuivante) {
    suite = p.visite!.etape.toucher ? p.cibleTouchee() : p.suivant();
  }
  return suite;
}

void main() {
  late MemoirePremiersPasSimulee memoire;
  late PremiersPas p;

  setUp(() async {
    memoire = MemoirePremiersPasSimulee();
    p = PremiersPas(memoire);
    await p.demarrer('moi');
  });

  test('rien avant de connaître le compte, rien quand c’est éteint', () {
    expect(PremiersPas(memoire).aOuvrir(EcranGuide.fil), isNull);
    expect(PremiersPas.eteint().aOuvrir(EcranGuide.fil), isNull);
  });

  test('le profil se charge d’avance jusqu’à ce qu’il soit vu, et '
      'l’Explorer aussi', () {
    expect(PremiersPas.eteint().attendLeProfil, isFalse);
    expect(PremiersPas(memoire).attendLeProfil, isFalse);
    expect(p.attendLeProfil, isTrue);
    p.aOuvrir(EcranGuide.profil);
    _derouler(p);
    expect(p.attendLeProfil, isTrue);
    p.aOuvrir(EcranGuide.explorer);
    expect(p.attendLeProfil, isFalse);
  });

  test('un compte neuf, de la bienvenue au premier repas (A → Z)', () {
    // 1. Le Fil vide : bienvenue, la barre, puis « Commencez par vous ».
    final fil = p.aOuvrir(
      EcranGuide.fil,
      situation: const SituationGuide(
        publicationsDuFil: 0,
        publicationsDesAutres: 0,
      ),
    );
    expect(_ids(fil), ['fil-apercu', 'fil-barre', 'relais-profil']);
    expect(fil!.etapes.map((e) => e.numero), [1, 1, 2]);
    expect(fil.etapes.first.apercuPour(p.situation), ApercuGuide.fil);
    expect(fil.etapes[1].titre(p.situation), 'Tout part d’ici');
    expect(fil.numerotees.length, 2);
    expect(_derouler(p), SuiteGuide.fermee);

    // 2. Le profil vide : l'objectif, puis l'import (une bulle « Touchez » :
    // pas de relais derrière).
    final profil = p.aOuvrir(
      EcranGuide.profil,
      situation: const SituationGuide(moments: 0, souvenirs: 0, abonnements: 0),
    );
    expect(_ids(profil), ['pro-objectif', 'pro-importer']);
    expect(_derouler(p), SuiteGuide.fermee);

    // 3. L'import : l'astuce.
    expect(_ids(p.aOuvrir(EcranGuide.importRepas)), ['imp-astuce']);
    expect(_derouler(p), SuiteGuide.fermee);

    // 4. De retour avec des souvenirs : la couverture, puis le ciel.
    final retour = p.aOuvrir(
      EcranGuide.profil,
      situation: const SituationGuide(moments: 4, souvenirs: 4),
    );
    expect(_ids(retour), ['pro-couv-pleine', 'pro-ciel']);
    expect(retour!.etapes.map((e) => e.numero), [4, 4]);
    expect(_derouler(p), SuiteGuide.fermee);
    final ciel = p.aOuvrir(EcranGuide.constellation);
    expect(_ids(ciel), ['ciel-etoiles']);
    expect(_derouler(p), SuiteGuide.fermee);

    // 5. Le ciel n'a pas de barre et se referme sur l'Explorer : le fil
    // ramène au profil, les bulles de l'Explorer attendent.
    const versLExplorer = SituationGuide(
      surMesAdresses: true,
      adressesDesAbonnements: false,
    );
    expect(_ids(p.aOuvrir(EcranGuide.explorer, situation: versLExplorer)), [
      'relais-retour',
    ]);
    expect(p.visite!.etape.numero, 5);
    expect(_derouler(p), SuiteGuide.fermee);
    expect(_ids(p.aOuvrir(EcranGuide.profil)), ['relais-personnes']);
    expect(p.visite!.etape.numero, 5);
    expect(_derouler(p), SuiteGuide.fermee);

    // 6. Le relais touché mène ailleurs ; au retour, le suivant.
    expect(_ids(p.aOuvrir(EcranGuide.profil)), ['relais-explorer']);
    expect(
      p.visite!.etape.texte(p.situation),
      'Vos adresses y sont déjà, sur la carte.',
    );
    expect(_derouler(p), SuiteGuide.fermee);

    // 7. L'Explorer, sur « Mes adresses » : les quatre cartes, puis le +.
    final explorer = p.aOuvrir(
      EcranGuide.explorer,
      situation: const SituationGuide(
        surMesAdresses: true,
        adressesDesAbonnements: false,
      ),
    );
    expect(_ids(explorer), ['exp-vues', 'relais-repas']);
    expect(explorer!.etapes.map((e) => e.numero), [6, 7]);
    expect(explorer.etapes.first.texte(p.situation), startsWith('Ici, vos'));
    expect(_derouler(p), SuiteGuide.premiersPasFinis);

    // Rien ne se rejoue.
    for (final e in [EcranGuide.fil, EcranGuide.profil, EcranGuide.explorer]) {
      expect(p.aOuvrir(e), isNull, reason: e.name);
    }
  });

  test('l’app fermée en route : le fil reprend où il en était', () async {
    const s = SituationGuide(souvenirs: 3, moments: 3, abonnements: 0);
    p.aOuvrir(EcranGuide.profil, situation: s);
    _derouler(p);
    p.aOuvrir(EcranGuide.constellation);
    _derouler(p);

    final relance = PremiersPas(memoire);
    await relance.demarrer('moi');
    relance.apprendre(s);
    expect(_ids(relance.aOuvrir(EcranGuide.explorer)), ['relais-retour']);
    expect(relance.cibleTouchee(), SuiteGuide.fermee);
    expect(_ids(relance.aOuvrir(EcranGuide.profil)), ['relais-personnes']);
  });

  test('une seule visite à la fois', () {
    expect(p.aOuvrir(EcranGuide.importRepas), isNotNull);
    expect(p.aOuvrir(EcranGuide.camera), isNull);
  });

  test('« Passer » ferme la visite de cet écran, pas celles des autres', () {
    p.aOuvrir(EcranGuide.fil);
    p.passer();
    expect(p.visite, isNull);
    expect(memoire.parCompte['moi'], containsAll(['fil-apercu', 'fil-barre']));
    // Le relais n'a pas été vu : il reviendra avec le prochain chapitre.
    expect(memoire.parCompte['moi'], isNot(contains('relais-profil')));
    expect(p.aOuvrir(EcranGuide.fil), isNull);
    expect(_ids(p.aOuvrir(EcranGuide.camera)), [
      'cam-photo',
      'cam-emojis',
      'cam-lieu',
    ]);
  });

  test('« Plus tard » sur un relais : seule cette bulle part', () {
    p.aOuvrir(EcranGuide.fil);
    p.suivant();
    p.suivant();
    expect(p.visite!.etape.id, 'relais-profil');
    p.passer();
    expect(memoire.parCompte['moi'], contains('relais-profil'));
    expect(p.visite, isNull);
  });

  test(
    'un Fil déjà rempli : la bienvenue, puis les gestes d’une publication',
    () {
      const plein = SituationGuide(
        publicationsDuFil: 8,
        publicationsDesAutres: 8,
      );
      final premiere = p.aOuvrir(EcranGuide.fil, situation: plein);
      expect(_ids(premiere), ['fil-barre', 'relais-profil']);
      expect(premiere!.etapes.first.titre(p.situation), 'Bienvenue sur Tabl');
      p.passer();
      expect(_ids(p.aOuvrir(EcranGuide.fil, situation: plein)), [
        'fil-ressenti',
        'fil-reagir',
        'fil-signet',
      ]);
    },
  );

  test('avec des abonnements, le relais des personnes est déjà fait', () {
    p.apprendre(const SituationGuide(abonnements: 3, souvenirs: 2));
    // Le profil a été vu, puis le ciel (chapitre du fil sans barre).
    p.aOuvrir(EcranGuide.profil);
    p.passer();
    p.aOuvrir(EcranGuide.constellation);
    _derouler(p);
    expect(_ids(p.aOuvrir(EcranGuide.profil)), ['relais-explorer']);
  });

  test('sans souvenir, le fil attend avant les personnes', () {
    p.aOuvrir(
      EcranGuide.constellation,
      situation: const SituationGuide(souvenirs: 0),
    );
    _derouler(p);
    expect(p.aOuvrir(EcranGuide.profil), isNotNull); // profil-arrivee
    p.passer();
    expect(p.aOuvrir(EcranGuide.profil), isNull);
  });

  test('la caméra : à l’arrivée, puis à la première photo', () {
    expect(p.aOuvrir(EcranGuide.camera), isNotNull);
    p.passer();
    final photo = p.aOuvrir(
      EcranGuide.camera,
      declencheur: DeclencheurGuide.photo,
      situation: const SituationGuide(profilPrive: true),
    );
    expect(_ids(photo), ['cam-rail', 'cam-audience', 'cam-publier']);
    expect(photo!.etapes[1].texte(p.situation), contains('privé'));
    expect(photo.etapes[2].apercuPour(p.situation), ApercuGuide.moment);
  });

  test('l’Explorer avec des abonnements : la liste et les filtres', () {
    final v = p.aOuvrir(
      EcranGuide.explorer,
      situation: const SituationGuide(
        adressesDesAbonnements: true,
        surMesAdresses: false,
      ),
    );
    // Le profil n'a pas encore été vu : le fil y ramène.
    expect(_ids(v), ['exp-vues', 'exp-liste', 'exp-filtres', 'relais-profil']);
    // Avec des abonnements, la carte n'a plus besoin de son film.
    expect(v!.etapes.first.apercuPour(p.situation), isNull);
  });

  test('retenu pour chaque compte, sur ce téléphone', () async {
    p.aOuvrir(EcranGuide.importRepas);
    p.suivant();
    final ailleurs = PremiersPas(memoire);
    await ailleurs.demarrer('moi');
    expect(ailleurs.aOuvrir(EcranGuide.importRepas), isNull);
    await ailleurs.demarrer('quelquun');
    expect(ailleurs.aOuvrir(EcranGuide.importRepas), isNotNull);
  });

  test('un compte qui arrive ne voit rien de celui d’avant', () async {
    p.apprendre(const SituationGuide(souvenirs: 5));
    p.aOuvrir(EcranGuide.importRepas);
    p.arreter();
    expect(p.visite, isNull);
    expect(p.situation.souvenirs, isNull);
    expect(p.aOuvrir(EcranGuide.fil), isNull);
  });

  group('les paliers', () {
    test('une fois chacun, à partir de ce qu’on avait au départ', () {
      expect(p.palier(restaurants: 0, pays: 0, dire: true), isNull);
      expect(
        p.palier(restaurants: 1, pays: 1, dire: true),
        'Votre couverture a pris vie',
      );
      expect(p.palier(restaurants: 1, pays: 1, dire: true), isNull);
      expect(
        p.palier(restaurants: 3, pays: 1, dire: true),
        'Votre Top 3 est complet',
      );
      expect(
        p.palier(restaurants: 4, pays: 2, dire: true),
        'Un nouveau drapeau sur votre couverture',
      );
      // Retirés puis remis : on ne le redit pas.
      expect(p.palier(restaurants: 0, pays: 0, dire: true), isNull);
      expect(p.palier(restaurants: 4, pays: 2, dire: true), isNull);
    });

    test('un compte qui a déjà ses adresses n’est félicité de rien', () {
      expect(p.palier(restaurants: 40, pays: 6, dire: true), isNull);
      expect(
        p.palier(restaurants: 41, pays: 7, dire: true),
        'Un nouveau drapeau sur votre couverture',
      );
    });

    test('le départ se lit sans rien dire ; un palier attend d’être dit', () {
      expect(p.palier(restaurants: 0, pays: 0, dire: false), isNull);
      expect(p.palier(restaurants: 1, pays: 1, dire: false), isNull);
      expect(
        p.palier(restaurants: 1, pays: 1, dire: true),
        'Votre couverture a pris vie',
      );
    });

    test('tout d’un coup : le plus grand, seul', () {
      expect(p.palier(restaurants: 0, pays: 0, dire: true), isNull);
      expect(
        p.palier(restaurants: 5, pays: 3, dire: true),
        'Votre Top 3 est complet',
      );
      expect(p.palier(restaurants: 5, pays: 3, dire: true), isNull);
    });
  });

  test('« Revoir les explications » rejoue tout', () async {
    p.aOuvrir(EcranGuide.importRepas);
    p.suivant();
    await p.reinitialiser();
    expect(memoire.parCompte['moi'], isEmpty);
    expect(p.aOuvrir(EcranGuide.importRepas), isNotNull);
  });
}
