import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'connexion_tierce.dart';
import '../navigation/transitions.dart';
import 'ecran_accueil.dart';
import 'ecran_attente_confirmation.dart';
import 'ecran_connexion.dart';
import 'ecran_principal.dart';

import '../l10n/textes.dart';

/// Écran de création de compte.
class EcranInscription extends StatefulWidget {
  const EcranInscription({super.key});

  @override
  State<EcranInscription> createState() => _EcranInscriptionState();
}

class _EcranInscriptionState extends State<EcranInscription>
    with ConnexionTierce {
  final _pseudo = TextEditingController();
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  final _confirmationMotDePasse = TextEditingController();

  String? _erreurPseudo;
  String? _erreurEmail;
  String? _erreurMotDePasse;
  String? _erreurConfirmation;
  String? _erreurAge;
  bool _motDePasseVisible = false;
  bool _ageConfirme = false;

  @override
  void dispose() {
    _pseudo.dispose();
    _email.dispose();
    _motDePasse.dispose();
    _confirmationMotDePasse.dispose();
    super.dispose();
  }

  Future<void> _sInscrire() async {
    final erreurPseudo = Validation.pseudo(_pseudo.text);
    final erreurEmail = Validation.email(_email.text);
    final erreurMotDePasse = Validation.motDePasse(_motDePasse.text);
    final erreurConfirmation = Validation.confirmationMotDePasse(
      _motDePasse.text,
      _confirmationMotDePasse.text,
    );

    final erreurAge = Validation.age(confirme: _ageConfirme);

    setState(() {
      _erreurPseudo = erreurPseudo;
      _erreurEmail = erreurEmail;
      _erreurMotDePasse = erreurMotDePasse;
      _erreurConfirmation = erreurConfirmation;
      _erreurAge = erreurAge;
    });

    final valide =
        erreurPseudo == null &&
        erreurEmail == null &&
        erreurMotDePasse == null &&
        erreurConfirmation == null &&
        erreurAge == null;
    if (!valide) return;

    setState(() => enCours = true);
    try {
      final email = _email.text.trim();
      final motDePasse = _motDePasse.text;
      final resultat = await auth.inscription(
        email: email,
        motDePasse: motDePasse,
        pseudo: _pseudo.text.trim(),
      );
      if (!mounted) return;
      switch (resultat) {
        case InscriptionReussie(:final utilisateur):
          Navigator.of(
            context,
          ).pushReplacement(EcranPrincipal.route(utilisateur: utilisateur));
        case InscriptionEnAttenteConfirmation():
          Navigator.of(context).pushReplacement(
            MaterialPageRoute<void>(
              builder: (_) => EcranAttenteConfirmation(
                email: email,
                motDePasse: motDePasse,
              ),
            ),
          );
      }
    } on ErreurAuth catch (e) {
      if (!mounted) return;
      afficherErreur(context, e.message);
    } catch (_) {
      // Réseau, serveur... : pas une ErreurAuth, mais l'utilisateur doit
      // quand même être prévenu plutôt que de voir le bouton s'arrêter
      // sans explication.
      if (!mounted) return;
      afficherErreur(context);
    } finally {
      if (mounted) setState(() => enCours = false);
    }
  }

  void _allerVersConnexion() {
    Navigator.of(
      context,
    ).pushReplacement(remplacerFormulaire(EcranConnexion()));
  }

  @override
  Widget build(BuildContext context) {
    final c = TablCouleurs.of(context);
    return EnveloppeFormulaire(
      titre: tr.creerUnCompte,
      sousTitre: tr.tablEstPriveParDefaut,
      onRetour: () => revenirVersAccueilOuSecours(context),
      children: [
        TablChampTexte(
          libelle: tr.nomDUtilisateur,
          controleur: _pseudo,
          longueurMax: Validation.longueurMaxPseudo,
          indication: 'camille',
          erreur: _erreurPseudo,
          actionClavier: TextInputAction.next,
          iconePrefixe: Icons.person_outline_rounded,
          actif: !enCours,
          onChanged: (_) {
            if (_erreurPseudo != null) setState(() => _erreurPseudo = null);
          },
        ),
        const SizedBox(height: TablTokens.espaceL),
        TablChampTexte(
          libelle: tr.eMail,
          controleur: _email,
          longueurMax: null,
          indication: tr.emailExemple,
          erreur: _erreurEmail,
          typeClavier: TextInputType.emailAddress,
          actionClavier: TextInputAction.next,
          iconePrefixe: Icons.mail_outline_rounded,
          actif: !enCours,
          onChanged: (_) {
            if (_erreurEmail != null) setState(() => _erreurEmail = null);
          },
        ),
        const SizedBox(height: TablTokens.espaceL),
        TablChampMotDePasse(
          libelle: tr.motDePasse,
          controleur: _motDePasse,
          indication: tr.longueurMinMotDePasse(
            Validation.longueurMinMotDePasse,
          ),
          erreur: _erreurMotDePasse,
          visible: _motDePasseVisible,
          onToggleVisible: () =>
              setState(() => _motDePasseVisible = !_motDePasseVisible),
          actif: !enCours,
          onChanged: (_) {
            if (_erreurMotDePasse != null) {
              setState(() => _erreurMotDePasse = null);
            }
          },
        ),
        const SizedBox(height: TablTokens.espaceL),
        TablChampMotDePasse(
          libelle: tr.confirmerLeMotDePasse,
          controleur: _confirmationMotDePasse,
          erreur: _erreurConfirmation,
          visible: _motDePasseVisible,
          onToggleVisible: () =>
              setState(() => _motDePasseVisible = !_motDePasseVisible),
          actif: !enCours,
          onChanged: (_) {
            if (_erreurConfirmation != null) {
              setState(() => _erreurConfirmation = null);
            }
          },
          onSoumis: (_) => _sInscrire(),
        ),
        const SizedBox(height: TablTokens.espaceM),
        TablCaseACocher(
          libelle: tr.jAiAuMoinsAge(Validation.ageMinimum),
          cochee: _ageConfirme,
          erreur: _erreurAge,
          actif: !enCours,
          onChange: (v) => setState(() {
            _ageConfirme = v;
            _erreurAge = null;
          }),
        ),
        const SizedBox(height: TablTokens.espaceL),
        TablBouton(
          libelle: tr.creerMonCompte,
          enCours: enCours,
          onPresse: _sInscrire,
        ),
        const SizedBox(height: TablTokens.espaceL),
        TablSeparateurTexte(texte: tr.ou),
        const SizedBox(height: TablTokens.espaceL),
        TablBoutonsAuthTierce(
          avecApple: connexionAppleProposee,
          onPresseApple: enCours ? null : connexionApple,
          onPresseGoogle: enCours ? null : connexionGoogle,
        ),
        const SizedBox(height: TablTokens.espaceL),
        TablLienBasDePage(
          question: tr.dejaUnCompte,
          libelleAction: tr.seConnecterVariante,
          onAction: enCours ? null : _allerVersConnexion,
        ),
        const SizedBox(height: TablTokens.espaceM),
        TablPhraseAvecLiens(
          texte: tr.enCreantUnCompteVous,
          liens: LiensLegaux.dansUnePhrase,
          style: c.detail,
        ),
      ],
    );
  }
}
