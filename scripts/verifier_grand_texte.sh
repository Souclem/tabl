#!/usr/bin/env bash
# Le texte peut grandir (docs/regles.md, « Textes et interface ») : les
# tests des écrans et des widgets au plus grand texte ordinaire d'iOS
# (1,35) ; échoue dès qu'un débordement (« overflowed ») apparaît.
#   bash scripts/verifier_grand_texte.sh
# À cette taille, un test peut échouer pour une autre raison (un bouton
# poussé hors de l'écran du test) : seuls les débordements comptent. La
# carte Mapbox n'existe pas dans les tests (son message d'erreur déborde) :
# ignorée.
set -u
cd "$(dirname "$0")/../app"
journal=$(mktemp)
# Le rapport est nommé (`-r failures-only`) : sans lui, `flutter test`
# choisit selon l'endroit, et celui de GitHub n'écrit ni « All tests
# passed » ni « Some tests failed » (le contrôle ci-dessous échouait à
# chaque push, 2026-12-22).
flutter test --timeout 90s -r failures-only test/ecrans test/widgets \
  --dart-define=TAILLE_TEXTE=1.35 > "$journal" 2>&1
# Les tests ont-ils tourné ? (Une erreur de compilation ne donne aucun
# débordement : elle ne doit pas passer pour un succès.)
if ! grep -qE "All tests passed|Some tests failed" "$journal"; then
  echo "Les tests n'ont pas tourné :"
  tail -20 "$journal"
  rm -f "$journal"
  exit 1
fi
debordements=$(grep -A3 "The relevant error-causing widget was" "$journal" \
  | grep -oE "lib/[a-z_/]+\.dart:[0-9]+" \
  | grep -v "widgets/carte/carte_mapbox.dart" | sort | uniq -c)
rm -f "$journal"
if [ -n "$debordements" ]; then
  echo "Débordements au grand texte (fichier:ligne du widget) :"
  echo "$debordements"
  exit 1
fi
echo "Aucun débordement au grand texte."
