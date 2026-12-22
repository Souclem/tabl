import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../stockage/liens_signes.dart';
import 'brouillon_local.dart';
import 'commentaire.dart';
import 'emotion.dart';
import 'personne_presente.dart';
import 'personne_qui_aime.dart';
import 'reactions.dart';
import 'souvenir_feed.dart';

/// Une liste de moments qu'un écran affiche : le Feed, les moments d'une
/// personne, ceux d'un restaurant.
final class VueMoments {
  const VueMoments._(this.cle);

  static const feed = VueMoments._('feed');

  VueMoments.de(String auteurId) : cle = 'de/$auteurId';
  VueMoments.restaurant(String restaurantId) : cle = 'restaurant/$restaurantId';

  final String cle;

  @override
  bool operator ==(Object other) => other is VueMoments && other.cle == cle;

  @override
  int get hashCode => cle.hashCode;

  @override
  String toString() => 'VueMoments($cle)';
}

typedef _Lecture = ({List<SouvenirFeed> moments, DateTime le});

/// Les dernières listes de moments lues, pour les remontrer tout de suite
/// pendant qu'on les relit (rien à attendre en revenant sur un profil ou
/// en rouvrant l'app). Le Feed et mon propre profil vont aussi sur le
/// disque, dans le cache de l'app (que le système peut vider) ; les
/// [recentes] autres vues restent en mémoire, la plus ancienne part la
/// première.
///
/// Jamais plus vieilles que [margeLienSigne] : les photos y sont des liens
/// signés, garantis valables au moins aussi longtemps au moment où on les
/// a lus. Une liste fraîche remplace toujours l'ancienne (un moment
/// supprimé ou devenu privé disparaît dès la relecture). Tout est par
/// compte : un autre compte ne voit rien, et [oublierTout] efface le
/// disque (déconnexion, suppression du compte).
class MemoireMoments {
  MemoireMoments({
    required this.moi,
    Future<Directory?> Function()? dossier,
    this.recentes = 10,
    DateTime Function()? maintenant,
  }) : _dossier = dossier ?? (() async => null),
       _maintenant = maintenant ?? DateTime.now;

  /// Combien de vues gardées en mémoire en plus du Feed et de mon profil.
  final int recentes;

  /// Le compte connecté ; `null` : personne, rien n'est gardé.
  final String? Function() moi;
  final Future<Directory?> Function() _dossier;
  final DateTime Function() _maintenant;

  /// Le format des fichiers : un fichier d'un autre format compte comme
  /// vide. À changer dès que [SouvenirFeed] change.
  static const format = 1;

  final _vues = <String, _Lecture>{};
  String? _de;

  /// La liste de [vue] telle qu'on l'a lue la dernière fois (une copie,
  /// que l'écran peut modifier) ; `null` si rien de récent n'est connu.
  Future<List<SouvenirFeed>?> dejaVu(VueMoments vue) async {
    final moi = this.moi();
    if (moi == null) return null;
    _pour(moi);
    var lecture = _vues[vue.cle];
    if (lecture == null && _surDisque(vue.cle, moi)) {
      lecture = await _lire(vue.cle, moi);
      if (lecture != null && _de == moi) {
        _vues.putIfAbsent(vue.cle, () => lecture!);
      }
    }
    if (lecture == null || !_recente(lecture)) return null;
    return [...lecture.moments];
  }

  /// [moments] vient d'être lu pour [vue] : il remplace ce qu'on en savait.
  void retenir(VueMoments vue, List<SouvenirFeed> moments) {
    final moi = this.moi();
    if (moi == null) return;
    _pour(moi);
    final lecture = (
      moments: List<SouvenirFeed>.of(moments),
      le: _maintenant(),
    );
    _vues
      ..remove(vue.cle)
      ..[vue.cle] = lecture;
    final ephemeres = [
      for (final cle in _vues.keys)
        if (!_surDisque(cle, moi)) cle,
    ];
    for (final cle in ephemeres.take(
      math.max(0, ephemeres.length - recentes),
    )) {
      _vues.remove(cle);
    }
    if (_surDisque(vue.cle, moi)) _enFile(() => _ecrire(vue.cle, moi, lecture));
  }

