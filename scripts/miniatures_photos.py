"""Les miniatures des photos publiées avant le 2026-12-17.

Depuis, l'app dépose à côté de chaque photo d'un moment (et de chaque
couverture de liste) sa miniature, « <photo>-vignette.jpg » : l'album, les
listes, les vignettes la chargent à la place de la grande
(`allegerPhoto`, app/lib/services/stockage/photos_legeres.dart). Les
photos d'avant n'en ont pas : l'app charge alors la grande. Ce script
fait les leurs, avec la même taille et la même qualité
(scripts/miniatures_photos.swift), et les dépose. Il n'ajoute que des
fichiers : aucune photo n'est remplacée ni retirée.

Usage, depuis la racine du dépôt (projet lié par `supabase link`) :
  python3 scripts/miniatures_photos.py              # essai : télécharge, réduit, compte
  python3 scripts/miniatures_photos.py --appliquer  # dépose les miniatures

Chaque miniature déposée est relue et comparée. Les fichiers restent dans
scripts/.cache_miniatures (non commité) : à effacer à la main ensuite.
"""
from __future__ import annotations

import os
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import nettoyer_photos as stockage  # noqa: E402
from supabase_cli import lignes  # noqa: E402

ICI = os.path.dirname(os.path.abspath(__file__))
CACHE = os.path.join(ICI, ".cache_miniatures")
ORIGINAUX = os.path.join(CACHE, "originaux")
MINIATURES = os.path.join(CACHE, "miniatures")
RELUES = os.path.join(CACHE, "relues")
SUFFIXE = "-vignette.jpg"

# Les photos qui se montrent en petit et n'ont pas encore leur miniature :
# la photo principale de chaque moment, chaque couverture de liste.
SANS_MINIATURE = f"""
  select o.bucket_id, o.name from storage.objects o
  where o.name not like '%{SUFFIXE}'
    and lower(o.name) ~ '\\.jpe?g$'
    and (
      (o.bucket_id = 'souvenirs'
       and exists (select 1 from public.souvenirs s where s.photo_url = o.name))
      or o.bucket_id = 'couvertures'
    )
    and not exists (
      select 1 from storage.objects v
      where v.bucket_id = o.bucket_id and v.name = o.name || '{SUFFIXE}'
    )
  order by o.bucket_id, o.name;
"""


def deposer(relatif: str) -> str | None:
    """Dépose une miniature, la relit et la compare. Le message d'erreur,
    ou None si tout va bien."""
    bucket, nom = relatif.split(os.sep, 1)
    locale = os.path.join(MINIATURES, relatif)
    try:
        stockage.requete("PUT", bucket, nom, open(locale, "rb").read(), "image/jpeg")
        relue = os.path.join(RELUES, relatif)
        if os.path.exists(relue):
            os.remove(relue)
        stockage.telecharger((bucket, nom), RELUES, sans_cache=True)
    except RuntimeError as e:
        return str(e)
    if stockage.empreinte(relue) != stockage.empreinte(locale):
        return "relue, la miniature n'est pas celle déposée"
    return None


def main() -> None:
    appliquer = "--appliquer" in sys.argv[1:]
    stockage.ADRESSE, stockage.CLE = stockage.acces_stockage()
    objets = [(o["bucket_id"], o["name"]) for o in lignes(SANS_MINIATURE)]
    print(f"{len(objets)} photos sans miniature. Téléchargement…")
    with ThreadPoolExecutor(max_workers=4) as file:
        list(file.map(lambda o: stockage.telecharger(o, ORIGINAUX), objets))

    shutil.rmtree(MINIATURES, ignore_errors=True)
    sortie = subprocess.run(
        ["swift", os.path.join(ICI, "miniatures_photos.swift"), ORIGINAUX, MINIATURES],
        capture_output=True, text=True,
    )
    faites = [l for l in sortie.stdout.splitlines() if l.strip()]
    attendues = {os.path.join(b, n) + SUFFIXE for b, n in objets}
    faites = [f for f in faites if f in attendues]
    print(f"{len(faites)} miniatures faites.")
    if sortie.returncode != 0:
        print(sortie.stderr.strip())
    if not appliquer:
        print("Essai seulement : relancer avec --appliquer pour les déposer.")
        return

    with ThreadPoolExecutor(max_workers=4) as file:
        erreurs = [(r, e) for r, e in zip(faites, file.map(deposer, faites)) if e]
    print(f"{len(faites) - len(erreurs)} déposées et vérifiées.")
    for relatif, erreur in erreurs:
        print(f"  ÉCHEC {relatif} : {erreur}")
    if erreurs:
        sys.exit(1)


if __name__ == "__main__":
    main()
