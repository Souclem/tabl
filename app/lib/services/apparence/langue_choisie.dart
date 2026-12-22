import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/textes.dart';

/// La langue choisie dans les Réglages ; `null` : celle du téléphone.
///
/// Elle est au compte ([LangueDuCompte]) : on la retrouve sur un autre
/// téléphone. Une copie reste sur l'appareil ([MemoireLangue]) : l'app
/// s'ouvre dans la bonne langue avant d'être connectée, et sans réseau.
class LangueChoisie extends ValueNotifier<Locale?> {
  LangueChoisie(super.langue, {this._memoire, this._compte});

  /// Celle de l'appareil tout de suite ; celle du compte à chaque session
  /// qui s'ouvre (au lancement, à la connexion), sans la faire attendre.
  static Future<LangueChoisie> ouvrir({
    required MemoireLangue memoire,
    required LangueDuCompte compte,
  }) async {
    final choisie = LangueChoisie(
      (await memoire.lire()).langue,
      memoire: memoire,
      compte: compte,
    );
    choisie._sessions = compte.sessions.listen(
      (_) => unawaited(choisie.suivreLeCompte()),
    );
    return choisie;
  }

  final MemoireLangue? _memoire;
  final LangueDuCompte? _compte;
  StreamSubscription<void>? _sessions;

  /// Dans les Réglages : l'app change aussitôt, le compte suit. Sans
  /// réseau, il suivra à la prochaine session.
  Future<void> choisir(Locale? langue) async {
    value = langue;
    final moi = _compte?.id;
    await _memoire?.ecrire(langue, aEnvoyerPour: moi);
    if (moi != null) await _envoyer(langue);
  }

  /// La langue du compte connecté, choisie peut-être sur un autre
  /// téléphone. Un choix d'ici qui n'a pas encore pu partir passe d'abord.
  @visibleForTesting
  Future<void> suivreLeCompte() async {
    final moi = _compte?.id;
    if (moi == null) return;
    if ((await _memoire?.lire())?.aEnvoyerPour == moi) return _envoyer(value);
    final Locale? sienne;
    try {
      sienne = await _compte!.lire();
    } catch (e) {
      // Pas de réseau : celle de l'appareil reste.
      debugPrint('LangueChoisie: lire : $e');
      return;
    }
    // Pendant la lecture, un autre compte, ou un choix dans les Réglages.
    if (_compte.id != moi) return;
    if ((await _memoire?.lire())?.aEnvoyerPour == moi) return;
    await _memoire?.ecrire(sienne);
    value = sienne;
  }

  Future<void> _envoyer(Locale? langue) async {
    try {
      await _compte!.ecrire(langue);
      // Un autre choix a pu être fait entre-temps : il a son envoi à lui.
      if (value == langue) await _memoire?.ecrire(langue);
    } catch (e) {
      debugPrint('LangueChoisie: envoyer : $e');
    }
  }

  @override
  void dispose() {
    _sessions?.cancel();
    super.dispose();
  }
}

/// La langue gardée au compte connecté (table `preferences`, que lui seul
/// lit).
abstract interface class LangueDuCompte {
  /// Le compte connecté ; `null` : personne.
  String? get id;

  /// Une session s'ouvre : restaurée au lancement, ou une connexion.
  Stream<void> get sessions;

  /// `null` : jamais choisie, ou « comme le téléphone ».
  Future<Locale?> lire();

  Future<void> ecrire(Locale? langue);
}

/// La copie sur l'appareil : la langue, et le compte à qui elle reste à
/// envoyer (`null` : c'est fait).
abstract interface class MemoireLangue {
  Future<({Locale? langue, String? aEnvoyerPour})> lire();

  Future<void> ecrire(Locale? langue, {String? aEnvoyerPour});
}

/// [MemoireLangue] via `shared_preferences`.
class MemoireLanguePreferences implements MemoireLangue {
  static const String _cle = 'langue';
  static const String _cleAEnvoyer = 'langue_a_envoyer_pour';

  @override
  Future<({Locale? langue, String? aEnvoyerPour})> lire() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (
        langue: langueDepuisCode(prefs.getString(_cle)),
        aEnvoyerPour: prefs.getString(_cleAEnvoyer),
      );
    } catch (_) {
      return (langue: null, aEnvoyerPour: null);
    }
  }

  @override
  Future<void> ecrire(Locale? langue, {String? aEnvoyerPour}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final (cle, valeur) in [
        (_cle, langue?.languageCode),
        (_cleAEnvoyer, aEnvoyerPour),
      ]) {
        valeur == null
            ? await prefs.remove(cle)
            : await prefs.setString(cle, valeur);
      }
    } catch (_) {
      // Pas de stockage : le choix vaut pour cette ouverture de l'app.
    }
  }
}
