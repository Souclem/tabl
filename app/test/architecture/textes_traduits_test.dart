import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Un texte que l'app affiche vient des fichiers de traduction
/// (`lib/l10n/textes_<langue>.arb`, lu par `tr.…`), jamais d'une chaîne
/// écrite dans le code (docs/traduction.md) : une chaîne oubliée resterait
/// en français pour tout le monde.
///
/// Repère les chaînes qui ressemblent à du texte (un accent, un mot
/// courant du français, un mot qui commence par une capitale, deux mots
/// séparés d'une espace). Ce qui n'est pas affiché est permis, avec sa
/// raison ci-dessous.
void main() {
  test('chaque texte existe dans toutes les langues, avec ses valeurs', () {
    Map<String, dynamic> lire(String langue) =>
        jsonDecode(File('lib/l10n/textes_$langue.arb').readAsStringSync())
            as Map<String, dynamic>;
    final reference = lire('fr');
    Set<String> cles(Map<String, dynamic> arb) => {
      for (final k in arb.keys)
        if (!k.startsWith('@')) k,
    };
    // Les valeurs d'un message : {nom}, et {n, plural, …}.
    Set<String> valeurs(String message) => {
      for (final m in RegExp(r'(?<!\w)\{(\w+)(?=[,}])').allMatches(message))
        m.group(1)!,
    };
    for (final fichier in Directory('lib/l10n').listSync()) {
      final nom = fichier.uri.pathSegments.last;
      final langue = RegExp(r'^textes_(\w+)\.arb$').firstMatch(nom)?.group(1);
      if (langue == null || langue == 'fr') continue;
      final traduction = lire(langue);
      expect(
        cles(traduction).difference(cles(reference)),
        isEmpty,
        reason: '$nom : des textes absents de textes_fr.arb',
      );
      expect(
        cles(reference).difference(cles(traduction)),
        isEmpty,
        reason: '$nom : des textes à traduire',
      );
      for (final cle in cles(reference)) {
        final texte = traduction[cle] as String;
        expect(texte.trim(), isNotEmpty, reason: '$nom : $cle est vide');
        // Une traduction peut se passer d'une valeur (le choix d'une
        // tournure française), jamais en inventer une.
        expect(
          valeurs(texte).difference(valeurs(reference[cle] as String)),
          isEmpty,
          reason: '$nom : $cle a une valeur que le français n\'a pas',
        );
      }
    }
  });

  test('aucun texte affiché écrit en dur hors de lib/l10n', () {
    final coupables = <String>[];
    final fichiers = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where(
          (f) =>
              f.path.endsWith('.dart') &&
              !f.path.contains('/l10n/') &&
              !_fichiersPermis.any(f.path.endsWith),
        );
    for (final fichier in fichiers) {
      final lignes = fichier.readAsLinesSync();
      for (var i = 0; i < lignes.length; i++) {
        final ligne = lignes[i].trimLeft();
        if (ligne.startsWith('//') || _horsAffichage.hasMatch(ligne)) {
          continue;
        }
        final code = lignes[i].split(' //').first;
        if (_choixDansUneValeur.hasMatch(code) ||
            (_guillemets.hasMatch(code) && !_pourLEquipe(fichier.path))) {
          coupables.add('${fichier.path}:${i + 1} « ${code.trim()} »');
        }
        for (final m in _chaine.allMatches(code)) {
          final brut = m.group(1)!;
          final texte = brut.substring(1, brut.length - 1);
          if (_chainesPermises.contains(texte)) continue;
          final sansValeurs = texte
              .replaceAll(RegExp(r'\$\{[^}]*\}|\$\w+'), '')
              .trim();
          if (!RegExp(r'[A-Za-zÀ-ÿ]{2,}').hasMatch(sansValeurs)) continue;
          if (_francais.hasMatch(sansValeurs) || _mots.hasMatch(sansValeurs)) {
            coupables.add('${fichier.path}:${i + 1} « $texte »');
          }
        }
      }
    }
    expect(
      coupables,
      isEmpty,
      reason:
          'Mettre le texte dans lib/l10n, dans toutes les langues, '
          'puis l\'afficher par tr.… (docs/traduction.md). Une chaîne qui '
          'n\'est jamais affichée : l\'ajouter aux permises, avec sa raison.',
    );
  });

  test('un texte est relu à chaque affichage, jamais gardé', () {
    final coupables = <String>[];
    for (final fichier
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where(
              (f) => f.path.endsWith('.dart') && !f.path.contains('/l10n/'),
            )) {
      final source = fichier.readAsStringSync();
      for (final m in _valeurGardee.allMatches(source)) {
        final fin = source.indexOf(RegExp(r';\n'), m.end);
        final valeur = source.substring(m.end, fin < 0 ? source.length : fin);
        for (final lu in RegExp(r'\btr\.\w+|\.libelle\b').allMatches(valeur)) {
          // Dans une fonction (« (s) => … »), il est relu : on remonte
          // jusqu'à la fin de l'argument d'avant.
          final avant = valeur.substring(0, lu.start);
          final argument = avant.substring(avant.lastIndexOf(',\n') + 1);
          if (!argument.contains('=>')) {
            coupables.add('${fichier.path} « ${lu[0]} »');
          }
        }
      }
    }
    expect(
      coupables,
      isEmpty,
      reason:
          'Une variable gardée (final, static) reste dans la première langue '
          'lue : en faire un getter, ou une fonction « () => tr.… ».',
    );
  });
}

