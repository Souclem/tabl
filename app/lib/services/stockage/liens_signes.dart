import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../souvenirs/brouillon_local.dart' show ecrireJsonAtomique, lireJson;
import 'photos_legeres.dart';

/// Validité d'un lien signé vers une photo d'un bucket privé.
const dureeLienSigne = Duration(days: 7);

/// Un lien gardé en mémoire n'est redonné que s'il vaut encore au moins
/// ce temps : l'écran qui le reçoit peut rester ouvert des jours.
const margeLienSigne = Duration(days: 3);

/// Les adresses affichables des photos des buckets privés (`souvenirs`,
/// `instants`) : chemin dans le bucket → lien signé. Un chemin que la
/// base refuse de signer est absent du résultat.
///
/// Un écran garde ses données tant que l'app reste ouverte, parfois des
/// jours en arrière-plan. Avec des liens d'une heure, une photo sortie
/// du cache d'images ne se rechargeait plus (400, « "exp" claim
/// timestamp check failed ») et restait vide. D'où des liens d'une
/// semaine, jamais redonnés quand ils valent moins de [margeLienSigne].
///
/// Gardés en mémoire, ils gardent aussi la même adresse d'un chargement
/// à l'autre : le cache d'images de Flutter reconnaît une photo déjà
/// vue, elle n'est ni retéléchargée ni redécodée.
///
/// Gardés aussi sur le téléphone ([MemoireLiens]) : sans ça, chaque
/// ouverture de l'app redemandait la permission de toutes les photos du
/// Fil, la demande la plus chère du lancement pour la base (0,4 à 1,8 s,
/// 2026-12-17). Une photo se signe maintenant une fois tous les quatre
/// jours.
///
/// Le revers : un lien donné reste valable jusqu'à sa fin, même si
/// l'auteur rend ensuite sa publication privée. Il ne vit que dans
/// l'app de quelqu'un qui avait le droit de la voir, et une publication
/// qu'on ne voit plus n'est plus rendue par la base : son lien ne sert
/// plus.
Future<Map<String, String>> liensSignes(
  SupabaseClient client,
  String bucket,
  Iterable<String> chemins,
) async {
  // Un autre compte sur le téléphone : il repart de zéro.
  await _memoire.pour(client.auth.currentUser?.id);

  // Compté avant la demande : la fin retenue n'est jamais plus tard
  // que la vraie.
  final maintenant = DateTime.now();
  final (:connus, :aSigner) = _memoire.trier(bucket, chemins, maintenant);
  if (aSigner.isEmpty) return connus;

  final resultats = await client.storage
      .from(bucket)
      .createSignedUrlsResult(aSigner, dureeLienSigne.inSeconds);
  final expireLe = maintenant.add(dureeLienSigne);
  for (final resultat in resultats) {
    switch (resultat) {
      case SignedUrlSuccess(:final path, :final signedUrl):
        _memoire.retenir(bucket, path, signedUrl, expireLe);
        connus[path] = signedUrl;
      // Une miniature absente (une photo d'avant les miniatures) est
      // retenue comme un lien : sinon chaque chargement la redemandait,
      // et la signature ne s'évitait plus jamais.
      case SignedUrlFailure(:final path) when path.endsWith(suffixeVignette):
        _memoire.retenir(bucket, path, MemoireLiens.absent, expireLe);
      case SignedUrlFailure():
    }
  }
  _memoire.enregistrer(maintenant);
  return connus;
}

/// Comme [liensSignes], pour des photos montrées en petit : chemin → le
/// lien de sa miniature, sinon celui de la photo (d'avant les miniatures).
Future<Map<String, String>> liensSignesPetits(
  SupabaseClient client,
  String bucket,
  Iterable<String> chemins,
) async {
  final tous = chemins.toSet();
  final liens = await liensSignes(client, bucket, avecVignettes(tous));
  return {for (final c in tous) c: ?lienPetit(liens, c)};
}

/// À la déconnexion : aucun lien ne reste sur le téléphone.
Future<void> oublierLiensSignes() => _memoire.toutEffacer();

final _memoire = MemoireLiens(
  dossier: () async {
    try {
      final cache = await getApplicationCacheDirectory();
      return Directory('${cache.path}/tabl_liens');
    } catch (_) {
      return null;
    }
  },
);

/// Les liens déjà signés, par bucket et chemin, avec leur fin. Gardés
/// dans le cache de l'app (que le système peut vider), pour un seul
/// compte à la fois : [pour] repart de zéro quand il change.
class MemoireLiens {
  MemoireLiens({Future<Directory?> Function()? dossier})
    : _dossier = dossier ?? (() async => null);

