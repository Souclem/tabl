import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'ecran_accueil.dart';

import '../l10n/textes.dart';

/// Une étape statique du parcours de présentation.
class _DonneesEtape {
  const _DonneesEtape({
    required this.titre,
    required this.texte,
    required this.icone,
  });

  final String titre;
  final String texte;
  final IconData icone;
}

/// Les 5 étapes du parcours, dans l'ordre attendu (voir `data-model.md`).
List<_DonneesEtape> get _etapes => [
  _DonneesEtape(
    titre: tr.bienvenue,
    texte: tr.tablCEstLeCarnet,
    icone: Icons.waving_hand_outlined,
  ),
  _DonneesEtape(
    titre: tr.profil,
    texte: tr.tonProfilGardeUneTrace,
    icone: Icons.person_outline_rounded,
  ),
  _DonneesEtape(
    titre: tr.feed,
    texte: tr.suisCeQueTesAmis,
    icone: Icons.dynamic_feed_outlined,
  ),
  _DonneesEtape(
    titre: tr.reseauPriveEntreAmis,
    texte: tr.tablEstPriveParDefaut,
    icone: Icons.lock_outline_rounded,
  ),
  _DonneesEtape(
    titre: tr.publicationDUnSouvenir,
    texte: tr.immortaliseUneTableUnPlat,
    icone: Icons.photo_camera_outlined,
  ),
];

/// Écran de présentation affiché à la toute première ouverture de l'app.
///
/// Orchestre les 5 étapes de `widgets/etape_onboarding.dart` : progression
/// par swipe uniquement, jusqu'au bouton "Commencer" de la dernière étape,
/// qui amène à l'écran d'accueil et marque le parcours comme vu
/// (FR-006/FR-009).
class EcranOnboarding extends StatefulWidget {
  const EcranOnboarding({super.key, required this.etatOnboarding});
  final EtatOnboarding etatOnboarding;

  @override
  State<EcranOnboarding> createState() => _EcranOnboardingState();
}

class _EcranOnboardingState extends State<EcranOnboarding> {
  final _controleur = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controleur.dispose();
    super.dispose();
  }

  Future<void> _terminerOnboarding() async {
    await widget.etatOnboarding.marquerOnboardingVu();
    if (!mounted) return;
    // `push`, pas `pushReplacement` : l'accueil garde l'onboarding en
    // dessous, pour que son bouton retour puisse y revenir. Le parcours
    // ne réapparaîtra pas pour autant au prochain lancement, puisque
    // `marquerOnboardingVu` est déjà passé (voir EcranDemarrage).
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => EcranAccueil()));
    // L'onboarding reste vivant sous l'accueil : sans ça, un retour
    // arrière rejoue la dernière étape vue plutôt que de repartir de
    // « Bienvenue ».
    if (!mounted) return;
    _controleur.jumpToPage(0);
    setState(() => _index = 0);
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Scaffold(
      backgroundColor: c.fond,
      body: TablColonne(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _controleur,
                  itemCount: _etapes.length,
                  onPageChanged: (index) => setState(() => _index = index),
                  itemBuilder: (context, index) {
                    final etape = _etapes[index];
                    final derniereEtape = index == _etapes.length - 1;
                    return EtapeOnboarding(
                      titre: etape.titre,
                      texte: etape.texte,
                      icone: etape.icone,
                      onPasser: derniereEtape ? _terminerOnboarding : null,
                      libellePasser: tr.commencer,
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: TablTokens.espaceL),
                child: TablIndicateurPage(total: _etapes.length, index: _index),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