  /// Change un moment partout où il est gardé (un j'aime, une envie) :
  /// [changer] rend le moment à garder, ou `null` pour le retirer (un
  /// moment supprimé). La date de lecture ne change pas.
  void retoucher(SouvenirFeed? Function(SouvenirFeed moment) changer) {
    final moi = _de;
    if (moi == null) return;
    for (final cle in [..._vues.keys]) {
      final lecture = _vues[cle]!;
      var change = false;
      final apres = <SouvenirFeed>[];
      for (final m in lecture.moments) {
        final nouveau = changer(m);
        if (!identical(nouveau, m)) change = true;
        if (nouveau != null) apres.add(nouveau);
      }
      if (!change) continue;
      final _Lecture retouchee = (moments: apres, le: lecture.le);
      _vues[cle] = retouchee;
      if (_surDisque(cle, moi)) _enFile(() => _ecrire(cle, moi, retouchee));
    }
  }

  /// Oublie toute vue qui montre un moment dont [concerne] dit oui (un
  /// moment modifié, son audience changée) : elle sera relue avant d'être
  /// remontrée.
  void oublierSi(bool Function(SouvenirFeed moment) concerne) {
    final moi = _de;
    if (moi == null) return;
    for (final cle in [..._vues.keys]) {
      if (!_vues[cle]!.moments.any(concerne)) continue;
      _vues.remove(cle);
      if (_surDisque(cle, moi)) _enFile(() => _effacer(cle, moi));
    }
  }

  /// Oublie [vue] (après une publication, le Feed repart de zéro).
  void oublier(VueMoments vue) {
    final moi = _de;
    _vues.remove(vue.cle);
    if (moi != null && _surDisque(vue.cle, moi)) {
      _enFile(() => _effacer(vue.cle, moi));
    }
  }

  /// Tout oublier, disque compris : à la déconnexion.
  Future<void> oublierTout() {
    _vues.clear();
    _de = null;
    // Après les écritures déjà demandées : aucune ne recrée un fichier
    // une fois le dossier effacé.
    _enFile(() async {
      try {
        final dossier = await _dossier();
        if (dossier != null && await dossier.exists()) {
          await dossier.delete(recursive: true);
        }
      } catch (e) {
        debugPrint('MemoireMoments : effacer : $e');
      }
    });
    return _ecritures;
  }

  // Les écritures sur le disque, l'une après l'autre : deux écritures
  // rapprochées du même fichier ne se marchent jamais dessus.
  Future<void> _ecritures = Future.value();

  void _enFile(Future<void> Function() ecriture) {
    _ecritures = _ecritures.then((_) => ecriture());
  }

  /// Quand toutes les écritures demandées sont faites (pour les tests).
  @visibleForTesting
  Future<void> ecrituresFinies() => _ecritures;

  // Un autre compte : la mémoire repart de zéro (son disque reste le sien).
  void _pour(String moi) {
    if (_de == moi) return;
    _vues.clear();
    _de = moi;
  }

  bool _recente(_Lecture l) => _maintenant().difference(l.le) < margeLienSigne;

  /// Le Feed et mon propre profil.
  bool _surDisque(String cle, String moi) =>
      cle == VueMoments.feed.cle || cle == VueMoments.de(moi).cle;

  Future<File?> _fichier(String cle, String moi) async {
    final dossier = await _dossier();
    if (dossier == null) return null;
    final nom = cle == VueMoments.feed.cle ? 'feed' : 'profil';
    return File('${dossier.path}/$moi/$nom.json');
  }

  Future<_Lecture?> _lire(String cle, String moi) async {
    try {
      final fichier = await _fichier(cle, moi);
      if (fichier == null || !await fichier.exists()) return null;
      final json = await lireJson(fichier);
      if (json == null || json['format'] != format || json['de'] != moi) {
        return null;
      }
      return (
        moments: [
          for (final m in json['moments'] as List)
            souvenirDepuisJson(m as Map<String, dynamic>),
        ],
        le: DateTime.parse(json['le'] as String),
      );
    } catch (e) {
      // Un fichier abîmé compte comme vide.
      debugPrint('MemoireMoments : lire : $e');
      return null;
    }
  }