  final Future<Directory?> Function() _dossier;

  /// Combien de liens restent sur le téléphone, les derniers signés.
  static const maxSurDisque = 600;

  /// Le « lien » d'un fichier qui n'existe pas (une miniature absente) :
  /// ni redonné, ni redemandé tant qu'il vaut.
  static const absent = '';

  final _liens = <String, ({String url, DateTime expireLe})>{};
  String? _compte;
  Future<void> _lecture = Future.value();

  // Les écritures, l'une après l'autre ; l'effacement passe après elles.
  Future<void> _ecritures = Future.value();

  /// Quand tout ce qui a été demandé est sur le disque (pour les tests).
  @visibleForTesting
  Future<void> ecrituresFinies() => _ecritures;

  /// Les liens de [compte] : ceux gardés sur le téléphone sont lus une
  /// fois, la première.
  Future<void> pour(String? compte) {
    if (compte != _compte) {
      vider();
      _compte = compte;
      _lecture = compte == null ? Future.value() : _lire(compte);
    }
    return _lecture;
  }

  Future<File?> _fichier() async {
    final dossier = await _dossier();
    return dossier == null ? null : File('${dossier.path}/liens.json');
  }

  Future<void> _lire(String compte) async {
    try {
      final fichier = await _fichier();
      if (fichier == null || !await fichier.exists()) return;
      final json = await lireJson(fichier);
      if (json == null || json['de'] != compte || _compte != compte) return;
      for (final e in (json['liens'] as Map).entries) {
        final [url as String, fin as int] = e.value as List;
        _liens.putIfAbsent(
          e.key as String,
          () => (url: url, expireLe: DateTime.fromMillisecondsSinceEpoch(fin)),
        );
      }
    } catch (e) {
      // Un fichier abîmé compte comme vide : les liens se resignent.
      debugPrint('MemoireLiens : lire : $e');
    }
  }

  /// Pose sur le disque les liens qui serviront encore.
  void enregistrer(DateTime maintenant) {
    final compte = _compte;
    if (compte == null) return;
    final utiles = [
      for (final e in _liens.entries)
        if (e.value.expireLe.difference(maintenant) >= margeLienSigne) e,
    ];
    final gardes = utiles.skip(
      utiles.length > maxSurDisque ? utiles.length - maxSurDisque : 0,
    );
    final contenu = {
      'de': compte,
      'liens': {
        for (final e in gardes)
          e.key: [e.value.url, e.value.expireLe.millisecondsSinceEpoch],
      },
    };
    _ecritures = _ecritures.then((_) async {
      // Déconnecté entre-temps : rien à laisser.
      if (_compte != compte) return;
      try {
        final fichier = await _fichier();
        if (fichier != null) await ecrireJsonAtomique(fichier, contenu);
      } catch (e) {
        debugPrint('MemoireLiens : écrire : $e');
      }
    });
  }

  /// Plus aucun lien, ni en mémoire ni sur le téléphone.
  Future<void> toutEffacer() {
    vider();
    _compte = null;
    _lecture = Future.value();
    return _ecritures = _ecritures.then((_) async {
      try {
        final dossier = await _dossier();
        if (dossier != null && await dossier.exists()) {
          await dossier.delete(recursive: true);
        }
      } catch (e) {
        debugPrint('MemoireLiens : effacer : $e');
      }
    });
  }

  /// Ceux qu'on peut redonner tels quels, et ceux à (re)signer, sans
  /// doublon.
  ({Map<String, String> connus, List<String> aSigner}) trier(
    String bucket,
    Iterable<String> chemins,
    DateTime maintenant,
  ) {
    final connus = <String, String>{};
    final aSigner = <String>{};
    for (final chemin in chemins) {
      final lien = _liens['$bucket/$chemin'];
      if (lien != null &&
          lien.expireLe.difference(maintenant) >= margeLienSigne) {
        if (lien.url != absent) connus[chemin] = lien.url;
      } else {
        aSigner.add(chemin);
      }
    }
    return (connus: connus, aSigner: aSigner.toList());
  }

  void retenir(String bucket, String chemin, String url, DateTime expireLe) {
    // Retiré d'abord : resigné, il redevient le plus récent.
    _liens.remove('$bucket/$chemin');
    _liens['$bucket/$chemin'] = (url: url, expireLe: expireLe);
  }

  void vider() => _liens.clear();
}
