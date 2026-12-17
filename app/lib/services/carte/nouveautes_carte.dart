import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'carte_des_tables.dart' show joursNouveaute;

/// Les tables nouvelles et les tables vues.
///
/// Une table est nouvelle ([nouvelle]) quand un de mes proches y a mangé
/// depuis que je le suis, jamais avant, et que je ne l'ai pas encore
/// ouverte, pendant [joursNouveaute] jours. C'est la base qui le dit
/// (`LieuCarte.arriveeLe`) : suivre quelqu'un ne rend pas nouveaux tous
/// les restaurants où il était déjà allé (demande du propriétaire,
/// 2026-12-17).
///
/// Ce que j'ai ouvert, le téléphone le retient : « vu » pendant
/// [dureeVu] ([vueRecemment]), et plus jamais nouveau.
class NouveautesCarte {
  NouveautesCarte({DateTime Function()? maintenant})
    : _maintenant = maintenant ?? DateTime.now;

  /// Combien de temps une table ouverte garde « vu ».
  static const dureeVu = Duration(hours: 24);

  static const _cleOuvertes = 'carte_tables_ouvertes';

  final DateTime Function() _maintenant;

  /// Par table, le jour où elle est arrivée sur ma carte ; `null` : elle y
  /// était déjà.
  Map<String, DateTime?> _arrivees = const {};

  /// Par table ouverte, sa dernière ouverture (millisecondes).
  Map<String, int> _ouvertes = {};
  bool _charge = false;

  Future<void> charger() async {
    if (_charge) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final ouvertes = prefs.getString(_cleOuvertes);
      _ouvertes = ouvertes == null
          ? {}
          : {
              for (final e in (jsonDecode(ouvertes) as Map).entries)
                e.key as String: _enMillisecondes(e.value as int),
            };
    } catch (_) {
      // Rien de lisible : on repart de zéro.
    }
    _charge = true;
  }

  /// Les premières versions retenaient un jour (depuis 1970).
  static int _enMillisecondes(int valeur) =>
      valeur < 1000000 ? valeur * Duration.millisecondsPerDay : valeur;

  /// Les tables de ma carte (vue Amis, sans filtre : avec un filtre, les
  /// repas d'avant peuvent manquer, une table connue paraîtrait nouvelle)
  /// et le jour où chacune est arrivée.
  void connaitre(Map<String, DateTime?> arrivees) => _arrivees = arrivees;

  bool nouvelle(String cle) {
    final arrivee = _arrivees[cle];
    if (arrivee == null || _ouvertes.containsKey(cle)) return false;
    return _maintenant().difference(arrivee).inDays < joursNouveaute;
  }

  bool vueRecemment(String cle) {
    final ouverte = _ouvertes[cle];
    return ouverte != null &&
        _maintenant().millisecondsSinceEpoch - ouverte < dureeVu.inMilliseconds;
  }

  /// J'ai ouvert cette table : elle n'est plus nouvelle, et « vu »
  /// pendant [dureeVu]. Rend `true` si ça change ce que montre la carte.
  bool ouvrir(String cle) {
    final dejaVue = vueRecemment(cle);
    _ouvertes[cle] = _maintenant().millisecondsSinceEpoch;
    _enregistrer();
    return !dejaVue;
  }

  Future<void> _enregistrer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cleOuvertes, jsonEncode(_ouvertes));
    } catch (_) {
      // Pas grave : on le saura la prochaine fois.
    }
  }
}
