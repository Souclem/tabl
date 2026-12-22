import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/transitions.dart';

/// Les moments d'un profil affichés comme dans le Feed, ouverts sur celui
/// qu'on a touché dans la grille ([depart]) : au-dessus, les plus
/// récents ; dessous, les plus anciens, dans l'ordre de la grille
/// ([moments]). La page arrive de la droite et repart en glissant vers la
/// droite, de n'importe où (`ouvrirEnGlissant`), ou par la flèche.
///
/// Elle n'a pas de liste à elle : à chaque [changements], chaque moment
/// est relu dans celles du profil ([aJour]) et dessiné par lui
/// ([publication]) — réagir, commenter, enregistrer passent par ses
/// actions et s'affichent ici aussitôt.
Future<void> ouvrirPagePublications(
  BuildContext context, {
  required List<SouvenirFeed> moments,
  required String depart,
  required Listenable changements,
  required SouvenirFeed Function(SouvenirFeed) aJour,
  required Widget Function(SouvenirFeed) publication,
}) => Navigator.of(context).push(
  ouvrirEnGlissant(
    (_) => _PagePublications(
      moments: moments,
      depart: depart,
      changements: changements,
      aJour: aJour,
      publication: publication,
    ),
  ),
);

class _PagePublications extends StatelessWidget {
  const _PagePublications({
    required this.moments,
    required this.depart,
    required this.changements,
    required this.aJour,
    required this.publication,
  });

  final List<SouvenirFeed> moments;
  final String depart;
  final Listenable changements;
  final SouvenirFeed Function(SouvenirFeed) aJour;
  final Widget Function(SouvenirFeed) publication;

  /// Le moment touché ouvre la page en haut de l'écran ; ceux d'avant
  /// s'empilent au-dessus de lui, sans rien mesurer.
  static const _cleDepart = ValueKey('depart');

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    final i = moments.indexWhere((s) => s.id == depart);
    final avant = i <= 0 ? const <SouvenirFeed>[] : moments.sublist(0, i);
    final apres = i <= 0 ? moments : moments.sublist(i);
    return Scaffold(
      backgroundColor: c.fond,
      body: TablColonne(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  TablTokens.margeEcran,
                  TablTokens.espaceS,
                  TablTokens.margeEcran,
                  TablTokens.espaceS,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: TablBoutonRetour(
                    onPresse: () => Navigator.of(context).maybePop(),
                  ),
                ),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: changements,
                  builder: (context, _) => CustomScrollView(
                    center: _cleDepart,
                    slivers: [
                      // Au-dessus du point de départ : le plus proche d'abord.
                      SliverList.builder(
                        itemCount: avant.length,
                        itemBuilder: (_, k) =>
                            publication(aJour(avant[avant.length - 1 - k])),
                      ),
                      SliverList.builder(
                        key: _cleDepart,
                        itemCount: apres.length,
                        itemBuilder: (_, k) => publication(aJour(apres[k])),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height:
                              MediaQuery.paddingOf(context).bottom +
                              TablTokens.espaceL,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
