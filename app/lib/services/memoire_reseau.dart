import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Les fonctions de la base qui ne font que lire (déclarées `stable` dans
/// leur migration) : leur réponse peut être gardée, et resservie sans
/// réseau. Une fonction qui écrit n'y est jamais : resservie hors ligne,
/// elle ferait croire à un geste enregistré. Toute fonction appelée par
/// l'app est classée ici ou dans [fonctionsQuiEcrivent]
/// (`test/architecture/fonctions_hors_ligne_test.dart`).
const fonctionsDeLecture = {
  'adresses_de_liste',
  'classement_restaurant',
  'compteurs_profil',
  'decouverte_restaurant',
  'fil_du_reseau',
  'infos_du_restaurant',
  'lieux_carte',
  'lieux_proches',
  'lieux_reseau_etendu',
  'lieux_zone',
  'listes_masquees',
  'mes_notifications',
  'mes_notifications_vues_le',
  'moments_ou_tague',
  'moments_reseau_etendu',
  'nombre_de_nouveautes',
  'progression_disponibilite',
  'rechercher_lieux',
  'restaurants_de_mes_abonnements',
  'resultats_disponibilite',
  'suggestions_amis',
};

/// Les fonctions de la base qui écrivent : jamais gardées.
const fonctionsQuiEcrivent = {'enregistrer_appareil'};

/// Une réponse de la base gardée sur le téléphone.
class ReponseGardee {
  const ReponseGardee({
    required this.statut,
    required this.entetes,
    required this.corps,
    required this.lueLe,
  });

  final int statut;
  final Map<String, String> entetes;
  final Uint8List corps;
  final DateTime lueLe;

  Map<String, Object?> versJson() => {
    's': statut,
    'h': entetes,
    'b': base64Encode(corps),
    't': lueLe.toUtc().toIso8601String(),
  };

  static ReponseGardee? depuisJson(Object? json) {
    if (json is! Map) return null;
    final statut = json['s'];
    final entetes = json['h'];
    final corps = json['b'];
    final lueLe = DateTime.tryParse('${json['t']}');
    if (statut is! int || entetes is! Map || corps is! String) return null;
    if (lueLe == null) return null;
    return ReponseGardee(
      statut: statut,
      entetes: entetes.map((k, v) => MapEntry('$k', '$v')),
      corps: base64Decode(corps),
      lueLe: lueLe,
    );
  }

  /// La réponse telle que le SDK l'attend, pour [requete].
  http.StreamedResponse enReponse(http.BaseRequest requete) =>
      http.StreamedResponse(
        Stream.value(corps),
        statut,
        contentLength: corps.length,
        request: requete,
        headers: entetes,
      );
}

/// Les lectures récentes de la base (le Fil, un profil, une fiche, une
/// liste, les notifications, la carte…), gardées sur le téléphone
/// [duree] au plus : sans réseau, l'app les remontre au lieu d'une page
/// vide, comme Instagram. Une lecture n'en sert que si le réseau manque ;
/// avec lui, la base répond toujours.
///
/// Dans le cache de l'app (que le système peut vider), par compte : la
/// clé contient le compte, un autre compte n'y trouve rien, et
/// [toutEffacer] vide tout à la déconnexion. Au-delà de [maxEntrees], les
/// plus anciennes partent.
class MemoireReseau {
  MemoireReseau({
    required Future<Directory?> Function() dossier,
    this.duree = const Duration(days: 7),
    this.maxEntrees = 800,
    DateTime Function()? maintenant,
  }) : _dossierDe = dossier,
       _maintenant = maintenant ?? DateTime.now;

  final Future<Directory?> Function() _dossierDe;
  final DateTime Function() _maintenant;

  /// L'âge au-delà duquel une lecture n'est plus remontrée.
  final Duration duree;

  /// Le nombre de lectures gardées au plus.
  final int maxEntrees;

  Future<Directory?>? _dossier;
  int _ecrituresDepuisMenage = 0;

  Future<File?> _fichier(String cle) async {
    final dossier = await (_dossier ??= _dossierDe());
    if (dossier == null) return null;
    return File('${dossier.path}/$cle');
  }

  /// L'heure de son horloge : celle d'une lecture qu'on garde.
  DateTime maintenant() => _maintenant();

  /// Y a-t-il une lecture récente pour [cle] ?
  Future<bool> connait(String cle) async => (await lire(cle)) != null;

  /// La dernière réponse gardée pour [cle], si elle a moins de [duree].
  Future<ReponseGardee?> lire(String cle) async {
    try {
      final fichier = await _fichier(cle);
      if (fichier == null || !await fichier.exists()) return null;
      final gardee = ReponseGardee.depuisJson(
        jsonDecode(await fichier.readAsString()),
      );
      if (gardee == null) return null;
      if (_maintenant().difference(gardee.lueLe) > duree) return null;
      return gardee;
    } catch (e) {
      debugPrint('MemoireReseau : lecture : $e');
      return null;
    }
  }

  /// Les écritures pas encore finies : on ne les attend pas pour
  /// répondre, mais [toutEffacer] les attend (sinon une écriture tardive
  /// laissait un fichier au compte suivant).
  final _enCours = <Future<void>>{};

  /// Quand toutes les écritures commencées sont finies.
  Future<void> get ecrituresFinies => Future.wait(_enCours.toList());

  /// [reponse] vient d'arriver pour [cle] : elle remplace la précédente.
  Future<void> garder(String cle, ReponseGardee reponse) {
    final ecriture = _garder(cle, reponse);
    _enCours.add(ecriture);
    return ecriture.whenComplete(() => _enCours.remove(ecriture));
  }

  Future<void> _garder(String cle, ReponseGardee reponse) async {
    try {
      final fichier = await _fichier(cle);
      if (fichier == null) return;
      await fichier.create(recursive: true);
      await fichier.writeAsString(jsonEncode(reponse.versJson()), flush: true);
      if (++_ecrituresDepuisMenage >= 50) {
        _ecrituresDepuisMenage = 0;
        await _menage(fichier.parent);
      }
    } catch (e) {
      debugPrint('MemoireReseau : écriture : $e');
    }
  }

  /// Retire ce qui est trop vieux, puis les plus anciennes au-delà de
  /// [maxEntrees].
  Future<void> _menage(Directory dossier) async {
    final fichiers = <(File, DateTime)>[];
    await for (final f in dossier.list()) {
      if (f is File) fichiers.add((f, await f.lastModified()));
    }
    fichiers.sort((a, b) => b.$2.compareTo(a.$2));
    final limite = _maintenant().subtract(duree);
    for (var i = 0; i < fichiers.length; i++) {
      final (fichier, modifie) = fichiers[i];
      if (i >= maxEntrees || modifie.isBefore(limite)) {
        await fichier.delete();
      }
    }
  }

  /// Tout oublier : à la déconnexion, rien ne reste pour le compte suivant.
  Future<void> toutEffacer() async {
    await ecrituresFinies;
    try {
      final dossier = await (_dossier ??= _dossierDe());
      if (dossier != null && await dossier.exists()) {
        await dossier.delete(recursive: true);
      }
    } catch (e) {
      debugPrint('MemoireReseau : effacer : $e');
    }
  }
}

/// La clé d'une lecture de la base que l'on peut garder, ou `null` : une
/// écriture, la connexion, une fonction Edge, une requête sans compte.
/// Une lecture d'une table (`GET`, `HEAD`), une fonction de
/// [fonctionsDeLecture], ou des liens signés vers des photos. La clé
/// tient compte du compte, de l'adresse, du corps et des en-têtes qui
/// changent la réponse (la plage lue, le décompte).
String? cleDeLecture(http.BaseRequest requete) {
  final chemin = requete.url.path;
  final methode = requete.method.toUpperCase();
  final lecture = switch (methode) {
    'GET' || 'HEAD' => chemin.contains('/rest/v1/'),
    'POST' =>
      fonctionsDeLecture.contains(_fonctionDe(chemin)) ||
          chemin.contains('/storage/v1/object/sign/'),
    _ => false,
  };
  if (!lecture) return null;
  final compte = compteDuJeton(requete.headers['Authorization']);
  if (compte == null) return null;
  final corps = requete is http.Request ? requete.bodyBytes : const <int>[];
  final entetes = [
    for (final nom in const [
      'Range',
      'Range-Unit',
      'Prefer',
      'Accept',
      'Accept-Profile',
    ])
      '$nom=${_entete(requete, nom) ?? ''}',
  ].join('&');
  final empreinte = sha256.convert([
    ...utf8.encode('$compte\n$methode\n${requete.url}\n$entetes\n'),
    ...corps,
  ]);
  return empreinte.toString();
}

String? _fonctionDe(String chemin) {
  const debut = '/rest/v1/rpc/';
  final i = chemin.indexOf(debut);
  return i < 0 ? null : chemin.substring(i + debut.length);
}

String? _entete(http.BaseRequest requete, String nom) {
  final bas = nom.toLowerCase();
  for (final e in requete.headers.entries) {
    if (e.key.toLowerCase() == bas) return e.value;
  }
  return null;
}

/// Le compte d'un jeton de connexion (`Bearer …`), lu sans le vérifier
/// (la base le vérifie) ; `null` sans compte (la clé publique seule).
String? compteDuJeton(String? autorisation) {
  if (autorisation == null || !autorisation.startsWith('Bearer ')) return null;
  final parties = autorisation.substring(7).split('.');
  if (parties.length != 3) return null;
  try {
    final charge = jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parties[1]))),
    );
    if (charge is! Map) return null;
    final sub = charge['sub'];
    return sub is String && sub.isNotEmpty ? sub : null;
  } catch (_) {
    return null;
  }
}

/// Le réseau répond-il ? [sansReseau] passe à `true` dès qu'une requête
/// n'a pas trouvé le réseau, et revient à `false` à la première réponse.
/// L'app le dit (« Aucune connexion internet ») et, en attendant,
/// remontre ce qu'elle a gardé ([MemoireReseau]).
class EtatReseau {
  final sansReseau = ValueNotifier<bool>(false);

  /// Combien de fois ce téléphone a écrit dans une table depuis son
  /// lancement : ce qu'un écran a lu avant une écriture est peut-être
  /// faux ; tant que le nombre ne bouge pas, inutile de le relire.
  int get ecritures => _ecritures;
  int _ecritures = 0;

  void ecriture() => _ecritures++;

  void echec() => sansReseau.value = true;

  void reussite() => sansReseau.value = false;
}
