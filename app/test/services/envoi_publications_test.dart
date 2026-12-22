import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:app/services/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'depot_publication_simule.dart';

/// Un serveur dont le dépôt des photos attend le feu vert du test : de quoi
/// annuler « pendant l'envoi ».
class _DepotLent extends DepotPublicationSimule {
  final feuVert = Completer<void>();
  final depotCommence = Completer<void>();

  @override
  Future<void> deposerPhoto(String chemin, Uint8List octets) async {
    if (!depotCommence.isCompleted) depotCommence.complete();
    await feuVert.future;
    return super.deposerPhoto(chemin, octets);
  }
}

class _FauxRappels implements RappelsSysteme {
  List<RappelBrouillon>? programmes;
  final annules = <String>[];

  @override
  Future<void> remplacer(List<RappelBrouillon> rappels) async =>
      programmes = rappels;

  @override
  Future<void> annuler(String brouillonId) async => annules.add(brouillonId);
}

/// Attend, en temps réel, que [vrai] le devienne (dix secondes au plus) :
/// l'envoi écrit sur le disque, plus lent quand toute la suite tourne.
Future<void> _jusqua(bool Function() vrai) async {
  final montre = Stopwatch()..start();
  while (!vrai() && montre.elapsed < const Duration(seconds: 10)) {
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

void main() {
  late Directory racine;
  late DateTime maintenant;
  late DepotPublicationSimule depot;
  var compteur = 0;

  final midi = DateTime(2026, 11, 8, 12, 30);
  Uint8List octets(int n) => Uint8List.fromList([n, n + 1, n + 2]);

  /// L'app qui s'ouvre : tout est relu depuis le dossier du téléphone, comme
  /// après une fermeture.
  ({BrouillonsLocaux brouillons, FileEnvoi file, EnvoiPublications envois})
  ouvrirApp([DepotPublicationSimule? serveur, RappelsSysteme? rappels]) {
    final brouillons = BrouillonsLocaux(
      racine,
      maintenant: () => maintenant,
      genererId: () => 'id${++compteur}',
    );
    final file = FileEnvoi(racine);
    return (
      brouillons: brouillons,
      file: file,
      envois: EnvoiPublications(
        serveur ?? depot,
        brouillons,
        file,
        maintenant: () => maintenant,
        rappels: rappels,
      ),
    );
  }

  /// Un brouillon complet (lieu, émotion) de [photos] photos.
  Future<Brouillon> brouillonPret(
    BrouillonsLocaux brouillons, {
    int photos = 2,
    bool complet = true,
  }) async {
    var brouillon = await brouillons.ajouterPhoto(
      octets: octets(0),
      priseLe: midi,
    );
    for (var i = 1; i < photos; i++) {
      brouillon = await brouillons.ajouterPhoto(
        octets: octets(i * 10),
        priseLe: midi,
        brouillonId: brouillon.id,
      );
    }
    if (!complet) return brouillon;
    return (await brouillons.mettreAJour(
      brouillon.id,
      (b) => b.copieAvec(
        lieu: () => const LieuRestaurant(nom: 'Chez Marcel', ville: 'Liège'),
        emotion: () => Emotion.coupDeCoeur,
        legende: () => 'Une belle table',
      ),
    ))!;
  }

  /// Ce que l'app a laissé sur le téléphone si elle a été fermée avec cet
  /// envoi à cet état.
  Future<void> laisserEnvoi(
    FileEnvoi file,
    String id,
    EtatEnvoi etat, {
    bool commitLance = false,
    String auteur = 'auteur-1',
  }) => file.ecrire(
    EnvoiPublication(
      brouillonId: id,
      auteurId: auteur,
      etat: etat,
      creeLe: maintenant,
      commitLance: commitLance,
    ),
  );

  /// L'étape 1 déjà faite sur le serveur (photos et ligne `brouillon`).
  Future<void> preparerSurServeur(Brouillon b, BrouillonsLocaux brouillons) =>
      PublicationEnDeuxTemps(depot).preparer(
        DemandePublication(
          id: b.id,
          lieu: const LieuRestaurant(nom: 'Chez Marcel', ville: 'Liège'),
          photos: [
            for (final p in b.photos)
              brouillons.fichierPhoto(b.id, p.id).readAsBytesSync(),
          ],
          emotion: Emotion.coupDeCoeur,
          priseLe: b.priseLe,
        ),
      );

  setUp(() {
    racine = Directory.systemTemp.createTempSync('envois_test');
    maintenant = DateTime(2026, 11, 8, 13);
    depot = DepotPublicationSimule();
    compteur = 0;
  });

  tearDown(() => racine.deleteSync(recursive: true));

  group('envoyer (la cloche)', () {
    test('publie, puis le brouillon local et la file l\'oublient', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      final progression = <(int, int)>[];

      final resultat = await app.envois.envoyer(
        brouillon.id,
        surProgression: (e, t) => progression.add((e, t)),
      );

      expect(resultat.statut, StatutEnvoi.publie);
      expect(depot.lignes[brouillon.id]!['statut'], statutPublie);
      expect(progression.last, (2, 2));
      expect(await app.brouillons.charger(brouillon.id), isNull);
      expect(await app.file.lister(), isEmpty);
    });

    test('la recette part avec un repas chez soi, jamais avec un '
        'restaurant', () async {
      Future<RecetteAEcrire?> envoyerAvecRecette(LieuRestaurant lieu) async {
        final app = ouvrirApp();
        final b = await brouillonPret(app.brouillons);
        await app.brouillons.mettreAJour(
          b.id,
          (b) => b.copieAvec(lieu: () => lieu, recetteTexte: () => 'Tomates'),
        );
        await app.brouillons.ajouterPhotoRecette(b.id, octets(9));
        await app.brouillons.ajouterPhotoRecette(b.id, octets(10));
        expect((await app.envois.envoyer(b.id)).statut, StatutEnvoi.publie);
        return depot.recettes[b.id];
      }

      final chezMoi = await envoyerAvecRecette(
        const LieuRestaurant(
          nom: 'Chez moi',
          ville: '',
          genre: GenreLieu.domicile,
        ),
      );
      expect(chezMoi?.texte, 'Tomates');
      expect(chezMoi?.cheminsPhotos, hasLength(2));
      for (final chemin in chezMoi!.cheminsPhotos) {
        expect(depot.fichiers[chemin], isNotNull);
      }

      final resto = await envoyerAvecRecette(
        const LieuRestaurant(nom: 'Chez Marcel', ville: 'Liège'),
      );
      expect(resto, isNull);
    });

    test('la file est écrite avant le premier envoi', () async {
      final serveur = _DepotLent();
      final app = ouvrirApp(serveur);
      final brouillon = await brouillonPret(app.brouillons);

      final envoi = app.envois.envoyer(brouillon.id);
      await serveur.depotCommence.future;

      final ligne = await app.file.lire(brouillon.id);
      expect(ligne!.etat, EtatEnvoi.enCours);
      expect(ligne.commitLance, isFalse);
      expect(ligne.auteurId, 'auteur-1');
      serveur.feuVert.complete();
      expect((await envoi).statut, StatutEnvoi.publie);
    });

    test(
      'un échec garde le brouillon et attend le choix de l\'auteur',
      () async {
        final app = ouvrirApp();
        final brouillon = await brouillonPret(app.brouillons);
        depot.echecAuRang = 1;

        final resultat = await app.envois.envoyer(brouillon.id);

        expect(resultat.statut, StatutEnvoi.echec);
        expect(resultat.erreur, isNotNull);
        expect(await app.brouillons.charger(brouillon.id), isNotNull);
        final ligne = (await app.file.lire(brouillon.id))!;
        expect(ligne.etat, EtatEnvoi.echec);
        expect(ligne.derniereErreur, contains('réseau coupé'));
        expect(depot.lignes[brouillon.id]?['statut'], isNot(statutPublie));
      },
    );

    test('« Réessayer » reprend avec le même id, sans doublon', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      depot.echecAuRang = 1;
      await app.envois.envoyer(brouillon.id);
      depot.echecAuRang = null;

      final resultat = await app.envois.envoyer(brouillon.id);

      expect(resultat.statut, StatutEnvoi.publie);
      expect(depot.lignes.keys, [brouillon.id]);
      expect(depot.lignes[brouillon.id]!['statut'], statutPublie);
      expect((await app.file.lister()), isEmpty);
    });

    test('un moment que le serveur a déjà publié le dit au résultat', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      await preparerSurServeur(brouillon, app.brouillons);
      depot.lignes[brouillon.id]!['statut'] = statutPublie;

      final resultat = await app.envois.envoyer(brouillon.id);

      expect(resultat.statut, StatutEnvoi.publie);
      expect(resultat.dejaPublie, isTrue);
      expect(await app.brouillons.charger(brouillon.id), isNull);
    });

    test('un envoi normal n\'est pas « déjà publié »', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);

      final resultat = await app.envois.envoyer(brouillon.id);

      expect(resultat.dejaPublie, isFalse);
    });

    test('deux envois simultanés du même brouillon : un seul part', () async {
      final serveur = _DepotLent();
      final app = ouvrirApp(serveur);
      final brouillon = await brouillonPret(app.brouillons);

      final premier = app.envois.envoyer(brouillon.id);
      await serveur.depotCommence.future;
      final second = await app.envois.envoyer(brouillon.id);
      serveur.feuVert.complete();

      expect(second.statut, StatutEnvoi.dejaEnCours);
      expect((await premier).statut, StatutEnvoi.publie);
      expect(serveur.appels.where((a) => a == 'commit'), hasLength(1));
    });

    test('un brouillon sans lieu ni émotion part quand même '
        '(« Publier quand même »)', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons, complet: false);

      final resultat = await app.envois.envoyer(brouillon.id);

      expect(resultat.statut, StatutEnvoi.publie);
      final ligne = depot.lignes[brouillon.id]!;
      expect(ligne['restaurant_id'], isNull);
      expect(ligne['emotion'], isNull);
      expect(await app.file.lister(), isEmpty);
    });

    test('un brouillon disparu : introuvable', () async {
      final app = ouvrirApp();
      final resultat = await app.envois.envoyer('inconnu');
      expect(resultat.statut, StatutEnvoi.introuvable);
    });
  });

  group('commit sans doublon', () {
    test(
      'réponse du commit perdue : « Réessayer » ne publie pas deux fois',
      () async {
        final app = ouvrirApp();
        final brouillon = await brouillonPret(app.brouillons);
        depot.reponsePerdueAuCommit = true;

        final perdu = await app.envois.envoyer(brouillon.id);

        expect(perdu.statut, StatutEnvoi.echec);
        expect(depot.lignes[brouillon.id]!['statut'], statutPublie);
        final ligne = (await app.file.lire(brouillon.id))!;
        expect(ligne.etat, EtatEnvoi.echec);
        expect(ligne.commitLance, isTrue);

        depot.reponsePerdueAuCommit = false;
        depot.appels.clear();
        final resultat = await app.envois.envoyer(brouillon.id);

        expect(resultat.statut, StatutEnvoi.publie);
        expect(depot.lignes, hasLength(1));
        expect(depot.appels, isNot(contains('creer')));
        expect(depot.appels, isNot(contains('commit')));
        expect(depot.appels.where((a) => a.startsWith('depot')), isEmpty);
        expect(await app.brouillons.charger(brouillon.id), isNull);
        expect(await app.file.lister(), isEmpty);
      },
    );

    test(
      'réponse perdue puis app fermée : à l\'ouverture, déjà publié',
      () async {
        var app = ouvrirApp();
        final brouillon = await brouillonPret(app.brouillons);
        depot.reponsePerdueAuCommit = true;
        await app.envois.envoyer(brouillon.id);
        depot.reponsePerdueAuCommit = false;
        depot.appels.clear();

        app = ouvrirApp();
        final resultats = await app.envois.reprendre(auLancement: true);

        expect(resultats.map((r) => r.issue), [IssueReprise.publiee]);
        expect(resultats.single.brouillonId, brouillon.id);
        expect(depot.lignes, hasLength(1));
        expect(depot.lignes[brouillon.id]!['statut'], statutPublie);
        expect(depot.appels, isEmpty);
        expect(await app.brouillons.charger(brouillon.id), isNull);
        expect(await app.file.lister(), isEmpty);
      },
    );

    test(
      'app fermée après l\'ordre de publier : le commit est mené à terme',
      () async {
        var app = ouvrirApp();
        final brouillon = await brouillonPret(app.brouillons);
        await preparerSurServeur(brouillon, app.brouillons);
        await laisserEnvoi(
          app.file,
          brouillon.id,
          EtatEnvoi.enCours,
          commitLance: true,
        );
        depot.appels.clear();

        app = ouvrirApp();
        final resultats = await app.envois.reprendre(auLancement: true);

        expect(resultats.map((r) => r.issue), [IssueReprise.publiee]);
        expect(depot.lignes[brouillon.id]!['statut'], statutPublie);
        expect(depot.lignes, hasLength(1));
        expect(depot.appels, ['commit']);
        expect(await app.brouillons.charger(brouillon.id), isNull);
        expect(await app.file.lister(), isEmpty);
      },
    );

    // statut == null avec commit lancé est ambigu (orpheline nettoyée par un
    // autre téléphone, ou moment publié puis supprimé ailleurs) : dans les deux
    // cas, on garde le brouillon local, l'auteur peut le jeter.
    test(
      'app fermée, commit lancé, ligne serveur disparue : brouillon local gardé',
      () async {
        var app = ouvrirApp();
        final brouillon = await brouillonPret(app.brouillons);
        await preparerSurServeur(brouillon, app.brouillons);
        // Simule l'envoi interrompu après le commit
        await laisserEnvoi(
          app.file,
          brouillon.id,
          EtatEnvoi.enCours,
          commitLance: true,
        );
        // Le serveur a nettoyé l'orpheline après 24h : statut=null
        depot.lignes.remove(brouillon.id);
        depot.fichiers.removeWhere((k, _) => k.startsWith(brouillon.id));
        depot.appels.clear();

        app = ouvrirApp();
        final resultats = await app.envois.reprendre(auLancement: true);

        // Pas de message à l'auteur
        expect(resultats, isEmpty);
        // Le brouillon local est gardé
        expect(await app.brouillons.charger(brouillon.id), isNotNull);
        // La ligne de la file est retirée
        expect(await app.file.lister(), isEmpty);
        // Rien n'a été envoyé au serveur
        expect(depot.appels, isEmpty);
      },
    );
  });

  group('reprise après fermeture', () {
    test(
      'fermée avant le commit : rien n\'est envoyé, brouillon gardé',
      () async {
        var app = ouvrirApp();
        final brouillon = await brouillonPret(app.brouillons);
        await preparerSurServeur(brouillon, app.brouillons);
        await laisserEnvoi(app.file, brouillon.id, EtatEnvoi.enCours);

        app = ouvrirApp();
        final resultats = await app.envois.reprendre(auLancement: true);

        expect(resultats.map((r) => r.issue), [IssueReprise.interrompue]);
        expect(depot.lignes, isEmpty);
        expect(depot.fichiers, isEmpty);
        expect(await app.brouillons.charger(brouillon.id), isNotNull);
        expect(await app.file.lister(), isEmpty);
      },
    );

    test(
      'fermée avant le commit, hors ligne : la ligne attend le réseau',
      () async {
        var app = ouvrirApp();
        final brouillon = await brouillonPret(app.brouillons);
        await preparerSurServeur(brouillon, app.brouillons);
        await laisserEnvoi(app.file, brouillon.id, EtatEnvoi.enCours);
        depot.horsLigne = true;

        app = ouvrirApp();
        expect(await app.envois.reprendre(auLancement: true), isEmpty);
        expect(await app.file.lister(), hasLength(1));

        depot.horsLigne = false;
        app = ouvrirApp();
        final resultats = await app.envois.reprendre(auLancement: true);
        expect(resultats.map((r) => r.issue), [IssueReprise.interrompue]);
        expect(depot.lignes, isEmpty);
      },
    );

    test('à la reprise (même session), la cloche garde la main', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      await preparerSurServeur(brouillon, app.brouillons);
      await laisserEnvoi(app.file, brouillon.id, EtatEnvoi.enCours);
      await laisserEnvoi(app.file, 'autre', EtatEnvoi.echec);

      final resultats = await app.envois.reprendre();

      expect(resultats, isEmpty);
      expect(depot.lignes[brouillon.id]!['statut'], statutBrouillon);
      expect(await app.file.lister(), hasLength(2));
    });

    test(
      'après un échec déjà vu, l\'ouverture nettoie sans rien annoncer',
      () async {
        var app = ouvrirApp();
        final brouillon = await brouillonPret(app.brouillons);
        depot.echecAuRang = 1;
        await app.envois.envoyer(brouillon.id);
        depot.echecAuRang = null;

        app = ouvrirApp();
        final resultats = await app.envois.reprendre(auLancement: true);

        expect(resultats, isEmpty);
        expect(depot.lignes, isEmpty);
        expect(depot.fichiers, isEmpty);
        expect(await app.brouillons.charger(brouillon.id), isNotNull);
        expect(await app.file.lister(), isEmpty);
      },
    );

    test('« Envoyer dès que possible » : repart à l\'ouverture', () async {
      var app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      depot.horsLigne = true;
      expect(
        (await app.envois.envoyer(brouillon.id)).statut,
        StatutEnvoi.echec,
      );
      expect(await app.envois.mettreEnAttente(brouillon.id), isTrue);
      expect((await app.envois.enAttenteDEnvoi()).map((e) => e.brouillonId), [
        brouillon.id,
      ]);

      // Hors ligne à l'ouverture : toujours en attente.
      app = ouvrirApp();
      expect(await app.envois.reprendre(auLancement: true), isEmpty);
      expect(await app.envois.enAttenteDEnvoi(), hasLength(1));
      expect(await app.brouillons.charger(brouillon.id), isNotNull);

      // Le réseau est revenu.
      depot.horsLigne = false;
      app = ouvrirApp();
      final resultats = await app.envois.reprendre(auLancement: true);

      expect(resultats.map((r) => r.issue), [IssueReprise.publiee]);
      expect(depot.lignes[brouillon.id]!['statut'], statutPublie);
      expect(depot.lignes, hasLength(1));
      expect(await app.brouillons.charger(brouillon.id), isNull);
      expect(await app.envois.enAttenteDEnvoi(), isEmpty);
    });

    test('à la reprise de l\'app, la file en attente repart', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      await app.envois.mettreEnAttente(brouillon.id);

      final resultats = await app.envois.reprendre();

      expect(resultats.map((r) => r.issue), [IssueReprise.publiee]);
      expect(depot.lignes[brouillon.id]!['statut'], statutPublie);
    });

    test(
      'envoi en attente, commit lancé, ligne serveur disparue : brouillon local gardé',
      () async {
        var app = ouvrirApp();
        final brouillon = await brouillonPret(app.brouillons);
        await laisserEnvoi(
          app.file,
          brouillon.id,
          EtatEnvoi.enAttente,
          commitLance: true,
        );

        app = ouvrirApp();
        final resultats = await app.envois.reprendre();

        expect(resultats, isEmpty);
        expect(await app.brouillons.charger(brouillon.id), isNotNull);
        expect(await app.file.lister(), isEmpty);
        expect(depot.lignes, isEmpty);
        expect(depot.appels, isEmpty);
      },
    );

    test(
      'envoi en attente, commit passé mais réponse perdue : sans doublon',
      () async {
        var app = ouvrirApp();
        final brouillon = await brouillonPret(app.brouillons);
        depot.reponsePerdueAuCommit = true;
        await app.envois.envoyer(brouillon.id);
        await app.envois.mettreEnAttente(brouillon.id);
        depot.reponsePerdueAuCommit = false;
        depot.appels.clear();

        app = ouvrirApp();
        final resultats = await app.envois.reprendre(auLancement: true);

        expect(resultats.map((r) => r.issue), [IssueReprise.publiee]);
        expect(depot.lignes, hasLength(1));
        expect(depot.appels, isEmpty);
      },
    );

    test(
      'le résultat reste à montrer jusqu\'à ce qu\'on l\'acquitte',
      () async {
        final app = ouvrirApp();
        final brouillon = await brouillonPret(app.brouillons);
        await app.envois.mettreEnAttente(brouillon.id);

        final resultats = await app.envois.reprendre();

        expect(app.envois.aMontrer.value, resultats);
        app.envois.acquitter(resultats.single);
        expect(app.envois.aMontrer.value, isEmpty);
      },
    );

    test('une file d\'un autre compte n\'est pas envoyée', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      await laisserEnvoi(
        app.file,
        brouillon.id,
        EtatEnvoi.enAttente,
        auteur: 'auteur-2',
      );

      expect(await app.envois.reprendre(auLancement: true), isEmpty);
      expect(depot.appels, isEmpty);
      expect(await app.file.lister(), hasLength(1));
      expect(await app.envois.enAttenteDEnvoi(), isEmpty);
    });

    test('sans session, rien ne bouge', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      await app.envois.mettreEnAttente(brouillon.id);
      depot.connecte = false;

      expect(await app.envois.reprendre(auLancement: true), isEmpty);
      expect(depot.appels, isEmpty);
      expect(await app.file.lister(), hasLength(1));
    });

    test('deux reprises simultanées : un seul traitement', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      await app.envois.mettreEnAttente(brouillon.id);

      await Future.wait([app.envois.reprendre(), app.envois.reprendre()]);

      expect(depot.appels.where((a) => a == 'commit'), hasLength(1));
      expect(depot.appels.where((a) => a == 'creer'), hasLength(1));
    });

    test(
      'brouillon local disparu : la ligne et le serveur sont nettoyés',
      () async {
        final app = ouvrirApp();
        final brouillon = await brouillonPret(app.brouillons);
        await preparerSurServeur(brouillon, app.brouillons);
        await app.envois.mettreEnAttente(brouillon.id);
        await app.brouillons.supprimerBrouillon(brouillon.id);

        final resultats = await app.envois.reprendre();

        expect(resultats, isEmpty);
        expect(depot.lignes, isEmpty);
        expect(depot.fichiers, isEmpty);
        expect(await app.file.lister(), isEmpty);
      },
    );
  });

  group('lignes brouillon orphelines du serveur', () {
    test(
      'une ligne que rien ne réclame est supprimée avec ses photos',
      () async {
        final app = ouvrirApp();
        final brouillon = await brouillonPret(app.brouillons);
        await preparerSurServeur(brouillon, app.brouillons);
        depot.lignes[brouillon.id]!['cree_le'] = maintenant.subtract(
          const Duration(hours: 25),
        );

        await app.envois.reprendre(auLancement: true);

        expect(depot.lignes, isEmpty);
        expect(depot.fichiers, isEmpty);
        expect(await app.brouillons.charger(brouillon.id), isNotNull);
      },
    );

    test('un autre téléphone nettoie l\'orpheline après le commit : '
        'le brouillon local du premier est gardé, sans message', () async {
      // Téléphone A : commit lancé, puis l'app est fermée.
      var app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      await preparerSurServeur(brouillon, app.brouillons);
      await laisserEnvoi(
        app.file,
        brouillon.id,
        EtatEnvoi.enCours,
        commitLance: true,
      );
      // Le serveur ne voit qu'une ligne `brouillon` vieille de 25 h.
      depot.lignes[brouillon.id]!['cree_le'] = maintenant.subtract(
        const Duration(hours: 25),
      );

      // Téléphone B (même auteur, autre dossier local, aucune file) : sa
      // reprise voit une orpheline que personne ne réclame et la supprime.
      final racineB = Directory.systemTemp.createTempSync('envois_test_b');
      addTearDown(() => racineB.deleteSync(recursive: true));
      final brouillonsB = BrouillonsLocaux(
        racineB,
        maintenant: () => maintenant,
      );
      final appB = EnvoiPublications(
        depot,
        brouillonsB,
        FileEnvoi(racineB),
        maintenant: () => maintenant,
      );
      expect(await appB.reprendre(auLancement: true), isEmpty);
      expect(depot.lignes, isEmpty);

      // Téléphone A rouvre.
      app = ouvrirApp();
      final resultats = await app.envois.reprendre(auLancement: true);

      expect(resultats, isEmpty);
      expect(await app.brouillons.charger(brouillon.id), isNotNull);
      expect(await app.file.lister(), isEmpty);
      expect(depot.lignes, isEmpty);
    });

    test(
      'trop récente (autre téléphone en train de publier) : gardée',
      () async {
        final app = ouvrirApp();
        final brouillon = await brouillonPret(app.brouillons);
        await preparerSurServeur(brouillon, app.brouillons);
        depot.lignes[brouillon.id]!['cree_le'] = maintenant.subtract(
          const Duration(hours: 1),
        );

        await app.envois.reprendre(auLancement: true);

        expect(depot.lignes, hasLength(1));
      },
    );

    test('une ligne que la file réclame n\'est pas touchée', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      await preparerSurServeur(brouillon, app.brouillons);
      depot.lignes[brouillon.id]!['cree_le'] = maintenant.subtract(
        const Duration(days: 3),
      );
      await laisserEnvoi(app.file, brouillon.id, EtatEnvoi.echec);

      await app.envois.reprendre();

      expect(depot.lignes, hasLength(1));
    });

    test('une ligne déjà publiée n\'est jamais un orphelin', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      await preparerSurServeur(brouillon, app.brouillons);
      await PublicationEnDeuxTemps(depot).valider(brouillon.id);
      depot.lignes[brouillon.id]!['cree_le'] = maintenant.subtract(
        const Duration(days: 3),
      );

      await app.envois.reprendre(auLancement: true);

      expect(depot.lignes[brouillon.id]!['statut'], statutPublie);
    });
  });

  group('garder en brouillon', () {
    test('défait le serveur, garde le brouillon local', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      depot.echecAuRang = 1;
      await app.envois.envoyer(brouillon.id);

      expect(await app.envois.garderEnBrouillon(brouillon.id), isTrue);

      expect(depot.lignes, isEmpty);
      expect(depot.fichiers, isEmpty);
      expect(await app.file.lister(), isEmpty);
      expect(await app.brouillons.charger(brouillon.id), isNotNull);
    });

    test(
      'hors ligne, la suppression du serveur est gardée pour plus tard',
      () async {
        final app = ouvrirApp();
        final brouillon = await brouillonPret(app.brouillons);
        depot.echecAuRang = 1;
        await app.envois.envoyer(brouillon.id);
        depot.echecAuRang = null;
        // Le brouillon serveur existe (la ligne est écrite après les photos,
        // on la fabrique ici).
        await preparerSurServeur(brouillon, app.brouillons);
        depot.horsLigne = true;

        expect(await app.envois.garderEnBrouillon(brouillon.id), isTrue);
        expect(
          (await app.file.lire(brouillon.id))!.etat,
          EtatEnvoi.aAbandonner,
        );
        expect(depot.lignes, hasLength(1));

        depot.horsLigne = false;
        expect(await app.envois.reprendre(), isEmpty);

        expect(depot.lignes, isEmpty);
        expect(depot.fichiers, isEmpty);
        expect(await app.file.lister(), isEmpty);
        expect(await app.brouillons.charger(brouillon.id), isNotNull);
      },
    );

    test('pendant l\'envoi : arrêté avant le commit', () async {
      final serveur = _DepotLent();
      final app = ouvrirApp(serveur);
      final brouillon = await brouillonPret(app.brouillons);

      final envoi = app.envois.envoyer(brouillon.id);
      await serveur.depotCommence.future;
      final annulation = app.envois.garderEnBrouillon(brouillon.id);
      serveur.feuVert.complete();

      expect((await envoi).statut, StatutEnvoi.annule);
      expect(await annulation, isTrue);
      expect(serveur.appels, isNot(contains('commit')));
      expect(serveur.lignes, isEmpty);
      expect(serveur.fichiers, isEmpty);
      expect(await app.file.lister(), isEmpty);
      expect(await app.brouillons.charger(brouillon.id), isNotNull);
    });

    test('un moment déjà publié reste publié', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      await preparerSurServeur(brouillon, app.brouillons);
      await PublicationEnDeuxTemps(depot).valider(brouillon.id);

      expect(await app.envois.garderEnBrouillon(brouillon.id), isFalse);

      expect(depot.lignes[brouillon.id]!['statut'], statutPublie);
      expect(await app.brouillons.charger(brouillon.id), isNull);
    });
  });

  group('envoi suspendu (detacher)', () {
    test('libère « Garder en brouillon » sans attendre l\'envoi', () async {
      final serveur = _DepotLent();
      final app = ouvrirApp(serveur);
      final brouillon = await brouillonPret(app.brouillons);

      final envoi = app.envois.envoyer(brouillon.id);
      await serveur.depotCommence.future;
      final garde = app.envois.garderEnBrouillon(brouillon.id);
      await app.envois.detacher(brouillon.id);

      expect(await garde, isTrue);
      expect(await app.brouillons.charger(brouillon.id), isNotNull);

      serveur.feuVert.complete();
      expect((await envoi).statut, StatutEnvoi.annule);
      expect(serveur.appels, isNot(contains('commit')));
      expect(await app.brouillons.charger(brouillon.id), isNotNull);
    });

    test('la file passe en échec, le brouillon est intact', () async {
      final serveur = _DepotLent();
      final app = ouvrirApp(serveur);
      final brouillon = await brouillonPret(app.brouillons);

      final envoi = app.envois.envoyer(brouillon.id);
      await serveur.depotCommence.future;
      await app.envois.detacher(brouillon.id);

      expect((await app.file.lire(brouillon.id))!.etat, EtatEnvoi.echec);
      expect(await app.brouillons.charger(brouillon.id), isNotNull);
      serveur.feuVert.complete();
      await envoi;
    });

    test('« Réessayer » repart malgré l\'ancien essai, qui s\'arrête sans '
        'commit', () async {
      final serveur = _DepotLent();
      final app = ouvrirApp(serveur);
      final brouillon = await brouillonPret(app.brouillons);

      final ancien = app.envois.envoyer(brouillon.id);
      await serveur.depotCommence.future;
      await app.envois.detacher(brouillon.id);
      final nouveau = app.envois.envoyer(brouillon.id);
      serveur.feuVert.complete();

      expect((await nouveau).statut, StatutEnvoi.publie);
      expect((await ancien).statut, StatutEnvoi.annule);
      expect(
        serveur.appels.where((a) => a == 'commit'),
        hasLength(1),
        reason: 'un seul commit : jamais deux moments',
      );
      expect(serveur.lignes[brouillon.id]!['statut'], statutPublie);
    });

    test('sans envoi en cours : sans effet', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      await app.envois.detacher(brouillon.id);
      expect(await app.file.lire(brouillon.id), isNull);
    });
  });

  group('etatReel (retour d\'arrière-plan)', () {
    test('un envoi tourne : en cours', () async {
      final serveur = _DepotLent();
      final app = ouvrirApp(serveur);
      final brouillon = await brouillonPret(app.brouillons);

      final envoi = app.envois.envoyer(brouillon.id);
      await serveur.depotCommence.future;

      expect(await app.envois.etatReel(brouillon.id), EtatReel.enCours);
      serveur.feuVert.complete();
      await envoi;
    });

    test('envoi laissé en cours, plus rien ne tourne : coupé', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      await laisserEnvoi(app.file, brouillon.id, EtatEnvoi.enCours);

      expect(await app.envois.etatReel(brouillon.id), EtatReel.coupe);
      expect(await app.brouillons.charger(brouillon.id), isNotNull);
    });

    test('la file attend le choix de l\'auteur : échec', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      await laisserEnvoi(app.file, brouillon.id, EtatEnvoi.echec);

      expect(await app.envois.etatReel(brouillon.id), EtatReel.echec);
    });

    test('publié sur le serveur : publié, le brouillon local oublié', () async {
      final app = ouvrirApp();
      final brouillon = await brouillonPret(app.brouillons);
      await laisserEnvoi(app.file, brouillon.id, EtatEnvoi.enCours);
      await preparerSurServeur(brouillon, app.brouillons);
      await PublicationEnDeuxTemps(depot).valider(brouillon.id);

      expect(await app.envois.etatReel(brouillon.id), EtatReel.publie);
      expect(await app.brouillons.charger(brouillon.id), isNull);
      expect(await app.file.lire(brouillon.id), isNull);
    });

    test('brouillon disparu, rien de publié : introuvable', () async {
      final app = ouvrirApp();
      expect(await app.envois.etatReel('inconnu'), EtatReel.introuvable);
    });
  });

  group('FileEnvoi', () {
    test('relue telle quelle, la plus ancienne d\'abord', () async {
      final file = FileEnvoi(racine);
      await file.ecrire(
        EnvoiPublication(
          brouillonId: 'b',
          auteurId: 'a',
          etat: EtatEnvoi.enAttente,
          creeLe: DateTime(2026, 11, 8, 14),
          commitLance: true,
          tentatives: 3,
          derniereErreur: 'hors ligne',
        ),
      );
      await file.ecrire(
        EnvoiPublication(
          brouillonId: 'a',
          auteurId: 'a',
          etat: EtatEnvoi.echec,
          creeLe: DateTime(2026, 11, 8, 13),
        ),
      );

      final relues = await FileEnvoi(racine).lister();

      expect(relues.map((e) => e.brouillonId), ['a', 'b']);
      final b = relues.last;
      expect(b.etat, EtatEnvoi.enAttente);
      expect(b.commitLance, isTrue);
      expect(b.tentatives, 3);
      expect(b.derniereErreur, 'hors ligne');
      expect(b.creeLe, DateTime(2026, 11, 8, 14));
    });

    test('un fichier illisible est ignoré', () async {
      final file = FileEnvoi(racine);
      await laisserEnvoi(file, 'ok', EtatEnvoi.enAttente);
      File(
        '${racine.path}/envois/casse.json',
      ).writeAsStringSync('{pas du json');

      expect((await file.lister()).map((e) => e.brouillonId), ['ok']);
    });
  });

  group('rappels de brouillon', () {
    test('en arrière-plan : les brouillons à reprendre, pas ceux confiés à '
        'la file', () async {
      final rappels = _FauxRappels();
      final app = ouvrirApp(null, rappels);
      final libre = await brouillonPret(app.brouillons);
      final confie = await brouillonPret(app.brouillons);
      await app.envois.mettreEnAttente(confie.id);

      await app.envois.programmerRappels();
      expect(rappels.annules, [confie.id]);
      expect({for (final r in rappels.programmes!) r.brouillonId}, {libre.id});
      expect(rappels.programmes, hasLength(2));

      await app.envois.retirerRappels();
      expect(rappels.programmes, isEmpty);
    });

    test('publié : ses rappels sont retirés', () async {
      final rappels = _FauxRappels();
      final app = ouvrirApp(null, rappels);
      final brouillon = await brouillonPret(app.brouillons);

      final resultat = await app.envois.envoyer(brouillon.id);
      expect(resultat.estPublie, isTrue);

      // Les ordres de rappels passent dans l'ordre : celui-ci suit les
      // annulations (au départ de l'envoi, puis une fois publié).
      await app.envois.programmerRappels();
      expect(rappels.annules, [brouillon.id, brouillon.id]);
      expect(rappels.programmes, isEmpty);
    });
  });

  group('ReprisePublications', () {
    testWidgets('programme les rappels en partant, les retire au retour', (
      tester,
    ) async {
      final rappels = _FauxRappels();
      final app = await tester.runAsync(() async {
        final app = ouvrirApp(null, rappels);
        await brouillonPret(app.brouillons);
        return app;
      });
      final reprise = ReprisePublications(app!.envois);
      addTearDown(reprise.arreter);

      Future<void> passer(AppLifecycleState etat) => tester.runAsync(() async {
        TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(etat);
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });

      await tester.runAsync(() async {
        reprise.demarrer();
        await Future<void>.delayed(const Duration(milliseconds: 200));
      });
      expect(rappels.programmes, isEmpty);

      await passer(AppLifecycleState.inactive);
      expect(rappels.programmes, hasLength(2));

      await passer(AppLifecycleState.resumed);
      expect(rappels.programmes, isEmpty);
    });

    testWidgets('relance la file à l\'ouverture et à chaque reprise', (
      tester,
    ) async {
      final app = await tester.runAsync(() async {
        final app = ouvrirApp();
        final b = await brouillonPret(app.brouillons);
        await app.envois.mettreEnAttente(b.id);
        return (app: app, id: b.id);
      });
      final reprise = ReprisePublications(app!.app.envois);
      addTearDown(reprise.arreter);

      await tester.runAsync(() async {
        reprise.demarrer();
        await _jusqua(() => depot.lignes[app.id]?['statut'] == statutPublie);
      });
      expect(depot.lignes[app.id]!['statut'], statutPublie);

      // Un nouveau brouillon en attente part à la reprise de l'app.
      final suivant = await tester.runAsync(() async {
        final b = await brouillonPret(app.app.brouillons);
        await app.app.envois.mettreEnAttente(b.id);
        return b.id;
      });
      expect(depot.lignes.containsKey(suivant), isFalse);
      await tester.runAsync(() async {
        TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await _jusqua(() => depot.lignes[suivant]?['statut'] == statutPublie);
      });
      expect(depot.lignes[suivant]!['statut'], statutPublie);
    });
  });
}
