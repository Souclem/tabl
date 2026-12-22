import 'package:app/services/social/photo_profil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  final client = SupabaseClient('https://exemple.invalid', 'x');

  test('la miniature d\'une photo de profil est rangée dans « mini/ »', () {
    expect(cheminMiniature('demo/portrait.jpg'), 'demo/mini/portrait.jpg');
    expect(cheminMiniature('portrait.jpg'), 'mini/portrait.jpg');
  });

  test('pas de chemin, pas d\'adresse', () {
    expect(urlPhotoProfil(client, null), isNull);
    expect(urlPhotoProfil(client, ''), isNull);
  });

  group('les visages d\'une ligne de la base', () {
    test('chaque pseudo avec sa photo en miniature, dans l\'ordre', () {
      final visages = visagesDeLigne(client, {
        'visages_pseudos': ['emma', 'thomas'],
        'visages_photos': ['a/emma.jpg', 'b/thomas.jpg'],
      });
      expect([for (final v in visages) v.pseudo], ['emma', 'thomas']);
      expect(visages.first.photoUrl, endsWith('/avatars/a/mini/emma.jpg'));
      expect(visages.last.photoUrl, endsWith('/avatars/b/mini/thomas.jpg'));
    });

    test('une photo qui manque laisse le visage sans photo', () {
      final visages = visagesDeLigne(client, {
        'visages_pseudos': ['emma', 'thomas'],
        'visages_photos': ['a/emma.jpg'],
      });
      expect(visages.last.pseudo, 'thomas');
      expect(visages.last.photoUrl, isNull);
    });

    test('aucune liste : aucun visage', () {
      expect(visagesDeLigne(client, {}), isEmpty);
      expect(visagesDeLigne(client, {'visages_pseudos': null}), isEmpty);
    });
  });
}