  Future<void> _ecrire(String cle, String moi, _Lecture lecture) async {
    try {
      final fichier = await _fichier(cle, moi);
      if (fichier == null) return;
      await ecrireJsonAtomique(fichier, {
        'format': format,
        'de': moi,
        'le': lecture.le.toIso8601String(),
        'moments': [for (final m in lecture.moments) souvenirVersJson(m)],
      });
    } catch (e) {
      debugPrint('MemoireMoments : écrire : $e');
    }
  }

  Future<void> _effacer(String cle, String moi) async {
    try {
      final fichier = await _fichier(cle, moi);
      if (fichier != null && await fichier.exists()) await fichier.delete();
    } catch (e) {
      debugPrint('MemoireMoments : effacer : $e');
    }
  }
}

/// Un moment en JSON, pour le disque de [MemoireMoments].
@visibleForTesting
Map<String, Object?> souvenirVersJson(SouvenirFeed s) => {
  'id': s.id,
  'auteurId': s.auteurId,
  'photoUrl': s.photoUrl,
  'vignetteUrl': s.vignetteUrl,
  'legende': s.legende,
  'restaurantNom': s.restaurantNom,
  'ville': s.ville,
  'moment': s.moment,
  'dateVisite': s.dateVisite.toIso8601String(),
  'auteurPseudo': s.auteurPseudo,
  'nombreReactions': s.nombreReactions,
  'maReaction': s.maReaction,
  'reactionsParEmoji': s.reactionsParEmoji,
  'nombreCommentaires': s.nombreCommentaires,
  'emotion': s.emotion?.name,
  'premieresReactions': [
    for (final p in s.premieresReactions) _personneQuiAimeVersJson(p),
  ],
  'monVisage': switch (s.monVisage) {
    final p? => _personneQuiAimeVersJson(p),
    null => null,
  },
  'presents': [
    for (final p in s.presents)
      {
        'id': p.id,
        'pseudo': p.pseudo,
        'photoUrl': p.photoUrl,
        'estMoi': p.estMoi,
      },
  ],
  'categories': s.categories,
  'impressions': s.impressions,
  'estAMoi': s.estAMoi,
  'audienceRestreinte': s.audienceRestreinte,
  'restaurantId': s.restaurantId,
  'estEnvie': s.estEnvie,
  'auteurPhotoUrl': s.auteurPhotoUrl,
  'autresPhotosUrls': s.autresPhotosUrls,
  'estSouvenir': s.estSouvenir,
  'jourConnu': s.jourConnu,
  'lieuPersonnel': s.lieuPersonnel,
  'hoteId': s.hoteId,
  'hotePseudo': s.hotePseudo,
  'hotePhotoUrl': s.hotePhotoUrl,
  'jeSuisLHote': s.jeSuisLHote,
  'recetteTexte': s.recetteTexte,
  'recettePhotosUrls': s.recettePhotosUrls,
  'notes': s.notes,
  'rangVisite': s.rangVisite,
  'derniersCommentaires': [
    for (final c in s.derniersCommentaires)
      {
        'id': c.id,
        'texte': c.texte,
        'creeLe': c.creeLe.toIso8601String(),
        'auteurId': c.auteurId,
        'auteurPseudo': c.auteurPseudo,
        'auteurPhotoUrl': c.auteurPhotoUrl,
        'estLeMien': c.estLeMien,
        'parentId': c.parentId,
        'nombreJaime': c.nombreJaime,
        'jaiAime': c.jaiAime,
      },
  ],
};

