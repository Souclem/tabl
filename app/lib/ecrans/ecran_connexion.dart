import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import 'connexion_tierce.dart';
import '../navigation/transitions.dart';
import 'ecran_accueil.dart';
import 'ecran_inscription.dart';
import 'ecran_mot_de_passe_oublie.dart';
import 'ecran_principal.dart';

import '../l10n/textes.dart';

/// Écran de connexion.
///
/// C'est ici que le métier et le visuel se rencontrent : on demande les
/// règles à `services/`, on affiche avec `widgets/`.
class EcranConnexion extends StatefulWidget {
  const EcranConnexion({super.key});

  @override
  State<EcranConnexion> createState() => _EcranConnexionState();
}

class _EcranConnexionState extends State<EcranConnexion> with ConnexionTierce {
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();

  String? _erreurEmail;
  String? _erreurMotDePasse;
  bool _motDePasseVisible = false;

  @override
  void dispose() {
    _email.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  Future<void> _seConnecter() async {
    // Validation : les règles viennent de services/auth/validation.dart.
    final erreurEmail = Validation.email(_email.text);
    final erreurMotDePasse = Validation.motDePasseRempli(_motDePasse.text);

    setState(() {
      _erreurEmail = erreurEmail;
      _erreurMotDePasse = erreurMotDePasse;
    });

    if (erreurEmail != null || erreurMotDePasse != null) return;

    setState(() => enCours = true);
    try {
      final utilisateur = await auth.connexion(
        email: _email.text.trim(),
        motDePasse: _motDePasse.text,
      );
      if (!mounted) return;
      Navigator.of(
        context,
      ).pushReplacement(EcranPrincipal.route(utilisateur: utilisateur));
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

  void _motDePasseOublie() {
    Navigator.of(
      context,
    ).push(ouvrirFormulaire<void>(EcranMotDePasseOublie(email: _email.text)));
  }

  void _allerVersInscription() {
    Navigator.of(
      context,
    ).pushReplacement(remplacerFormulaire(EcranInscription()));
  }

  /// Pas de profil = pas encore de compte Tabl : la connexion ne crée pas
  /// de compte à la volée (contrairement à l'inscription), on renvoie
  /// explicitement vers l'inscription plutôt que de laisser entrer
  /// quelqu'un qui n'a jamais créé de compte.
  @override
  void sansProfil(ProfilAConfigurer compte) {
    afficherMessage(context, tr.aucunCompteTablNEst);
    _allerVersInscription();
  }

  @override
  Widget build(BuildContext context) {
    return EnveloppeFormulaire(
      titre: tr.bonRetour,
      sousTitre: tr.connecteToiPourRetrouverLes,
      onRetour: () => revenirVersAccueilOuSecours(context),
      children: [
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
          onSoumis: (_) => _seConnecter(),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TablBoutonTexte(
            libelle: tr.motDePasseOublie,
            onPresse: enCours ? null : _motDePasseOublie,
          ),
        ),
        const SizedBox(height: TablTokens.espaceM),
        TablBouton(
          libelle: tr.seConnecterVariante,
          enCours: enCours,
          onPresse: _seConnecter,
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
          question: tr.pasEncoreDeCompte,
          libelleAction: tr.sInscrire,
          onAction: enCours ? null : _allerVersInscription,
        ),
      ],
    );
  }
}
