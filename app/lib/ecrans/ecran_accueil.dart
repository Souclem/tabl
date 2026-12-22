import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'connexion_tierce.dart';
import '../navigation/transitions.dart';
import 'ecran_connexion.dart';
import 'ecran_inscription.dart';

import '../l10n/textes.dart';

/// Écran d'accueil affiché à l'issue de la présentation : le point d'entrée
/// unique vers la création de compte (Apple, Google ou e-mail) ou vers la
/// connexion, pour qui a déjà un compte.
class EcranAccueil extends StatefulWidget {
  const EcranAccueil({super.key});

  /// Route standard vers l'accueil, la même pour tous les écrans qui y
  /// reviennent (voir [revenirVersAccueilOuSecours]).
  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const EcranAccueil());

  @override
  State<EcranAccueil> createState() => _EcranAccueilState();
}

/// Bouton retour défensif standard des écrans atteints depuis l'accueil :
/// dépile s'il y a quelque chose en dessous (l'accueil, normalement),
/// sinon y retourne en le recréant (voir [revenirOuSecours]).
void revenirVersAccueilOuSecours(BuildContext context) {
  revenirOuSecours(
    context,
    () => Navigator.of(context).pushReplacement(EcranAccueil.route()),
  );
}

class _EcranAccueilState extends State<EcranAccueil>
    with SingleTickerProviderStateMixin, ConnexionTierce {
  late final AnimationController _entree = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void dispose() {
    _entree.dispose();
    super.dispose();
  }

  void _allerVersInscription() {
    Navigator.of(context).push(ouvrirFormulaire(EcranInscription()));
  }

  void _allerVersConnexion() {
    Navigator.of(context).push(ouvrirFormulaire(EcranConnexion()));
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return Scaffold(
      body: TablFondHeros(
        child: TablColonne(
          child: SafeArea(
            child: Stack(
              children: [
                // Un grand texte sur un petit écran : tout défile, et les
                // espaces s'ouvrent seulement quand il y a de la place.
                LayoutBuilder(
                  builder: (context, contraintes) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: contraintes.maxHeight,
                      ),
                      child: IntrinsicHeight(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: TablTokens.margeFeuille,
                          ),
                          child: Column(
                            children: [
                              const Spacer(flex: 3),
                              TablEntreeEchelonnee(
                                controleur: _entree,
                                debut: 0,
                                fin: 0.55,
                                depart: const Offset(0, -0.15),
                                child: Column(
                                  children: [
                                    TablLogo(grand: true),
                                    SizedBox(height: TablTokens.espaceM),
                                    SizedBox(
                                      width: 40,
                                      child: Divider(color: c.bordFin),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: TablTokens.espaceL),
                              TablEntreeEchelonnee(
                                controleur: _entree,
                                debut: 0.15,
                                fin: 0.7,
                                depart: const Offset(0, 0.15),
                                child: Text.rich(
                                  TextSpan(
                                    style: c.corps.copyWith(
                                      fontSize: 19,
                                      height: 1.4,
                                    ),
                                    children: [
                                      TextSpan(
                                        text: tr.partagezLesBonnesAdressesAvec,
                                      ),
                                      TextSpan(
                                        text:
                                            tr.lesPersonnesQuiComptentVraiment,
                                        style: TextStyle(color: c.accentTexte),
                                      ),
                                    ],
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const Spacer(flex: 4),
                              TablEntreeEchelonnee(
                                controleur: _entree,
                                debut: 0.35,
                                fin: 0.9,
                                depart: const Offset(0, 0.2),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    TablBoutonsAuthTierce(
                                      styleApple: TablBoutonSocialStyle.clair,
                                      styleGoogle: TablBoutonSocialStyle.sombre,
                                      avecApple: connexionAppleProposee,
                                      onPresseApple: enCours
                                          ? null
                                          : connexionApple,
                                      onPresseGoogle: enCours
                                          ? null
                                          : connexionGoogle,
                                    ),
                                    const SizedBox(height: TablTokens.espaceM),
                                    TablBoutonSocial(
                                      libelle: tr.creerUnCompteAvecUn,
                                      icone: Icons.mail_outline_rounded,
                                      style:
                                          TablBoutonSocialStyle.contourAccent,
                                      onPresse: enCours
                                          ? null
                                          : _allerVersInscription,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: TablTokens.espaceXl),
                              TablEntreeEchelonnee(
                                controleur: _entree,
                                debut: 0.55,
                                fin: 1,
                                child: Column(
                                  children: [
                                    TablSeparateurTexte(
                                      texte: tr.dejaMembre,
                                      espacementLettres: 1.2,
                                    ),
                                    const SizedBox(height: TablTokens.espaceM),
                                    TablBoutonTexte(
                                      libelle: tr.seConnecter,
                                      onPresse: _allerVersConnexion,
                                    ),
                                    const SizedBox(height: TablTokens.espaceL),
                                    TablPhraseAvecLiens(
                                      texte: tr.enContinuantVousAcceptezNos,
                                      liens: LiensLegaux.dansUnePhrase,
                                      style: c.detail,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: TablTokens.espaceM),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Rien à faire du bouton retour si l'accueil est déjà la
                // racine de la navigation : un fallback vide laisserait une
                // flèche visible mais durablement inerte, un faux espoir de
                // sortie. On ne l'affiche que s'il y a réellement quelque
                // chose en dessous.
                if (Navigator.of(context).canPop())
                  // Au même endroit que dans les formulaires : centré dans une
                  // barre de la hauteur d'un en-tête.
                  Positioned(
                    top: (TablTokens.hauteurEntete - TablTokens.tailleRond) / 2,
                    left: TablTokens.margeFeuille,
                    child: TablBoutonRetour(
                      onPresse: () => Navigator.of(context).pop(),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
