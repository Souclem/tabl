import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ce que [DemandeDeNote] retient sur le téléphone.
abstract interface class MemoireDemandeDeNote {
  Future<int> publications();
  Future<void> retenirPublications(int nombre);
  Future<DateTime?> derniereDemande();
  Future<void> retenirDemande(DateTime moment);
}

/// La fenêtre d'Apple et de Google qui propose de noter Tabl (accord du
/// propriétaire, 2026-12-17) : seulement après un bon moment, la
/// publication de son troisième moment ou plus, et jamais plus d'une
/// fois tous les quatre mois (Apple la limite lui-même à trois par an, et
/// peut ne rien montrer). Jamais au lancement, jamais pendant un geste.
class DemandeDeNote {
  DemandeDeNote({
    required this._memoire,
    required this._demander,
    DateTime Function()? maintenant,
  }) : _maintenant = maintenant ?? DateTime.now;

  /// Sur le téléphone, avec la fenêtre du système.
  factory DemandeDeNote.duTelephone() => DemandeDeNote(
    memoire: MemoireDemandeDeNotePreferences(),
    // Le code d'Apple et de Google, sans paquet (canal `tabl/note`,
    // AppDelegate.swift et MainActivity.kt) : in_app_review ne compile pas
    // avec Kotlin intégré à AGP 9.
    demander: () async {
      try {
        await const MethodChannel('tabl/note').invokeMethod<void>('demander');
      } on MissingPluginException {
        // Une plateforme sans canal : rien à proposer.
      }
    },
  );

  /// Ne demande jamais rien : les tests, la démo.
  factory DemandeDeNote.eteinte() => DemandeDeNote(
    memoire: MemoireDemandeDeNoteSimulee(),
    demander: () async {},
  );

  static const publicationsAvantDeDemander = 3;
  static const intervalle = Duration(days: 120);

  final MemoireDemandeDeNote _memoire;
  final Future<void> Function() _demander;
  final DateTime Function() _maintenant;

  /// Un moment vient d'être publié : compté, et la fenêtre proposée si
  /// c'est le moment. Rend vrai quand elle l'a été.
  Future<bool> apresUnePublication() async {
    final nombre = await _memoire.publications() + 1;
    await _memoire.retenirPublications(nombre);
    if (nombre < publicationsAvantDeDemander) return false;
    final maintenant = _maintenant();
    final derniere = await _memoire.derniereDemande();
    if (derniere != null && maintenant.difference(derniere) < intervalle) {
      return false;
    }
    await _memoire.retenirDemande(maintenant);
    await _demander();
    return true;
  }
}

class MemoireDemandeDeNotePreferences implements MemoireDemandeDeNote {
  static const _publications = 'note_publications';
  static const _derniere = 'note_derniere_demande';

  @override
  Future<int> publications() async =>
      (await SharedPreferences.getInstance()).getInt(_publications) ?? 0;

  @override
  Future<void> retenirPublications(int nombre) async =>
      (await SharedPreferences.getInstance()).setInt(_publications, nombre);

  @override
  Future<DateTime?> derniereDemande() async {
    final ms = (await SharedPreferences.getInstance()).getInt(_derniere);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  @override
  Future<void> retenirDemande(DateTime moment) async =>
      (await SharedPreferences.getInstance()).setInt(
        _derniere,
        moment.millisecondsSinceEpoch,
      );
}

class MemoireDemandeDeNoteSimulee implements MemoireDemandeDeNote {
  int _publications = 0;
  DateTime? _derniere;

  @override
  Future<int> publications() async => _publications;

  @override
  Future<void> retenirPublications(int nombre) async => _publications = nombre;

  @override
  Future<DateTime?> derniereDemande() async => _derniere;

  @override
  Future<void> retenirDemande(DateTime moment) async => _derniere = moment;
}
