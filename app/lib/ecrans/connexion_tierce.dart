import 'package:flutter/material.dart';
import 'package:app/services/services.dart';
import 'package:app/widgets/widgets.dart';

import '../navigation/fournisseur_services.dart';
import 'ecran_choix_pseudo.dart';
import 'ecran_principal.dart';

/// « Continuer avec Apple », « Continuer avec Google » : le même geste à
/// l'accueil, à la connexion et à l'inscription. L'écran n'a qu'à griser
/// ses boutons pendant [enCours].
mixin ConnexionTierce<T extends StatefulWidget> on State<T> {
  AuthService get auth => FournisseurServices.of(context).auth;

  /// Une connexion est partie : rien d'autre ne se touche.
  bool enCours = false;

  Future<void> connexionApple() => _connexion(auth.connexionApple);

  Future<void> connexionGoogle() => _connexion(auth.connexionGoogle);

  /// Ce compte Apple ou Google n'a pas encore de profil : il choisit son
  /// pseudo. L'écran de connexion, lui, ne crée pas de compte à la volée.
  void sansProfil(ProfilAConfigurer compte) {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => EcranChoixPseudo(id: compte.id, email: compte.email),
      ),
    );
  }

  Future<void> _connexion(
    Future<ResultatConnexionOAuth?> Function() connexion,
  ) async {
    setState(() => enCours = true);
    ResultatConnexionOAuth? resultat;
    try {
      // `null` : annulée.
      resultat = await connexion();
    } on ErreurAuth catch (e) {
      if (mounted) afficherErreur(context, e.message);
    } catch (_) {
      if (mounted) afficherErreur(context);
    }
    if (!mounted) return;
    setState(() => enCours = false);
    switch (resultat) {
      case null:
        break;
      case ConnexionOAuthReussie(:final utilisateur):
        Navigator.of(
          context,
        ).pushReplacement(EcranPrincipal.route(utilisateur: utilisateur));
      case final ProfilAConfigurer compte:
        sansProfil(compte);
    }
  }
}