/// Une variable gardée pour toute la vie de l'app : au premier niveau, ou
/// `static`.
final _valeurGardee = RegExp(
  r'^(?:(?:late )?final|  static (?:late )?final)\b[^;=\n]*=(?!>)',
  multiLine: true,
);

final _chaine = RegExp(
  r'''(?<![\w$])r?('(?:[^'\\\n]|\\.)*'|"(?:[^"\\\n]|\\.)*")''',
);

final _francais = RegExp(
  r'[àâçéèêëîïôûùœÀÂÇÉÈÊÎÔÛ]|'
  r'\b(?:le|la|les|des|une|vous|votre|vos|pas|est|avec|pour|dans|sur|aucun|aucune|ici)\b',
  caseSensitive: false,
);

final _mots = RegExp(
  r"^[A-ZÀ-Ý][a-zà-ÿ]+(?:[ '’][A-Za-zà-ÿ]+)*[.!?…]?$|[a-zà-ÿ]{2,} [a-zà-ÿ]{2,}",
);

/// Un mot choisi au milieu d'un texte : un pluriel fait à la main
/// (`${n > 1 ? 'adresses' : 'adresse'}`), que `_mots` ne voit pas.
final _choixDansUneValeur = RegExp(
  r"\$\{[^{}]*\?\s*'[^']*[A-Za-zÀ-ÿ]{2}[^']*'\s*:",
);

/// Les guillemets changent avec la langue : `tr.entreGuillemets(texte)`.
final _guillemets = RegExp(r"'[^']*(?:« ?\$|\$\w+ ?»|«\\u00A0)");

/// La feuille des signalements, lue par l'équipe, en français.
bool _pourLEquipe(String chemin) =>
    chemin.endsWith('services/aide/signalement.dart');

/// Les messages pour le développeur, jamais vus par l'utilisateur.
final _horsAffichage = RegExp(
  r'debugPrint\(|assert|throw |Exception\(|Error\(|Key\(',
);

