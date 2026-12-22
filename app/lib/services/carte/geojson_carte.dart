import 'dart:convert';

import '../position/position_service.dart';
import '../restaurants/lieu_restaurant.dart';
import '../restaurants/recherche_lieu_service.dart' show GroupeLieux;
import 'lieu_carte.dart';
import 'presentation_carte.dart';

/// Les lieux au format GeoJSON, tel que Mapbox l'attend pour une source.
/// Chaque point porte sa [LieuCarte.cle] (pour retrouver le lieu au tap)
/// et ce qui sert à son apparence : sa [TeinteLieu], l'anneau « j'y suis
/// allé » ([anneauMoi]) et sa note.
String geojsonLieux(Iterable<LieuCarte> lieux, {String? cleChoisie}) {
  return jsonEncode({
    'type': 'FeatureCollection',
    'features': [
      for (final lieu in lieux)
        {
          'type': 'Feature',
          'geometry': {
            'type': 'Point',
            'coordinates': [lieu.longitude, lieu.latitude],
          },
          'properties': {
            'cle': lieu.cle,
            // Sa couleur : cercle, tresBienNote, vous ou etendu.
            'teinte': teinteLieu(lieu).name,
            // J'y suis allé moi aussi : un anneau autour.
            if (anneauMoi(lieu)) 'moi': true,
            // « ★ 4,0 », dans une pastille de cette couleur, de près.
            if (noteLieu(lieu) case final n?)
              'etiquette': '★ ${noteLisible(n.note)}',
            // Le lieu dont l'aperçu est ouvert : point agrandi.
            if (lieu.cle == cleChoisie) 'choisi': true,
          },
        },
    ],
  });
}

/// La teinte des restaurants à choisir : un point et des bulles de
/// l'accent, le nom dans une pastille de papier.
const teinteChoix = 'choix';

/// Les restaurants parmi lesquels choisir celui d'un souvenir (teinte
/// `choix` : les couleurs de la charte), chacun avec son nom (`nom`), les
/// [groupes] de lieux trop serrés (une bulle chiffrée : `nombre`) et les
/// endroits des photos ([reperes]) : des points à part, qu'on ne touche
/// pas.
String geojsonChoixLieux(
  Iterable<LieuRestaurant> lieux, {
  List<GroupeLieux> groupes = const [],
  List<Coordonnees> reperes = const [],
  String? cleChoisie,
}) {
  Map<String, Object> point(double latitude, double longitude) => {
    'type': 'Point',
    'coordinates': [longitude, latitude],
  };
  return jsonEncode({
    'type': 'FeatureCollection',
    'features': [
      for (final repere in reperes)
        {
          'type': 'Feature',
          'geometry': point(repere.latitude, repere.longitude),
          'properties': {'repere': true},
        },
      for (final groupe in groupes)
        {
          'type': 'Feature',
          'geometry': point(groupe.latitude, groupe.longitude),
          'properties': {'nombre': groupe.nombre, 'teinte': teinteChoix},
        },
      for (final lieu in lieux)
        if (lieu.latitude != null && lieu.longitude != null)
          {
            'type': 'Feature',
            'geometry': point(lieu.latitude!, lieu.longitude!),
            'properties': {
              'cle': lieu.cle,
              'teinte': teinteChoix,
              'nom': lieu.nom,
              if (lieu.cle == cleChoisie) 'choisi': true,
            },
          },
    ],
  });
}
