import 'package:flutter/foundation.dart';

import 'brouillon_local.dart';
import 'moment_modifiable.dart';

/// Les photos d'un moment qu'on modifie, posées dans un brouillon à part
/// ([BrouillonsLocaux.modification]) : la modification passe par la même
/// caméra que la création — la pile, l'éventail, la corbeille, la
/// photothèque (décision du 2026-12-07) — puis [photosChangees] dit ce
/// qu'il faut enregistrer : les photos déjà publiées par leur chemin, les
/// nouvelles par leur contenu.
class PhotosEnModification {
  PhotosEnModification._(this.brouillons, this.brouillon, this._chemins);

  /// Le rangement à part, jamais celui des brouillons.
  final BrouillonsLocaux brouillons;

  /// Le brouillon tel qu'il a été préparé : les photos du moment, dans
  /// leur ordre.
  final Brouillon brouillon;

  /// L'identifiant de chaque photo déjà publiée → son chemin.
  final Map<String, String> _chemins;

  /// Télécharge les photos publiées de [photos] (toutes ensemble) et les
  /// range, dans leur ordre, dans un brouillon neuf à part de
  /// [principaux]. Ce qu'une modification interrompue (l'app fermée) y
  /// avait laissé est effacé d'abord.
  static Future<PhotosEnModification> preparer(
    BrouillonsLocaux principaux, {
    required List<PhotoModifiable> photos,
    required Future<Uint8List> Function(String chemin) telecharger,
    required DateTime priseLe,
  }) async {
    final brouillons = principaux.modification;
    for (final reste in await brouillons.lister()) {
      await brouillons.supprimerBrouillon(reste.id);
    }
    await brouillons.purgerCorbeille();
    final chemins = [
      for (final p in photos)
        if (p is PhotoPubliee) p.chemin,
    ];
    final octets = await [for (final c in chemins) telecharger(c)].wait;
    var brouillon = await brouillons.creer(priseLe: priseLe);
    final ids = <String, String>{};
    for (final (i, o) in octets.indexed) {
      brouillon = await brouillons.ajouterPhoto(
        octets: o,
        priseLe: priseLe,
        brouillonId: brouillon.id,
      );
      ids[brouillon.photos.last.id] = chemins[i];
    }
    return PhotosEnModification._(brouillons, brouillon, ids);
  }

  Future<List<String>> _idsActuels() async {
    final actuel = await brouillons.charger(brouillon.id) ?? brouillon;
    return [for (final p in actuel.photos) p.id];
  }

  /// Une photo a été retirée, ajoutée ou déplacée depuis [preparer].
  Future<bool> ontChange() async => !listEquals(await _idsActuels(), [
    for (final p in brouillon.photos) p.id,
  ]);

  /// Les photos telles qu'elles sont maintenant, à enregistrer ; `null`
  /// si rien n'a changé (rien n'est renvoyé pour rien).
  Future<List<PhotoModifiable>?> photosChangees() async {
    if (!await ontChange()) return null;
    return [
      for (final id in await _idsActuels())
        if (_chemins[id] case final chemin?)
          PhotoPubliee(chemin)
        else
          PhotoAjoutee(await brouillons.octetsPhoto(brouillon.id, id)),
    ];
  }

  /// Le brouillon à part n'a plus lieu d'être : enregistré ou abandonné.
  Future<void> effacer() => brouillons.supprimerBrouillon(brouillon.id);
}