/// Des fichiers entiers de mots qui ne s'affichent pas tels quels.
const _fichiersPermis = [
  // Les noms tels que les écrit regions.json, et les clés de nomDuPays.
  'services/carte/pays_du_monde.dart',
  // Les mêmes noms, pour trouver leur code ISO (jamais affichés).
  'services/carte/iso_pays.dart',
  // Les noms de villes à reconnaître (Antwerpen, Brussel…), et les clés
  // de nomVilleLisible.
  'services/carte/noms_villes.dart',
  // Les clés des familles de cuisine, et les catégories de l'annuaire.
  'services/carte/filtres_carte.dart',
  // Les catégories de l'annuaire (en anglais, comme il les stocke).
  'services/restaurants/categories_lieu.dart',
  'services/restaurants/type_cuisine.dart',
  'services/restaurants/api_google_places.dart',
  // Les mots à reconnaître dans une publication partagée.
  'services/restaurants/publication_partagee.dart',
  'services/restaurants/reperage_publication.dart',
  'services/restaurants/lecteur_publication.dart',
  // Les messages d'erreur de Supabase à reconnaître (en anglais).
  'services/auth/message_erreur_auth.dart',
  // Le GeoJSON, les étiquettes EXIF, les couches et polices de Mapbox.
  // Et les fonds de la carte des tables : leurs polices, et le nom de
  // chacun pour le bouton d'essai (en debug seulement, jamais publié).
  'widgets/carte/style_fond_carte.dart',
  'widgets/carte/calques_tables.dart',
  'widgets/carte/fondu_reperes.dart',
  'services/carte/presentateur_tables.dart',
  'services/carte/ciel_de_moi.dart',
  'theme/carte_tables.dart',
  'services/carte/geojson_carte.dart',
  'services/souvenirs/metadonnees_photo.dart',
  'widgets/carte/carte_mapbox.dart',
  // Les en-têtes HTTP qui distinguent une lecture gardée (Range, Prefer…).
  'services/memoire_reseau.dart',
];

/// Des chaînes qui ne s'affichent pas, ou pas traduites exprès.
const _chainesPermises = {
  // Le nom de l'app, et son logo.
  'Tabl', 'Tabl.', 'Aa',
  // L'erreur de l'essai sans réseau (debug), jamais affichée.
  'SocketException: essai sans réseau',
  // Le message pour le développeur quand le token Mapbox manque.
  'Token Mapbox absent : lancer avec --dart-define-from-file=.env ',
  '(la carte restera vide).',
  // Les messages des assert, sur plusieurs lignes.
  'Aucun FournisseurServices au-dessus de cet écran : TablApp le ',
  'pose dans l’app, un test doit le poser lui-même.',
  'Les envois (un nouveau moment), ou un moment à modifier.',
  '"Enregistrer" est affiché hors de son propre profil : ',
  'onEnregistrer est requis.',
  "L\\'ordre doit contenir chaque photo du brouillon, une fois.",
  // Les erreurs de réseau (estErreurReseau les remplace à l'écran).
  r'Pas de réponse après ${delai.inSeconds} s',
  r'Photo indisponible (${reponse.statusCode})',
  'Failed host lookup',
  r'Lieu d’un autre annuaire : ${lieu.annuaire?.source}',
  r'au plus $nombreMaxPhotosPublication photos',
  // Une erreur gardée dans la file d'envoi, jamais montrée telle quelle.
  'envoi suspendu',
  // Des noms propres en exemple dans un champ (le nom d'une couverture,
  // de restaurants, de villes).
  'Bel Canto', 'Le Comptoir', 'Paris', 'Bibo', 'Marbella',
  // Le nom enregistré en base des lieux personnels (nomPersonnelLisible
  // le traduit à l'affichage).
  'Chez moi', "Chez quelqu\\'un",
  // Le « chez » qu'on tape dans sa langue (nomChezHorsTabl).
  r'^(?:chez\b\s*|(?:at|bij|bei|en casa de|a casa di|em casa de)\s+)',
  // Pour l'équipe, dans la feuille des signalements.
  'Moment', 'Commentaire', 'Compte',
  // Des clés : une teinte, un champ JSON, une colonne.
  'vous', 'le', 'sur', 'a-la-main',
  // Les voyelles devant lesquelles « de » s'élide (nomRegion).
  'aeiouyhàâäéèêëîïôöûüœ',
  // Des polices.
  'Archivo',
};
