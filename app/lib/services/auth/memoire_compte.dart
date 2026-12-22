import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../souvenirs/suivi_publication.dart' show estErreurReseau;
import 'utilisateur.dart';

/// Le compte connecté tel qu'on l'a lu la dernière fois (son pseudo, sa
/// photo) : l'app s'ouvre dessus sans attendre le réseau, et même sans
/// réseau.
abstract interface class MemoireCompte {
  Future<Utilisateur?> lire(String id);
  Future<void> retenir(Utilisateur utilisateur);
  Future<void> oublier();
}

class MemoireComptePreferences implements MemoireCompte {
  static const String _cle = 'compte_connecte';

  @override
  Future<Utilisateur?> lire(String id) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final texte = prefs.getString(_cle);
      if (texte == null) return null;
      final json = jsonDecode(texte);
      if (json is! Map || json['id'] != id) return null;
      final pseudo = json['pseudo'];
      if (pseudo is! String || pseudo.isEmpty) return null;
      return Utilisateur(
        id: id,
        email: '${json['email'] ?? ''}',
        pseudo: pseudo,
        photoUrl: json['photo'] as String?,
      );
    } catch (e) {
      debugPrint('MemoireCompte : lecture : $e');
      return null;
    }
  }

  @override
  Future<void> retenir(Utilisateur utilisateur) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _cle,
        jsonEncode({
          'id': utilisateur.id,
          'email': utilisateur.email,
          'pseudo': utilisateur.pseudo,
          'photo': utilisateur.photoUrl,
        }),
      );
    } catch (e) {
      debugPrint('MemoireCompte : écriture : $e');
    }
  }

  @override
  Future<void> oublier() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cle);
    } catch (e) {
      debugPrint('MemoireCompte : effacer : $e');
    }
  }
}

/// Qui est connecté, au lancement de l'app, quand une session est gardée
/// sur le téléphone ([id], [email], [pseudoDeSecours] : ce que la session
/// en sait).
///
/// - Le compte déjà connu ([memoire]) : l'app s'ouvre aussitôt dessus ;
///   son profil se relit derrière ([lireProfil]).
/// - Sinon, on attend le profil. Sans réseau, l'app s'ouvre quand même,
///   sur ce que la session en sait : **le réseau qui manque ne ferme
///   jamais la session** (il déconnectait tout le monde hors ligne).
/// - Seul un refus de la base ([estDefinitif] : profil introuvable,
///   session refusée) ferme la session ([fermerSession]).
Future<Utilisateur?> ouvrirCompte({
  required String id,
  required String email,
  required String? pseudoDeSecours,
  required MemoireCompte memoire,
  required Future<Utilisateur> Function() lireProfil,
  required Future<void> Function() fermerSession,
  required bool Function(Object erreur) estDefinitif,
}) async {
  Future<Utilisateur> relire() async {
    final utilisateur = await lireProfil();
    await memoire.retenir(utilisateur);
    return utilisateur;
  }

  final connu = await memoire.lire(id);
  if (connu != null) {
    unawaited(
      relire().then<void>(
        (_) {},
        onError: (Object e) async {
          debugPrint('ouvrirCompte : relecture : $e');
          if (!estErreurReseau(e) && estDefinitif(e)) {
            await memoire.oublier();
            await fermerSession();
          }
        },
      ),
    );
    return connu;
  }
  try {
    return await relire();
  } catch (e) {
    if (estErreurReseau(e)) {
      final local = email.split('@').first;
      return Utilisateur(
        id: id,
        email: email,
        pseudo: (pseudoDeSecours?.isNotEmpty ?? false)
            ? pseudoDeSecours!
            : local,
      );
    }
    // Session locale obsolète (compte supprimé côté serveur, projet
    // Supabase réinitialisé…) : on la ferme pour retomber proprement sur
    // l'écran de connexion plutôt que de bloquer le démarrage.
    debugPrint('ouvrirCompte : $e');
    try {
      await fermerSession();
    } catch (fin) {
      debugPrint('ouvrirCompte : fermeture : $fin');
    }
    return null;
  }
}