/// L'inverse de [souvenirVersJson].
@visibleForTesting
SouvenirFeed souvenirDepuisJson(Map<String, dynamic> j) {
  List<String> chaines(Object? v) => [for (final e in v as List) e as String];
  // Une liste gardée avant l'étiquette (2026-12-07) n'avait qu'un
  // commentaire, seul.
  final commentaires = [
    ...?(j['derniersCommentaires'] as List?)?.cast<Map<String, dynamic>>(),
    if (j['dernierCommentaire'] case final Map<String, dynamic> seul) seul,
  ];
  final visage = j['monVisage'] as Map<String, dynamic>?;
  return SouvenirFeed(
    id: j['id'] as String,
    auteurId: j['auteurId'] as String?,
    photoUrl: j['photoUrl'] as String?,
    vignetteUrl: j['vignetteUrl'] as String?,
    legende: j['legende'] as String?,
    restaurantNom: j['restaurantNom'] as String,
    ville: j['ville'] as String,
    moment: j['moment'] as String,
    dateVisite: DateTime.parse(j['dateVisite'] as String),
    auteurPseudo: j['auteurPseudo'] as String,
    nombreReactions: j['nombreReactions'] as int,
    // Une liste gardée avant les émojis : un j'aime y était un 😍.
    maReaction:
        j['maReaction'] as String? ??
        (j['jaiReagi'] == true ? emojiReactionParDefaut : null),
    reactionsParEmoji: {
      for (final MapEntry(:key, :value)
          in ((j['reactionsParEmoji'] as Map?) ?? const {}).entries)
        key as String: value as int,
    },
    nombreCommentaires: j['nombreCommentaires'] as int,
    emotion: switch (j['emotion']) {
      final String nom => Emotion.values.asNameMap()[nom],
      _ => null,
    },
    premieresReactions: [
      for (final p in j['premieresReactions'] as List)
        _personneQuiAimeDepuisJson(p as Map<String, dynamic>),
    ],
    monVisage: visage == null ? null : _personneQuiAimeDepuisJson(visage),
    presents: [
      for (final p in (j['presents'] as List).cast<Map<String, dynamic>>())
        PersonnePresente(
          id: p['id'] as String,
          pseudo: p['pseudo'] as String,
          photoUrl: p['photoUrl'] as String?,
          estMoi: p['estMoi'] as bool,
        ),
    ],
    categories: chaines(j['categories']),
    impressions: chaines(j['impressions']),
    estAMoi: j['estAMoi'] as bool,
    audienceRestreinte: j['audienceRestreinte'] as bool,
    restaurantId: j['restaurantId'] as String?,
    estEnvie: j['estEnvie'] as bool,
    auteurPhotoUrl: j['auteurPhotoUrl'] as String?,
    autresPhotosUrls: chaines(j['autresPhotosUrls']),
    estSouvenir: j['estSouvenir'] as bool,
    jourConnu: j['jourConnu'] as bool,
    lieuPersonnel: j['lieuPersonnel'] as bool,
    hoteId: j['hoteId'] as String?,
    hotePseudo: j['hotePseudo'] as String?,
    hotePhotoUrl: j['hotePhotoUrl'] as String?,
    jeSuisLHote: j['jeSuisLHote'] as bool,
    recetteTexte: j['recetteTexte'] as String?,
    recettePhotosUrls: [
      ...?(j['recettePhotosUrls'] as List?)?.cast<String>(),
      // Écrit avant qu'une recette ait plusieurs photos.
      ?j['recettePhotoUrl'] as String?,
    ],
    notes: {
      for (final MapEntry(:key, :value)
          in (j['notes'] as Map<String, dynamic>).entries)
        key: value as int,
    },
    rangVisite: j['rangVisite'] as int?,
    derniersCommentaires: [
      for (final c in commentaires)
        Commentaire(
          id: c['id'] as String,
          texte: c['texte'] as String,
          creeLe: DateTime.parse(c['creeLe'] as String),
          auteurId: c['auteurId'] as String?,
          auteurPseudo: c['auteurPseudo'] as String,
          auteurPhotoUrl: c['auteurPhotoUrl'] as String?,
          estLeMien: c['estLeMien'] as bool,
          parentId: c['parentId'] as String?,
          nombreJaime: c['nombreJaime'] as int,
          jaiAime: c['jaiAime'] as bool,
        ),
    ],
  );
}

Map<String, Object?> _personneQuiAimeVersJson(PersonneQuiAime p) => {
  'pseudo': p.pseudo,
  'photoUrl': p.photoUrl,
  'suivie': p.suivie,
};

PersonneQuiAime _personneQuiAimeDepuisJson(Map<String, dynamic> j) =>
    PersonneQuiAime(
      pseudo: j['pseudo'] as String,
      photoUrl: j['photoUrl'] as String?,
      suivie: j['suivie'] as bool,
    );
