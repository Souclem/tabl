import 'package:app/widgets/image_reseau.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const signe =
      'https://x.supabase.co/storage/v1/object/sign/souvenirs/u/m/1.jpg';

  test('un lien signé se reconnaît à son chemin, pas à sa signature', () {
    const a = ImageEnCache('$signe?token=premier');
    const b = ImageEnCache('$signe?token=second');
    expect(a.cle, signe);
    expect(a, b);
    expect(a.hashCode, b.hashCode);
  });

  test('une adresse publique (photo de profil) reste entière', () {
    const url =
        'https://x.supabase.co/storage/v1/object/public/avatars/u.jpg?v=2';
    expect(const ImageEnCache(url).cle, url);
    expect(
      const ImageEnCache(url),
      isNot(
        const ImageEnCache(
          '${'https://x.supabase.co/storage/v1/object/public/avatars/u.jpg'}?v=3',
        ),
      ),
    );
  });

  test('le nom du fichier est stable et propre à chaque chemin', () {
    expect(empreinte(signe), empreinte(signe));
    expect(empreinte(signe), isNot(empreinte('${signe}x')));
    expect(empreinte(signe), matches(RegExp(r'^[0-9a-f]{16}$')));
  });
}
