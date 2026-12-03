import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('une info est sûre', () {
    bool sure(int oui, int sur) => infoSure(CompteInfo(oui: oui, sur: sur));

    test('jamais à moins de trois personnes, même toutes d\'accord', () {
      expect(sure(1, 1), isFalse);
      expect(sure(2, 2), isFalse);
      expect(sure(3, 3), isTrue);
      expect(personnesMinimum, 3);
    });

    test('la part demandée reste faible : on ne coche que ce qu\'on a '
        'remarqué', () {
      expect(sure(5, 10), isTrue);
      expect(sure(5, 20), isTrue);
      expect(sure(15, 100), isTrue);
      expect(sure(120, 1000), isTrue);
    });

    test('quelques erreurs parmi beaucoup de réponses ne passent pas', () {
      expect(sure(5, 30), isFalse);
      expect(sure(8, 100), isFalse);
      // L'exemple du propriétaire : 50 se trompent, 1 000 ont répondu.
      expect(sure(50, 1000), isFalse);
    });

    test('une erreur qui a des conséquences demande plus', () {
      bool sensible(int oui, int sur) =>
          infoSure(CompteInfo(oui: oui, sur: sur), sensible: true);
      expect(sensible(2, 2), isFalse);
      expect(sensible(5, 10), isTrue);
      expect(sensible(5, 20), isFalse);
      expect(sensible(150, 1000), isFalse);
      expect(InfoRestaurant.sansGluten.sensible, isTrue);
      expect(InfoRestaurant.entreeSansMarche.sensible, isTrue);
      expect(InfoRestaurant.terrasse.sensible, isFalse);
    });

    test('personne à qui on l\'a demandé', () => expect(sure(0, 0), isFalse));
  });

  group('les infos affichées', () {
    test('la plus sûre d\'abord, et par combien de personnes', () {
      final labels = labelsFiche(
        const ComptesInfos(
          cases: {
            InfoRestaurant.parking: CompteInfo(oui: 5, sur: 20),
            InfoRestaurant.terrasse: CompteInfo(oui: 18, sur: 20),
            InfoRestaurant.vegan: CompteInfo(oui: 2, sur: 2),
          },
        ),
      );
      expect([for (final l in labels) l.cle], ['terrasse', 'parking']);
    });

    test('calme ou animé, jamais les deux', () {
      final labels = labelsFiche(
        const ComptesInfos(
          cases: {
            InfoRestaurant.calme: CompteInfo(oui: 5, sur: 20),
            InfoRestaurant.anime: CompteInfo(oui: 12, sur: 20),
          },
        ),
      );
      expect([for (final l in labels) l.cle], ['anime']);
    });

    test('le prix : la tranche du milieu, dès trois réponses', () {
      int? prix(Map<int, int> prix) => prixFiche(ComptesInfos(prix: prix));
      expect(prix({2: 2}), isNull);
      expect(prix({2: 3}), 2);
      // Une réponse farfelue ne la déplace pas.
      expect(prix({2: 4, 4: 1}), 2);
      expect(prix({1: 1, 3: 4}), 3);
    });

    test('chaque info a son icône, sauf halal et casher', () {
      final sans = [
        for (final i in InfoRestaurant.values)
          if (iconeInfoFiche(i.name) == null) i,
      ];
      expect(sans, [InfoRestaurant.halal, InfoRestaurant.casher]);
    });
  });

  group('le formulaire', () {
    test('les cases de la visite, sinon les plus utiles', () {
      expect(infosDAbord({}).titre, 'Les plus utiles');
      expect(
        infosDAbord({ContexteVisite.amoureux, ContexteVisite.seul}).infos,
        // « Calme » vaut pour les deux, une seule fois.
        [InfoRestaurant.calme, InfoRestaurant.romantique],
      );
    });

    test('toutes les infos finissent par se montrer, une seule fois', () {
      for (final contextes in [
        <ContexteVisite>{},
        {ContexteVisite.enfants},
        ContexteVisite.values.toSet(),
      ]) {
        final montrees = [
          ...infosABoire,
          ...infosDAbord(contextes).infos,
          for (final g in autresInfos(contextes)) ...g.infos,
          ...infosAuMenu,
        ];
        expect(montrees.toSet(), InfoRestaurant.values.toSet());
        expect(montrees, hasLength(InfoRestaurant.values.length));
      }
    });

    test('qui n\'a rien coché ne pèse pas contre les cases', () {
      const reponse = ReponseInfos(
        prix: 2,
        montrees: {InfoRestaurant.terrasse, InfoRestaurant.parking},
      );
      expect(reponse.aEnvoyer.montrees, isEmpty);
      expect(reponse.aEnvoyer.prix, 2);
    });

    test('ce qui est coché a été montré', () {
      const reponse = ReponseInfos(
        montrees: {InfoRestaurant.terrasse},
        vues: {InfoRestaurant.parking},
      );
      expect(reponse.aEnvoyer.montrees, {
        InfoRestaurant.terrasse,
        InfoRestaurant.parking,
      });
    });

    test('demandé une fois, puis après une nouvelle visite', () {
      bool demande(DateTime? derniere, [DateTime? repondu]) => demanderInfos(
        maDerniere: derniere,
        reponse: repondu == null ? null : ReponseInfos(reponduLe: repondu),
      );
      expect(demande(null), isFalse);
      expect(demande(DateTime(2026, 11, 3)), isTrue);
      expect(
        demande(DateTime(2026, 11, 3, 20), DateTime(2026, 11, 3)),
        isFalse,
      );
      expect(demande(DateTime(2026, 11, 3), DateTime(2026, 11, 5)), isFalse);
      expect(demande(DateTime(2026, 11, 9), DateTime(2026, 11, 5)), isTrue);
    });
  });

  group('la place dans toute l\'app', () {
    PlaceRestaurant place(int rang, int jusqua, int total) => PlaceRestaurant(
      personneId: 'a',
      moi: false,
      rang: rang,
      jusqua: jusqua,
      total: total,
    );

    test('le plus petit palier où elle tient', () {
      expect(topPlace(place(10, 10, 1000)), 'Top 1 %');
      expect(topPlace(place(11, 11, 1000)), 'Top 2 %');
      expect(topPlace(place(50, 50, 1000)), 'Top 5 %');
      expect(topPlace(place(51, 51, 1000)), 'Top 10 %');
      expect(topPlace(place(200, 200, 1000)), 'Top 20 %');
      expect(topPlace(place(201, 201, 1000)), isNull);
    });

    test('mille ex æquo à la première place ne sont pas « Top 1 % »', () {
      expect(topPlace(place(1, 1000, 1000)), isNull);
      expect(place(1, 1000, 1000).ditQuelqueChose, isFalse);
      expect(place(1, 1, 1000).ditQuelqueChose, isTrue);
    });

    test('peu de monde : un palier ne se gagne pas tout seul', () {
      expect(topPlace(place(1, 1, 1)), isNull);
      expect(topPlace(place(1, 1, 4)), isNull);
      expect(topPlace(place(1, 1, 5)), 'Top 20 %');
    });

    test('écrite en français', () {
      expect(rangLisible(1), '1er');
      expect(rangLisible(65), '65e');
      expect(rangLisible(48210), '48 210e');
      expect(nombreLisible(1234567), '1 234 567');
      expect(nombreLisible(999), '999');
    });
  });

  group('la fiabilité (décision du 2026-12-02)', () {
    test(
      'contestée : trois « Pas d\'accord » et la moitié des avis francs',
      () {
        const base = CompteInfo(oui: 12, sur: 20);
        expect(infoSure(base), isTrue);
        // Deux seulement : jamais contestée, même à égalité.
        expect(contestee(const CompteInfo(oui: 2, sur: 4, contre: 2)), isFalse);
        // Trois, mais peu parmi beaucoup de oui.
        expect(infoSure(const CompteInfo(oui: 12, sur: 20, contre: 3)), isTrue);
        // Autant de « Pas d'accord » que de oui : retirée.
        expect(
          infoSure(const CompteInfo(oui: 12, sur: 30, contre: 12)),
          isFalse,
        );
      },
    );

    test('trois menteurs repérés ne suffisent pas : il faut trois personnes '
        'fiables', () {
      expect(infoSure(const CompteInfo(oui: 3, sur: 3)), isTrue);
      expect(
        infoSure(const CompteInfo(oui: 3, sur: 3, ouiFiables: 2)),
        isFalse,
      );
      expect(const CompteInfo(oui: 4, sur: 9).ouiFiables, 4);
    });

    test('chaque réponse pèse sa fiabilité', () {
      // Trois oui, dont un menteur qui pèse 0,4 : la part pesée baisse.
      const peses = CompteInfo(oui: 3, sur: 20, ouiPoids: 2.4, surPoids: 20);
      expect(
        partSure(peses),
        lessThan(partSure(const CompteInfo(oui: 3, sur: 20))),
      );
      // Des « Pas d'accord » de gens fiables contestent plus vite.
      expect(
        contestee(
          const CompteInfo(
            oui: 4,
            sur: 10,
            contre: 3,
            ouiPoids: 2,
            contrePoids: 3.6,
          ),
        ),
        isTrue,
      );
      expect(contestee(const CompteInfo(oui: 4, sur: 10, contre: 3)), isFalse);
    });

    test('« Je confirme », « Pas d\'accord », puis retirer', () {
      const avant = ReponseInfos(
        prix: 2,
        montrees: {InfoRestaurant.parking, InfoRestaurant.terrasse},
        vues: {InfoRestaurant.terrasse},
      );
      expect(monAvis(avant, InfoRestaurant.terrasse), AvisInfo.confirme);
      expect(monAvis(avant, InfoRestaurant.parking), isNull);

      final contre = avecAvis(
        avant,
        InfoRestaurant.terrasse,
        AvisInfo.pasDAccord,
      );
      expect(contre.vues, isEmpty);
      expect(contre.contre, {InfoRestaurant.terrasse});
      expect(contre.prix, 2);
      expect(monAvis(contre, InfoRestaurant.terrasse), AvisInfo.pasDAccord);
      // Rien coché, mais un « Pas d'accord » : il part, seul.
      expect(contre.aEnvoyer.montrees, {InfoRestaurant.terrasse});
      expect(contre.aEnvoyer.contre, {InfoRestaurant.terrasse});

      final confirme = avecAvis(
        null,
        InfoRestaurant.parking,
        AvisInfo.confirme,
      );
      expect(confirme.vues, {InfoRestaurant.parking});
      expect(confirme.montrees, {InfoRestaurant.parking});

      final retire = avecAvis(contre, InfoRestaurant.terrasse, null);
      expect(retire.contre, isEmpty);
      expect(retire.montrees, {InfoRestaurant.parking});
      expect(retire.aEnvoyer.montrees, isEmpty);
    });

    test('on ne donne son avis qu\'après avoir dit ce qu\'on a vu', () {
      final visite = DateTime(2026, 11, 20);
      expect(peutDonnerSonAvis(maDerniere: null), isFalse);
      expect(peutDonnerSonAvis(maDerniere: visite), isFalse);
      expect(
        peutDonnerSonAvis(maDerniere: visite, formulaireFini: true),
        isTrue,
      );
      expect(
        peutDonnerSonAvis(
          maDerniere: visite,
          reponse: ReponseInfos(prix: 2, reponduLe: DateTime(2026, 11, 21)),
        ),
        isTrue,
      );
      expect(messageAvis(AvisInfo.confirme), 'Merci, c\'est confirmé');
      expect(messageAvis(AvisInfo.pasDAccord), 'Merci, c\'est noté');
    });
  });
}
