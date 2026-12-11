import 'package:flutter/foundation.dart';

import '../restaurants/lieu_restaurant.dart';
import 'audience_souvenir.dart';
import 'date_souvenir.dart';
import 'emotion.dart';

/// Ce qu'on peut changer d'un moment déjà publié : tout. Où, quand,
/// comment c'était, ce qu'on en dit, avec qui, ce qui ressort, ses photos,
/// sa recette et qui le voit. Seule sa place dans le Fil (sa date de publication) ne
/// bouge pas.
class MomentModifiable {
  const MomentModifiable({
    required this.lieu,
    this.emotion,
    this.legende,
    this.amisTaguesIds = const {},
    this.impressions = const [],
    this.boissonTexte,
    this.notes,
    this.audience = AudienceSouvenir.toutLeMonde,
    this.photos,
    this.quand,
    this.recette,
  });

  final LieuRestaurant lieu;

  /// `null` pour un moment publié avant qu'on la demande.
  final Emotion? emotion;
  final String? legende;
  final Set<String> amisTaguesIds;
  final List<String> impressions;
  final String? boissonTexte;

  /// Les étoiles par catégorie (voir `categoriesEtoiles`). `null` : on n'y
  /// touche pas à l'enregistrement.
  final Map<String, int>? notes;
  final AudienceSouvenir audience;

  /// Ses photos, dans l'ordre (la première est la principale) : celles
  /// déjà publiées et celles ajoutées. `null` : on n'y touche pas.
  final List<PhotoModifiable>? photos;

  /// Le jour du repas (le jour peut être inconnu) et le moment de la
  /// journée. `null` : on n'y touche pas.
  final ({DateSouvenir date, String? moment})? quand;

  /// Sa recette (hors restaurant) ; vide : pas de recette. `null` : on
  /// n'y touche pas.
  final RecetteModifiable? recette;
}

/// La recette d'un moment qu'on modifie : son texte, ses photos dans
/// l'ordre (déjà publiées ou ajoutées).
class RecetteModifiable {
  const RecetteModifiable({this.texte, this.photos = const []});

  final String? texte;
  final List<PhotoModifiable> photos;

  bool get vide => (texte?.trim().isEmpty ?? true) && photos.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is RecetteModifiable &&
      other.texte == texte &&
      listEquals(other.photos, photos);

  @override
  int get hashCode => Object.hash(texte, Object.hashAll(photos));
}

/// Une photo d'un moment qu'on modifie.
sealed class PhotoModifiable {
  const PhotoModifiable();
}

/// Déjà publiée : son chemin dans le stockage.
class PhotoPubliee extends PhotoModifiable {
  const PhotoPubliee(this.chemin);

  final String chemin;

  @override
  bool operator ==(Object other) =>
      other is PhotoPubliee && other.chemin == chemin;

  @override
  int get hashCode => chemin.hashCode;
}

/// Ajoutée en modifiant : ses octets, envoyés à l'enregistrement.
class PhotoAjoutee extends PhotoModifiable {
  const PhotoAjoutee(this.octets);

  final Uint8List octets;
}

/// Les mêmes photos, dans le même ordre : une photo ajoutée est toujours
/// un changement.
bool memesPhotos(List<PhotoModifiable>? a, List<PhotoModifiable>? b) =>
    listEquals(a, b);

/// La même date et le même moment de la journée.
bool memeQuand(
  ({DateSouvenir date, String? moment})? a,
  ({DateSouvenir date, String? moment})? b,
) =>
    a?.moment == b?.moment &&
    a?.date.annee == b?.date.annee &&
    a?.date.mois == b?.date.mois &&
    a?.date.jour == b?.date.jour;
